import 'package:flutter_test/flutter_test.dart';

import 'package:es_teh_app/data/data_simulasi.dart';
import 'package:es_teh_app/services/layanan_memori.dart';

/// Pengujian logika inti (tanpa Firebase):
/// B1 pengurangan stok, B2 laba kotor dari resep, B3 validasi stok,
/// serta isolasi penjualan antar-pengguna (Minggu 10).
void main() {
  Menu menu(String id) => cariMenu(menuAwal, id)!;
  Bahan bahan(LayananMemori l, String id) =>
      l.bahanSaatIni.firstWhere((b) => b.id == id);

  test('B2 — biaya bahan per gelas dihitung dari resep × biaya per satuan', () {
    // Es Teh Manis: 5 g teh (Rp 250) + 15 g gula (Rp 225) + 1 gelas (Rp 300)
    expect(biayaBahanMenu(menu('menu1'), bahanAwal), 775);
    // Es Teh Susu: 5 g teh + 30 ml susu (Rp 540) + 1 gelas
    expect(biayaBahanMenu(menu('menu2'), bahanAwal), 1090);
    // Es Teh Lemon: 5 g teh + 10 g gula (Rp 150) + 1 gelas
    expect(biayaBahanMenu(menu('menu3'), bahanAwal), 700);
    // Menu tanpa resep tidak punya biaya bahan
    expect(biayaBahanMenu(menu('menu4'), bahanAwal), 0);
  });

  test('Tahap A1 — takaran resep memakai satuan dari data bahan', () {
    final resep = menu('menu1').resep; // Teh, Gula, Gelas
    expect(teksTakaranResep(resep[0], bahanAwal), '5 gram per gelas');
    expect(teksTakaranResep(resep[1], bahanAwal), '15 gram per gelas');
    expect(teksTakaranResep(resep[2], bahanAwal), '1 pcs per gelas');
    // Susu memakai ml
    expect(
      teksTakaranResep(menu('menu2').resep[1], bahanAwal),
      '30 ml per gelas',
    );
    // Bahan tidak ditemukan: tetap tampil, tanpa satuan
    expect(teksTakaranResep(resep[0], const []), '5 per gelas');
  });

  group('Tahap B5 — peran pengguna', () {
    test('Field peran dibaca dengan aman; kosong/asing = karyawan', () {
      expect(Pengguna.fromMap('a', {'peran': 'pemilik'}).isPemilik, isTrue);
      expect(Pengguna.fromMap('b', {'peran': 'karyawan'}).isPemilik, isFalse);
      expect(Pengguna.fromMap('c', {}).peran, peranKaryawan);
      expect(Pengguna.fromMap('d', {'peran': 'admin'}).peran, peranKaryawan);
      expect(Pengguna.fromMap('a', {'peran': 'pemilik'}).labelPeran, 'Pemilik');
      expect(Pengguna.fromMap('c', {}).labelPeran, 'Karyawan');
    });

    test(
      'Akun baru yang login pertama kali tercatat sebagai karyawan',
      () async {
        final l = LayananMemori(profilAwal: false);
        await l.simpanPenggunaSaatLogin(uid: 'uji-1', email: 'baru@esteh.id');
        final saya = await l.streamPenggunaSaya().first;
        expect(saya!.peran, peranKaryawan);
      },
    );
  });

  group('Tahap C — Catat Pembelian & harga rata-rata tertimbang', () {
    test(
      'Contoh hitungan kertas: stok 80 g @ Rp 15, beli 1.000 g Rp 14.000',
      () {
        const gula = Bahan(
          id: 'g',
          nama: 'Gula',
          satuan: 'gram',
          stok: 80,
          stokMinimum: 200,
          hargaBeli: 15000,
          isiKemasan: 1000, // Rp 15/gram
        );
        final h = hitungPembelian(
          bahan: gula,
          jumlahBeli: 1000,
          hargaTotal: 14000,
        );
        // (80 × 15 + 14.000) ÷ (80 + 1.000) = 15.200 ÷ 1.080 = 14,074...
        expect(h.stokBaru, 1080);
        expect(h.hargaRataLama, 15);
        expect(h.hargaRataBaru, closeTo(14.074, 0.001));
        expect(formatHargaSatuan(h.hargaRataBaru), 'Rp 14,07');
      },
    );

    test('Stok 0 → harga baru = harga total ÷ jumlah beli', () {
      const teh = Bahan(
        id: 't',
        nama: 'Teh',
        satuan: 'gram',
        stok: 0,
        stokMinimum: 100,
        hargaBeli: 25000,
        isiKemasan: 500,
      );
      final h = hitungPembelian(bahan: teh, jumlahBeli: 500, hargaTotal: 30000);
      expect(h.hargaRataBaru, 60);
    });

    test('Validasi isian', () {
      expect(
        validasiPembelian(jumlahBeli: 0, hargaTotal: 1000),
        'Jumlah beli harus lebih dari 0',
      );
      expect(
        validasiPembelian(jumlahBeli: 10, hargaTotal: null),
        'Harga total harus lebih dari 0',
      );
      expect(validasiPembelian(jumlahBeli: 10, hargaTotal: 1000), isNull);
    });

    test(
      'Layanan: stok bertambah, harga rata-rata tersimpan, riwayat tercatat',
      () async {
        final l = LayananMemori();
        // Gula awal: 110 g @ Rp 15
        final hasil = await l.catatPembelian(
          idBahan: 'bahan2',
          jumlahBeli: 1000,
          hargaTotal: 14000,
        );
        expect(hasil.berhasil, isTrue);
        final gula = bahan(l, 'bahan2');
        expect(gula.stok, 1110);
        // (110 × 15 + 14.000) ÷ 1.110 = 15.650 ÷ 1.110 = 14,099...
        expect(gula.hargaRata, closeTo(14.099, 0.001));
        expect(l.semuaPembelian.single.hargaTotal, 14000);
        expect(l.semuaPembelian.single.stokLama, 110);
        // Biaya bahan penjualan berikutnya memakai harga rata-rata baru
        // Es Teh Manis: 5 g teh × 50 + 15 g gula × 14,099 + 1 gelas × 300 = 761,49 → 761 (dibulatkan)
        expect(biayaBahanMenu(menu('menu1'), l.bahanSaatIni), 761);
      },
    );

    test('Isian tidak valid ditolak, stok tidak berubah', () async {
      final l = LayananMemori();
      final hasil = await l.catatPembelian(
        idBahan: 'bahan2',
        jumlahBeli: 0,
        hargaTotal: 14000,
      );
      expect(hasil.berhasil, isFalse);
      expect(bahan(l, 'bahan2').stok, 110);
      expect(l.semuaPembelian, isEmpty);
    });

    test('Bahan lama tanpa harga_rata tetap terbaca; harga_rata tersimpan bolak-balik', () {
      final lama = Bahan.fromMap('x', {
        'nama': 'Teh',
        'satuan': 'gram',
        'stok': 10,
        'harga_beli': 25000,
        'isi_kemasan': 500,
      });
      expect(lama.hargaRata, isNull);
      expect(lama.biayaPerSatuan, 50);
      final baru = lama.setelahPembelian(20, 55.5);
      expect(Bahan.fromMap('x', baru.toMap()).hargaRata, 55.5);
    });
  });

  group('Tahap A3 — menu tanpa resep tidak bisa dijual', () {
    test('Label status menu', () {
      expect(labelStatusMenu(menu('menu1')), 'Tersedia');
      // Es Teh Tarik: resep kosong → label resep, bukan Habis
      expect(labelStatusMenu(menu('menu4')), labelResepBelumDiisi);
      expect(menu('menu4').bisaDijual, isFalse);
      // Resep ada tapi ditandai tidak tersedia → Habis
      const habis = Menu(
        id: 'x',
        nama: 'Uji',
        kategori: 'Es Teh',
        harga: 5000,
        ketersediaan: false,
        resep: [
          ResepItem(bahanId: 'bahan1', namaBahan: 'Teh', jumlahPerGelas: 5),
        ],
      );
      expect(labelStatusMenu(habis), 'Habis');
    });

    test(
      'Penjualan menu tanpa resep ditolak, stok dan data tidak berubah',
      () async {
        final l = LayananMemori();
        final stokAwal = l.bahanSaatIni.map((b) => b.stok).toList();
        final hasil = await l.simpanPenjualan(
          keranjang: {'menu4': 1},
          gula: {},
          daftarMenu: menuAwal,
        );
        expect(hasil.berhasil, isFalse);
        expect(
          hasil.pesan,
          'Es Teh Tarik belum punya resep — isi resep dulu sebelum dijual.',
        );
        expect(l.semuaPenjualan, isEmpty);
        expect(l.bahanSaatIni.map((b) => b.stok).toList(), stokAwal);
      },
    );
  });

  group('Tahap A2 — metode bayar Tunai / QRIS', () {
    test('Disimpan di data transaksi; bawaan Tunai', () async {
      final l = LayananMemori();
      await l.simpanPenjualan(
        keranjang: {'menu1': 1},
        gula: {},
        daftarMenu: menuAwal,
      );
      await l.simpanPenjualan(
        keranjang: {'menu1': 2},
        gula: {},
        daftarMenu: menuAwal,
        metodeBayar: metodeQris,
      );
      expect(l.semuaPenjualan.map((p) => p.metodeBayar), [
        metodeTunai,
        metodeQris,
      ]);
      expect(l.semuaPenjualan.last.toMap()['metode_bayar'], 'QRIS');
    });

    test('Dokumen lama tanpa metode_bayar dibaca sebagai Tunai', () {
      final p = Penjualan.fromMap('lama', {
        'total': 5000,
        'items': [],
      }, tanggal: DateTime(2026));
      expect(p.metodeBayar, metodeTunai);
    });

    test('Total per metode untuk Laporan', () {
      Penjualan jual(int total, String metode) => Penjualan(
        tanggal: DateTime(2026),
        items: const [],
        total: total,
        metodeBayar: metode,
      );
      final hasil = totalPerMetodeBayar([
        jual(5000, metodeTunai),
        jual(7000, metodeQris),
        jual(8000, metodeTunai),
      ]);
      expect(hasil, {metodeTunai: 13000, metodeQris: 7000});
      // Tanpa penjualan: keduanya tetap tampil 0
      expect(totalPerMetodeBayar(const []), {metodeTunai: 0, metodeQris: 0});
    });

    test('Ubah penjualan bisa mengganti metode; tidak diisi = tetap', () async {
      final l = LayananMemori();
      await l.simpanPenjualan(
        keranjang: {'menu1': 1},
        gula: {},
        daftarMenu: menuAwal,
      );
      final id = l.semuaPenjualan.single.id;
      await l.ubahPenjualan(
        idPenjualan: id,
        keranjang: {'menu1': 1},
        gula: {},
        daftarMenu: menuAwal,
        metodeBayar: metodeQris,
      );
      expect(l.semuaPenjualan.single.metodeBayar, metodeQris);
      await l.ubahPenjualan(
        idPenjualan: id,
        keranjang: {'menu1': 2},
        gula: {},
        daftarMenu: menuAwal,
      );
      expect(l.semuaPenjualan.single.metodeBayar, metodeQris);
    });
  });

  test(
    'Model menu & penjualan bolak-balik toMap/fromMap tanpa kehilangan data',
    () {
      final m = menu('menu1');
      final kembali = Menu.fromMap(m.id, m.toMap());
      expect(kembali.nama, m.nama);
      expect(kembali.harga, m.harga);
      expect(kembali.resep.length, 3);
      expect(kembali.resep[1].namaBahan, 'Gula');
      expect(kembali.resep[1].jumlahPerGelas, 15);

      final b = Bahan.fromMap('bahan2', bahanAwal[1].toMap());
      expect(b.stok, 110);
      expect(b.biayaPerSatuan, 15);
    },
  );

  test('B1 — menyimpan penjualan mengurangi stok sesuai resep', () async {
    final layanan = LayananMemori();

    // Dua gelas Es Teh Manis
    final hasil = await layanan.simpanPenjualan(
      keranjang: {'menu1': 2},
      gula: {'menu1': 'Normal'},
      daftarMenu: menuAwal,
    );

    expect(hasil.berhasil, isTrue);
    expect(bahan(layanan, 'bahan1').stok, 100); // teh 110 − 2 × 5
    expect(bahan(layanan, 'bahan2').stok, 80); // gula 110 − 2 × 15
    expect(bahan(layanan, 'bahan4').stok, 198); // gelas 200 − 2
  });

  test(
    'B1 + B2 — penjualan tercatat dengan total dan laba kotor benar',
    () async {
      final layanan = LayananMemori();
      await layanan.simpanPenjualan(
        keranjang: {'menu1': 2},
        gula: {'menu1': 'Normal'},
        daftarMenu: menuAwal,
      );

      expect(layanan.semuaPenjualan.length, 1);
      final p = layanan.semuaPenjualan.single;
      expect(p.total, 10000); // 2 × Rp 5.000
      expect(p.totalBiayaBahan, 1550); // 2 × Rp 775
      expect(p.labaKotor, 8450);
      expect(p.idPengguna, 'uji-1');
    },
  );

  test('B3 — stok tidak cukup ditolak, data tidak berubah', () async {
    final layanan = LayananMemori();
    final stokSebelum = {for (final b in layanan.bahanSaatIni) b.id: b.stok};

    // Delapan gelas butuh 120 gram gula — melebihi stok 110 gram.
    final hasil = await layanan.simpanPenjualan(
      keranjang: {'menu1': 8},
      gula: {'menu1': 'Normal'},
      daftarMenu: menuAwal,
    );

    expect(hasil.berhasil, isFalse);
    expect(hasil.pesan, 'Stok bahan tidak cukup — Gula kurang 10 gram');
    for (final b in layanan.bahanSaatIni) {
      expect(b.stok, stokSebelum[b.id]);
    }
    expect(layanan.semuaPenjualan, isEmpty);
  });

  test('Keranjang kosong ditolak dengan pesan Lengkapi data', () async {
    final layanan = LayananMemori();
    final hasil = await layanan.simpanPenjualan(
      keranjang: {},
      gula: {},
      daftarMenu: menuAwal,
    );

    expect(hasil.berhasil, isFalse);
    expect(hasil.pesan, contains('Lengkapi data'));
    expect(layanan.semuaPenjualan, isEmpty);
  });

  test(
    'Isolasi akun — penjualan akun pertama tidak tampil di akun kedua',
    () async {
      final layanan = LayananMemori(uidAktif: 'akun-a');
      await layanan.simpanPenjualan(
        keranjang: {'menu1': 1},
        gula: {},
        daftarMenu: menuAwal,
      );

      expect((await layanan.streamPenjualanSaya().first).length, 1);

      layanan.uidAktif = 'akun-b';
      expect(await layanan.streamPenjualanSaya().first, isEmpty);
    },
  );

  test('Status stok mengikuti batas minimum', () {
    final teh = bahanAwal.first; // minimum 100
    expect(statusStok(teh.denganStok(50)), 'Menipis');
    expect(statusStok(teh.denganStok(0)), 'Habis');
    expect(statusStok(teh.denganStok(500)), 'Aman');
  });

  test('Profil pengguna: nama dari mode Daftar disimpan', () async {
    final layanan = LayananMemori(uidAktif: 'akun-a');
    await layanan.simpanPenggunaSaatLogin(
      uid: 'akun-a',
      email: 'pemilik@esteh.id',
      namaLengkap: 'Bu Rina',
    );
    final profil = await layanan.streamPenggunaSaya().first;
    expect(profil?.namaLengkap, 'Bu Rina');

    // Masuk ulang tanpa nama tidak menimpa nama yang sudah ada
    await layanan.simpanPenggunaSaatLogin(
      uid: 'akun-a',
      email: 'pemilik@esteh.id',
    );
    expect((await layanan.streamPenggunaSaya().first)?.namaLengkap, 'Bu Rina');
  });

  group('Minggu 11 — ubah & hapus penjualan', () {
    Future<String> jual(LayananMemori l, Map<String, int> keranjang) async {
      final hasil = await l.simpanPenjualan(
        keranjang: keranjang,
        gula: {},
        daftarMenu: menuAwal,
      );
      expect(hasil.berhasil, isTrue, reason: hasil.pesan);
      return l.semuaPenjualan.last.id;
    }

    test('Ubah valid — stok disesuaikan, pemilik & tanggal tetap', () async {
      final l = LayananMemori(uidAktif: 'akun-a');
      final id = await jual(l, {'menu1': 2}); // gula 110 → 80
      final tanggalAwal = l.semuaPenjualan.single.tanggal;

      final hasil = await l.ubahPenjualan(
        idPenjualan: id,
        keranjang: {'menu1': 3},
        gula: {'menu1': 'Less'},
        daftarMenu: menuAwal,
      );

      expect(hasil.berhasil, isTrue, reason: hasil.pesan);
      final p = l.semuaPenjualan.single;
      expect(p.total, 15000);
      expect(p.items.single.tingkatGula, 'Less');
      expect(p.idPengguna, 'akun-a'); // field audit tetap
      expect(p.tanggal, tanggalAwal);
      expect(p.status, statusTercatat);
      expect(p.diubahPada, isNotNull);
      expect(bahan(l, 'bahan2').stok, 65); // 110 − 3 × 15
      expect(bahan(l, 'bahan1').stok, 95); // 110 − 3 × 5
    });

    test('Ubah tanpa menambah jumlah tidak ditolak (stok lama dikembalikan dulu)', () async {
      final l = LayananMemori();
      final id = await jual(l, {'menu1': 2}); // gula 80
      await jual(l, {'menu1': 5}); // gula 5

      // Tetap 2 gelas: butuh 30 g, stok tinggal 5 g + 30 g milik penjualan ini
      final hasil = await l.ubahPenjualan(
        idPenjualan: id,
        keranjang: {'menu1': 2},
        gula: {'menu1': 'Extra'},
        daftarMenu: menuAwal,
      );

      expect(hasil.berhasil, isTrue, reason: hasil.pesan);
      expect(bahan(l, 'bahan2').stok, 5);
    });

    test('Ubah melebihi stok ditolak, data lama utuh', () async {
      final l = LayananMemori();
      final id = await jual(l, {'menu1': 2}); // gula 80

      final hasil = await l.ubahPenjualan(
        idPenjualan: id,
        keranjang: {'menu1': 8}, // butuh 120 g, tersedia 80 + 30 = 110 g
        gula: {},
        daftarMenu: menuAwal,
      );

      expect(hasil.berhasil, isFalse);
      expect(hasil.pesan, 'Stok bahan tidak cukup — Gula kurang 10 gram');
      expect(l.semuaPenjualan.single.total, 10000);
      expect(bahan(l, 'bahan2').stok, 80);
    });

    test(
      'Ubah ke menu lain — bahan yang tidak dipakai lagi dikembalikan',
      () async {
        final l = LayananMemori();
        final id = await jual(l, {'menu1': 2}); // gula 80, susu 500

        final hasil = await l.ubahPenjualan(
          idPenjualan: id,
          keranjang: {'menu2': 1}, // Es Teh Susu: tanpa gula, 30 ml susu
          gula: {},
          daftarMenu: menuAwal,
        );

        expect(hasil.berhasil, isTrue, reason: hasil.pesan);
        expect(bahan(l, 'bahan2').stok, 110); // gula kembali utuh
        expect(bahan(l, 'bahan3').stok, 470);
      },
    );

    test('Hapus mengembalikan stok dan menghilangkan penjualan', () async {
      final l = LayananMemori();
      final id = await jual(l, {'menu1': 2});

      final hasil = await l.hapusPenjualan(
        idPenjualan: id,
        daftarMenu: menuAwal,
      );

      expect(hasil.berhasil, isTrue);
      expect(l.semuaPenjualan, isEmpty);
      expect(bahan(l, 'bahan2').stok, 110);
      expect(bahan(l, 'bahan4').stok, 200);
    });

    test('Status Dikunci tidak bisa diubah maupun dihapus', () async {
      final l = LayananMemori();
      final id = await jual(l, {'menu1': 1});
      l.aturStatusPenjualan(id, statusDikunci);

      final ubah = await l.ubahPenjualan(
        idPenjualan: id,
        keranjang: {'menu1': 2},
        gula: {},
        daftarMenu: menuAwal,
      );
      final hapus = await l.hapusPenjualan(
        idPenjualan: id,
        daftarMenu: menuAwal,
      );

      expect(ubah.berhasil, isFalse);
      expect(ubah.pesan, 'Penjualan berstatus Dikunci tidak bisa diubah.');
      expect(hapus.berhasil, isFalse);
      expect(l.semuaPenjualan.single.bisaDiubah, isFalse);
    });

    test('Penjualan milik akun lain ditolak', () async {
      final l = LayananMemori(uidAktif: 'akun-a');
      final id = await jual(l, {'menu1': 1});

      l.uidAktif = 'akun-b';
      final hasil = await l.hapusPenjualan(
        idPenjualan: id,
        daftarMenu: menuAwal,
      );

      expect(hasil.berhasil, isFalse);
      expect(
        hasil.pesan,
        'Penjualan ini bukan milik Anda, tidak bisa dihapus.',
      );
      expect(l.semuaPenjualan.length, 1);
    });
  });
}
