import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../data/data_simulasi.dart';
import 'layanan_es_teh.dart';

/// Implementasi asli: data disimpan di Cloud Firestore.
///
/// Collection:
/// - users/{uid}        profil pengguna
/// - menu/{idMenu}      menu + resep (denormalisasi nama_bahan)
/// - bahan/{idBahan}    stok bahan baku
/// - penjualan/{auto}   transaksi milik satu pengguna (id_pengguna)
class LayananFirestore implements LayananEsTeh {
  final FirebaseFirestore _db;
  final FirebaseAuth _auth;

  LayananFirestore({FirebaseFirestore? db, FirebaseAuth? auth})
    : _db = db ?? FirebaseFirestore.instance,
      _auth = auth ?? FirebaseAuth.instance;

  CollectionReference<Map<String, dynamic>> get _users =>
      _db.collection('users');
  CollectionReference<Map<String, dynamic>> get _menu => _db.collection('menu');
  CollectionReference<Map<String, dynamic>> get _bahan =>
      _db.collection('bahan');
  CollectionReference<Map<String, dynamic>> get _penjualan =>
      _db.collection('penjualan');

  /// Timestamp dari server; null selama tulisan masih menunggu konfirmasi
  /// (dianggap "baru saja").
  DateTime _waktu(Object? nilai) =>
      nilai is Timestamp ? nilai.toDate() : DateTime.now();

  // ===== READ (real-time) =====

  @override
  Stream<Pengguna?> streamPenggunaSaya() {
    final user = _auth.currentUser;
    if (user == null) return Stream.value(null);
    return _users.doc(user.uid).snapshots().map((snap) {
      final data = snap.data();
      return data == null ? null : Pengguna.fromMap(snap.id, data);
    });
  }

  @override
  Stream<List<Menu>> streamMenu() {
    return _menu.snapshots().map((snap) {
      final daftar = snap.docs
          .map(
            (d) => Menu.fromMap(
              d.id,
              d.data(),
              dibuatPada: _waktu(d.data()['dibuat_pada']),
            ),
          )
          .toList();
      // Terbaru di atas; data awal (waktu sama) diurutkan menurut ID.
      daftar.sort((a, b) {
        final w = b.dibuatPada!.compareTo(a.dibuatPada!);
        return w != 0 ? w : a.id.compareTo(b.id);
      });
      return daftar;
    });
  }

  @override
  Stream<List<Bahan>> streamBahan() {
    return _bahan.snapshots().map((snap) {
      final daftar =
          snap.docs.map((d) => Bahan.fromMap(d.id, d.data())).toList()
            ..sort((a, b) => a.id.compareTo(b.id));
      return daftar;
    });
  }

  /// Hanya satu where() di Firestore; pengurutan dilakukan di Dart agar
  /// tidak memerlukan composite index.
  @override
  Stream<List<Penjualan>> streamPenjualanSaya() {
    final user = _auth.currentUser;
    if (user == null) return Stream.value(const []);
    return _penjualan.where('id_pengguna', isEqualTo: user.uid).snapshots().map(
      (snap) {
        final daftar =
            snap.docs
                .map(
                  (d) => Penjualan.fromMap(
                    d.id,
                    d.data(),
                    tanggal: _waktu(d.data()['tanggal']),
                    diubahPada: d.data()['diubah_pada'] is Timestamp
                        ? (d.data()['diubah_pada'] as Timestamp).toDate()
                        : null,
                  ),
                )
                .toList()
              ..sort((a, b) => b.tanggal.compareTo(a.tanggal));
        return daftar;
      },
    );
  }

  // ===== Minggu 15: Multi-role (READ) =====

  Penjualan _penjualanDari(QueryDocumentSnapshot<Map<String, dynamic>> d) =>
      Penjualan.fromMap(
        d.id,
        d.data(),
        tanggal: _waktu(d.data()['tanggal']),
        diubahPada: d.data()['diubah_pada'] is Timestamp
            ? (d.data()['diubah_pada'] as Timestamp).toDate()
            : null,
      );

  /// Hanya pemilik yang diizinkan Rules membaca semua penjualan.
  @override
  Stream<List<Penjualan>> streamSemuaPenjualan() {
    return _penjualan.snapshots().map((snap) {
      return snap.docs.map(_penjualanDari).toList()
        ..sort((a, b) => b.tanggal.compareTo(a.tanggal));
    });
  }

  @override
  Stream<List<Pengguna>> streamSemuaPengguna() {
    return _users.snapshots().map(
      (snap) => snap.docs.map((d) => Pengguna.fromMap(d.id, d.data())).toList(),
    );
  }

  CollectionReference<Map<String, dynamic>> get _permintaan =>
      _db.collection('permintaan');

  List<Permintaan> _urutPermintaan(QuerySnapshot<Map<String, dynamic>> snap) {
    final daftar = snap.docs
        .map(
          (d) => Permintaan.fromMap(
            d.id,
            d.data(),
            dibuatPada: _waktu(d.data()['dibuat_pada']),
            diputusPada: d.data()['diputus_pada'] is Timestamp
                ? (d.data()['diputus_pada'] as Timestamp).toDate()
                : null,
          ),
        )
        .toList();
    // Menunggu di atas, lalu terbaru di atas (diurutkan di Dart: tanpa index)
    daftar.sort((a, b) {
      if (a.menunggu != b.menunggu) return a.menunggu ? -1 : 1;
      return b.dibuatPada.compareTo(a.dibuatPada);
    });
    return daftar;
  }

  @override
  Stream<List<Permintaan>> streamPermintaanSaya() {
    final user = _auth.currentUser;
    if (user == null) return Stream.value(const []);
    return _permintaan
        .where('id_pengguna', isEqualTo: user.uid)
        .snapshots()
        .map(_urutPermintaan);
  }

  @override
  Stream<List<Permintaan>> streamSemuaPermintaan() =>
      _permintaan.snapshots().map(_urutPermintaan);

  // ===== Minggu 15: Multi-role (WRITE) =====

  @override
  Future<HasilSimpan> ajukanPermintaan({
    required String idBahan,
    required double jumlah,
    String catatan = '',
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      return const HasilSimpan(false, 'Sesi berakhir. Silakan masuk kembali.');
    }
    final salah = validasiPermintaan(idBahan: idBahan, jumlah: jumlah);
    if (salah != null) return HasilSimpan(false, salah);
    try {
      final bahanSnap = await _bahan
          .doc(idBahan)
          .get()
          .timeout(batasWaktuServer);
      final bahanData = bahanSnap.data();
      if (bahanData == null) {
        return const HasilSimpan(false, 'Bahan tidak ditemukan.');
      }
      final bahan = Bahan.fromMap(bahanSnap.id, bahanData);
      final profil = await _users.doc(user.uid).get().timeout(batasWaktuServer);
      final nama =
          (profil.data()?['nama_lengkap'] as String?) ??
          (user.email ?? '').split('@').first;

      final ref = _permintaan.doc();
      await ref
          .set({
            ...Permintaan(
              id: ref.id,
              idPengguna: user.uid,
              namaPengaju: nama,
              idBahan: bahan.id,
              namaBahan: bahan.nama,
              satuan: bahan.satuan,
              jumlah: jumlah,
              catatan: catatan.trim(),
              dibuatPada: DateTime.now(),
            ).toMap(),
            'dibuat_pada': FieldValue.serverTimestamp(),
          })
          .timeout(batasWaktuServer);
      return HasilSimpan(
        true,
        'Permintaan ${bahan.nama} ${formatJumlah(jumlah)} ${bahan.satuan} terkirim ke pemilik',
      );
    } on TimeoutException {
      return const HasilSimpan(false, pesanBatasWaktu);
    } on FirebaseException catch (e) {
      return HasilSimpan(false, pesanGagalFirestore(e.code));
    } catch (e) {
      debugPrint('Galat ajukan permintaan: $e');
      return const HasilSimpan(false, pesanTidakTerhubung);
    }
  }

  @override
  Future<HasilSimpan> putuskanPermintaan({
    required String idPermintaan,
    required bool setuju,
    String alasan = '',
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      return const HasilSimpan(false, 'Sesi berakhir. Silakan masuk kembali.');
    }
    if (!setuju) {
      final salah = validasiAlasanTolak(alasan);
      if (salah != null) return HasilSimpan(false, salah);
    }
    final ref = _permintaan.doc(idPermintaan);
    try {
      return await _db
          .runTransaction<HasilSimpan>((tx) async {
            final snap = await tx.get(ref);
            final data = snap.data();
            if (data == null) {
              return const HasilSimpan(false, 'Permintaan tidak ditemukan.');
            }
            if ((data['status'] as String?) != statusMenunggu) {
              return const HasilSimpan(
                false,
                'Permintaan ini sudah diputuskan.',
              );
            }
            tx.update(ref, {
              'status': setuju ? statusDisetujui : statusDitolak,
              'alasan': alasan.trim(),
              'diputus_pada': FieldValue.serverTimestamp(),
              'id_pemutus': user.uid,
            });
            return HasilSimpan(
              true,
              setuju ? 'Permintaan disetujui' : 'Permintaan ditolak',
            );
          })
          .timeout(batasWaktuServer);
    } on TimeoutException {
      return const HasilSimpan(false, pesanBatasWaktu);
    } on FirebaseException catch (e) {
      return HasilSimpan(false, pesanGagalFirestore(e.code));
    } catch (e) {
      debugPrint('Galat putuskan permintaan: $e');
      return const HasilSimpan(false, pesanTidakTerhubung);
    }
  }

  // ===== CREATE =====

  @override
  Future<void> simpanPenggunaSaatLogin({
    required String uid,
    required String email,
    String? namaLengkap,
  }) async {
    final ref = _users.doc(uid);
    final nama = (namaLengkap ?? '').trim();

    if (nama.isNotEmpty) {
      // Mode Daftar: simpan nama lengkap dari form (menimpa nama bawaan).
      await ref.set({
        'id_pengguna': uid,
        'nama_lengkap': nama,
        'email': email,
        'peran': peranKaryawan, // Tahap B: akun baru selalu karyawan
        'dibuat_pada': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      return;
    }

    // Mode Masuk: buat dokumen hanya bila belum ada (mis. akun Minggu 9).
    // Transaction mencegah menimpa nama yang baru saja disimpan mode Daftar.
    await _db.runTransaction((tx) async {
      final snap = await tx.get(ref);
      if (snap.exists) return;
      tx.set(ref, {
        'id_pengguna': uid,
        'nama_lengkap': email.split('@').first,
        'email': email,
        'peran': peranKaryawan, // Tahap B: akun baru selalu karyawan
        'dibuat_pada': FieldValue.serverTimestamp(),
      });
    });
  }

  @override
  Future<void> isiDataAwalJikaKosong() async {
    // Minggu 14 (BUG-02): cek ke SERVER, bukan cache lokal. Cache yang
    // kosong saat offline bisa membuat data awal menimpa stok yang asli.
    const dariServer = GetOptions(source: Source.server);
    final cekMenu = await _menu.limit(1).get(dariServer);
    final cekBahan = await _bahan.limit(1).get(dariServer);
    if (cekMenu.docs.isNotEmpty && cekBahan.docs.isNotEmpty) return;

    // WriteBatch: semua dokumen awal ditulis sekaligus dalam satu operasi.
    final batch = _db.batch();
    if (cekMenu.docs.isEmpty) {
      for (final m in menuAwal) {
        batch.set(_menu.doc(m.id), {
          ...m.toMap(),
          'dibuat_pada': FieldValue.serverTimestamp(),
        });
      }
    }
    if (cekBahan.docs.isEmpty) {
      for (final b in bahanAwal) {
        batch.set(_bahan.doc(b.id), b.toMap());
      }
    }
    await batch.commit();
  }

  @override
  Future<void> siapkanSesi() async {
    final user = _auth.currentUser;
    if (user == null) return;
    await simpanPenggunaSaatLogin(uid: user.uid, email: user.email ?? '');
    await isiDataAwalJikaKosong();
  }

  @override
  Future<void> tambahMenu({
    required String nama,
    required String kategori,
    required int harga,
    required bool ketersediaan,
  }) async {
    // Cek duplikat di server, bukan hanya di layar
    final semua = await _menu.get();
    final daftar = semua.docs.map((d) => Menu.fromMap(d.id, d.data())).toList();
    final pesan = validasiNamaMenu(nama, daftar);
    if (pesan != null) throw NamaMenuDuplikatException(pesan);

    final ref = _menu.doc(); // auto-ID
    await ref.set({
      ...Menu(
        id: ref.id,
        nama: nama.trim(),
        kategori: kategori,
        harga: harga,
        ketersediaan: ketersediaan,
      ).toMap(),
      'dibuat_pada': FieldValue.serverTimestamp(),
    });
  }

  /// Transaction: stok dibaca ulang dari server, divalidasi (B3), lalu
  /// pengurangan stok (B1) dan dokumen penjualan (B2) ditulis bersamaan.
  /// Jika stok tidak cukup, tidak ada satu dokumen pun yang berubah.
  @override
  Future<HasilSimpan> simpanPenjualan({
    required Map<String, int> keranjang,
    required Map<String, String> gula,
    required List<Menu> daftarMenu,
    String metodeBayar = metodeTunai,
    String? idPenjualan,
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      return const HasilSimpan(false, 'Sesi berakhir. Silakan masuk kembali.');
    }

    final idBahan = kebutuhanBahanKeranjang(
      keranjang,
      daftarMenu,
    ).keys.toList();
    // Minggu 14 (BUG-07): id dari halaman dipakai ulang saat simpan diulang
    final ref = _penjualan.doc(idPenjualan);

    try {
      return await _db
          .runTransaction<HasilSimpan>((tx) async {
            // Sudah tersimpan oleh percobaan sebelumnya (mis. koneksi sempat putus)
            final sudahAda = await tx.get(ref);
            if (sudahAda.exists) {
              return const HasilSimpan(
                true,
                'Penjualan sudah tersimpan sebelumnya.',
              );
            }
            final bahanTerbaru = <Bahan>[];
            for (final id in idBahan) {
              final snap = await tx.get(_bahan.doc(id));
              final data = snap.data();
              if (data != null) bahanTerbaru.add(Bahan.fromMap(snap.id, data));
            }

            final hasil = susunPenjualan(
              keranjang: keranjang,
              gula: gula,
              daftarMenu: daftarMenu,
              daftarBahan: bahanTerbaru,
              idPengguna: user.uid,
              metodeBayar: metodeBayar,
            );
            final rencana = hasil.rencana;
            if (rencana == null) return HasilSimpan(false, hasil.pesanGagal!);

            rencana.stokBaru.forEach((id, stok) {
              tx.update(_bahan.doc(id), {'stok': stok});
            });
            tx.set(ref, {
              ...rencana.penjualan.toMap(),
              'id_penjualan': ref.id,
              'tanggal': FieldValue.serverTimestamp(),
            });
            return HasilSimpan(
              true,
              'Penjualan tersimpan — Total ${formatRupiah(rencana.penjualan.total)}',
            );
          })
          .timeout(batasWaktuServer);
    } on TimeoutException {
      return const HasilSimpan(false, pesanBatasWaktu);
    } on FirebaseException catch (e) {
      return HasilSimpan(false, pesanGagalFirestore(e.code));
    } catch (e) {
      // Minggu 14 (BUG-07): galat lain dari SDK web saat jaringan putus
      // tidak boleh lolos — kalau lolos, tombol Simpan berputar selamanya.
      debugPrint('Galat tak terduga saat menyimpan: $e');
      return const HasilSimpan(false, pesanTidakTerhubung);
    }
  }

  // ===== UPDATE & DELETE (Minggu 11) =====

  /// Baca bahan-bahan tertentu di dalam transaction.
  Future<List<Bahan>> _bacaBahan(
    Transaction tx,
    Iterable<String> idBahan,
  ) async {
    final hasil = <Bahan>[];
    for (final id in idBahan) {
      final snap = await tx.get(_bahan.doc(id));
      final data = snap.data();
      if (data != null) hasil.add(Bahan.fromMap(snap.id, data));
    }
    return hasil;
  }

  /// Urutan pemeriksaan: sudah login → dokumen ada → pemilik → status
  /// Tercatat → stok cukup (penjualan lama dikembalikan dulu) → update().
  /// update() hanya menyebut isi penjualan, sehingga id_pengguna, tanggal,
  /// dan status tidak ikut berubah.
  @override
  Future<HasilSimpan> ubahPenjualan({
    required String idPenjualan,
    required Map<String, int> keranjang,
    required Map<String, String> gula,
    required List<Menu> daftarMenu,
    String? metodeBayar,
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      return const HasilSimpan(false, 'Sesi berakhir. Silakan masuk kembali.');
    }
    final ref = _penjualan.doc(idPenjualan);

    try {
      return await _db
          .runTransaction<HasilSimpan>((tx) async {
            final snap = await tx.get(ref);
            final data = snap.data();
            if (data == null) {
              return const HasilSimpan(false, 'Penjualan tidak ditemukan.');
            }
            final lama = Penjualan.fromMap(
              snap.id,
              data,
              tanggal: _waktu(data['tanggal']),
            );

            final alasan = alasanTidakBoleh(
              penjualan: lama,
              uidAktif: user.uid,
              aksi: 'diubah',
            );
            if (alasan != null) return HasilSimpan(false, alasan);

            final idBahan = {
              ...kebutuhanBahanKeranjang(lama.keranjang, daftarMenu).keys,
              ...kebutuhanBahanKeranjang(keranjang, daftarMenu).keys,
            };
            final bahanTerbaru = await _bacaBahan(tx, idBahan);

            final hasil = susunUbahPenjualan(
              lama: lama,
              keranjang: keranjang,
              gula: gula,
              daftarMenu: daftarMenu,
              daftarBahan: bahanTerbaru,
              metodeBayar: metodeBayar,
            );
            final rencana = hasil.rencana;
            if (rencana == null) return HasilSimpan(false, hasil.pesanGagal!);

            rencana.stokBaru.forEach((id, stok) {
              tx.update(_bahan.doc(id), {'stok': stok});
            });
            final baru = rencana.penjualan;
            tx.update(ref, {
              'items': baru.items.map((i) => i.toMap()).toList(),
              'total': baru.total,
              'biaya_bahan': baru.totalBiayaBahan,
              'laba_kotor': baru.labaKotor,
              'metode_bayar': baru.metodeBayar,
              'diubah_pada': FieldValue.serverTimestamp(),
            });
            return HasilSimpan(
              true,
              'Perubahan tersimpan — Total ${formatRupiah(baru.total)}',
            );
          })
          .timeout(batasWaktuServer);
    } on TimeoutException {
      return const HasilSimpan(false, pesanBatasWaktu);
    } on FirebaseException catch (e) {
      return HasilSimpan(false, pesanGagalFirestore(e.code));
    } catch (e) {
      // Minggu 14 (BUG-07): galat lain dari SDK web saat jaringan putus
      // tidak boleh lolos — kalau lolos, tombol Simpan berputar selamanya.
      debugPrint('Galat tak terduga saat menyimpan: $e');
      return const HasilSimpan(false, pesanTidakTerhubung);
    }
  }

  /// Hapus penjualan: stok bahan dikembalikan lalu dokumen dihapus,
  /// keduanya dalam satu transaction.
  @override
  Future<HasilSimpan> hapusPenjualan({
    required String idPenjualan,
    required List<Menu> daftarMenu,
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      return const HasilSimpan(false, 'Sesi berakhir. Silakan masuk kembali.');
    }
    final ref = _penjualan.doc(idPenjualan);

    try {
      return await _db
          .runTransaction<HasilSimpan>((tx) async {
            final snap = await tx.get(ref);
            final data = snap.data();
            if (data == null) {
              return const HasilSimpan(false, 'Penjualan tidak ditemukan.');
            }
            final lama = Penjualan.fromMap(
              snap.id,
              data,
              tanggal: _waktu(data['tanggal']),
            );

            final alasan = alasanTidakBoleh(
              penjualan: lama,
              uidAktif: user.uid,
              aksi: 'dihapus',
            );
            if (alasan != null) return HasilSimpan(false, alasan);

            final idBahan = kebutuhanBahanKeranjang(
              lama.keranjang,
              daftarMenu,
            ).keys;
            final bahanTerbaru = await _bacaBahan(tx, idBahan);

            stokSetelahBatal(lama, daftarMenu, bahanTerbaru).forEach((
              id,
              stok,
            ) {
              tx.update(_bahan.doc(id), {'stok': stok});
            });
            tx.delete(ref);
            return const HasilSimpan(
              true,
              'Penjualan dihapus — stok bahan dikembalikan',
            );
          })
          .timeout(batasWaktuServer);
    } on TimeoutException {
      return const HasilSimpan(false, pesanBatasWaktu);
    } on FirebaseException catch (e) {
      return HasilSimpan(false, pesanGagalFirestore(e.code));
    } catch (e) {
      // Minggu 14 (BUG-07): galat lain dari SDK web saat jaringan putus
      // tidak boleh lolos — kalau lolos, tombol Simpan berputar selamanya.
      debugPrint('Galat tak terduga saat menyimpan: $e');
      return const HasilSimpan(false, pesanTidakTerhubung);
    }
  }

  // ===== Tahap C: Catat Pembelian =====

  /// Satu transaction: baca bahan terbaru → hitung stok & harga rata-rata
  /// baru → update bahan + buat dokumen pembelian. Bila salah satu gagal,
  /// tidak ada yang berubah.
  @override
  Future<HasilSimpan> catatPembelian({
    required String idBahan,
    required double jumlahBeli,
    required int hargaTotal,
    String? idPembelian,
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      return const HasilSimpan(false, 'Sesi berakhir. Silakan masuk kembali.');
    }
    final salah = validasiPembelian(
      jumlahBeli: jumlahBeli,
      hargaTotal: hargaTotal,
    );
    if (salah != null) return HasilSimpan(false, salah);

    final refBahan = _bahan.doc(idBahan);
    final refPembelian = _db.collection('pembelian').doc(idPembelian);
    try {
      return await _db
          .runTransaction<HasilSimpan>((tx) async {
            final sudahAda = await tx.get(refPembelian);
            if (sudahAda.exists) {
              return const HasilSimpan(
                true,
                'Pembelian sudah tersimpan sebelumnya.',
              );
            }
            final snap = await tx.get(refBahan);
            final data = snap.data();
            if (data == null) {
              return const HasilSimpan(false, 'Bahan tidak ditemukan.');
            }
            final bahan = Bahan.fromMap(snap.id, data);
            final h = hitungPembelian(
              bahan: bahan,
              jumlahBeli: jumlahBeli,
              hargaTotal: hargaTotal,
            );

            tx.update(refBahan, {
              'stok': h.stokBaru,
              'harga_rata': h.hargaRataBaru,
            });
            tx.set(refPembelian, {
              ...Pembelian(
                id: refPembelian.id,
                idPengguna: user.uid,
                idBahan: bahan.id,
                namaBahan: bahan.nama,
                satuan: bahan.satuan,
                jumlah: jumlahBeli,
                hargaTotal: hargaTotal,
                stokLama: h.stokLama,
                stokBaru: h.stokBaru,
                hargaRataLama: h.hargaRataLama,
                hargaRataBaru: h.hargaRataBaru,
                tanggal: DateTime.now(),
              ).toMap(),
              'tanggal': FieldValue.serverTimestamp(),
            });
            return HasilSimpan(
              true,
              'Pembelian tersimpan — stok ${bahan.nama} ${formatJumlah(h.stokBaru)} ${bahan.satuan}',
            );
          })
          .timeout(batasWaktuServer);
    } on TimeoutException {
      return const HasilSimpan(false, pesanBatasWaktu);
    } on FirebaseException catch (e) {
      return HasilSimpan(false, pesanGagalFirestore(e.code));
    } catch (e) {
      // Minggu 14 (BUG-07): galat lain dari SDK web saat jaringan putus
      // tidak boleh lolos — kalau lolos, tombol Simpan berputar selamanya.
      debugPrint('Galat tak terduga saat menyimpan: $e');
      return const HasilSimpan(false, pesanTidakTerhubung);
    }
  }
}

/// Pesan ramah untuk kode error Firestore.
String pesanGagalFirestore(String kode) {
  switch (kode) {
    case 'permission-denied':
      return 'Akses ditolak — data ini bukan milik Anda atau sudah dikunci.';
    case 'not-found':
      return 'Data tidak ditemukan, mungkin sudah dihapus.';
    case 'unavailable':
      return pesanTidakTerhubung;
    default:
      return 'Gagal menyimpan ($kode). Silakan coba lagi.';
  }
}
