import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:es_teh_app/data/data_simulasi.dart';
import 'package:es_teh_app/main.dart';
import 'package:es_teh_app/pages/halaman_utama.dart';
import 'package:es_teh_app/services/layanan_memori.dart';

/// Minggu 12 — uji alur bisnis inti dari awal sampai akhir:
/// Menu → Mulai Catat Penjualan → atur jumlah → Simpan → Laporan → Ubah/Hapus.
/// Memakai LayananMemori dan data tetap supaya hasilnya tidak acak.
void main() {
  late LayananMemori layanan;

  setUp(() => layanan = LayananMemori());

  const ukuranPonsel = Size(420, 1400);
  const ukuranWeb = Size(1600, 1200);

  Future<void> buka(WidgetTester tester, Size ukuran) async {
    tester.view.physicalSize = ukuran;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      EsTehApp(layanan: layanan, halamanAwal: const HalamanUtama()),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tambahGelas(
    WidgetTester tester,
    String namaMenu,
    int kali,
  ) async {
    final kartu = find.ancestor(
      of: find.text(namaMenu),
      matching: find.byType(Card),
    );
    final tombolTambah = find.descendant(
      of: kartu,
      matching: find.byIcon(Icons.add_circle_outline),
    );
    for (var i = 0; i < kali; i++) {
      await tester.tap(tombolTambah);
      await tester.pump();
    }
  }

  Future<void> mulaiDariMenu(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('tombol-mulai-jual')));
    await tester.pumpAndSettle();
  }

  Future<void> simpanPenjualan(WidgetTester tester) async {
    await tester.tap(find.text('Simpan Penjualan'));
    await tester.pumpAndSettle();
  }

  testWidgets(
    'Alur 1 — alur penuh: Menu → Penjualan → Simpan → otomatis ke Laporan',
    (tester) async {
      await buka(tester, ukuranPonsel);
      expect(find.byType(NavigationBar), findsOneWidget);
      expect(find.text('Alur pencatatan penjualan'), findsOneWidget);

      await mulaiDariMenu(tester);
      expect(find.text('Simpan Penjualan'), findsOneWidget);

      await tambahGelas(tester, 'Es Teh Manis', 2);
      await simpanPenjualan(tester);

      // Pengguna otomatis berada di Laporan dan data baru langsung tampil
      expect(find.text('Simpan Penjualan'), findsNothing);
      expect(find.text('Rincian Penjualan'), findsOneWidget);
      expect(find.text('Rp 10.000 • Tercatat'), findsOneWidget);
      expect(
        find.text('Penjualan tersimpan — Total Rp 10.000'),
        findsOneWidget,
      );
      expect(layanan.semuaPenjualan.length, 1);
    },
  );

  testWidgets(
    'Alur 2 — layar lebar: NavigationRail aktif, isi ≤ 900 px, alur tetap berhasil',
    (tester) async {
      await buka(tester, ukuranWeb);
      expect(find.byType(NavigationRail), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);
      expect(tester.getSize(find.byType(AppBar)).width, lessThanOrEqualTo(900));

      await mulaiDariMenu(tester);
      expect(tester.getSize(find.byType(AppBar)).width, lessThanOrEqualTo(900));
      await tambahGelas(tester, 'Es Teh Manis', 1);
      await simpanPenjualan(tester);

      expect(find.text('Rincian Penjualan'), findsOneWidget);
      expect(find.text('Rp 5.000 • Tercatat'), findsOneWidget);
    },
  );

  testWidgets('Alur 3 — jalur gagal: stok kurang → pesan, tetap di Penjualan', (
    tester,
  ) async {
    await buka(tester, ukuranPonsel);
    await mulaiDariMenu(tester);

    // 8 gelas butuh 120 g gula, stok hanya 110 g
    await tambahGelas(tester, 'Es Teh Manis', 8);
    await simpanPenjualan(tester);

    expect(
      find.text('Stok bahan tidak cukup — Gula kurang 10 gram'),
      findsOneWidget,
    );
    expect(
      find.text('Simpan Penjualan'),
      findsOneWidget,
    ); // tab tidak berpindah
    expect(find.text('Rincian Penjualan'), findsNothing);
    expect(find.text('8'), findsOneWidget); // keranjang tetap, bisa diperbaiki
    expect(layanan.semuaPenjualan, isEmpty);
  });

  testWidgets(
    'Alur 4 — ubah lalu hapus dari Laporan, daftar terbarui tanpa refresh',
    (tester) async {
      await buka(tester, ukuranPonsel);
      await mulaiDariMenu(tester);
      await tambahGelas(tester, 'Es Teh Manis', 2);
      await simpanPenjualan(tester);

      // Tutup SnackBar "tersimpan" dulu: di layar ponsel ia bisa menutupi
      // tombol Simpan Perubahan di halaman ubah.
      tester
          .state<ScaffoldMessengerState>(find.byType(ScaffoldMessenger).first)
          .removeCurrentSnackBar();
      await tester.pumpAndSettle();

      // Ubah: 2 → 3 gelas
      await tester.tap(find.byKey(const Key('aksi-jual-1')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ubah').last);
      await tester.pumpAndSettle();
      await tambahGelas(tester, 'Es Teh Manis', 1);
      await tester.tap(find.text('Simpan Perubahan'));
      await tester.pumpAndSettle();
      expect(find.text('Rp 15.000 • Tercatat • diubah'), findsOneWidget);

      // Hapus lewat dialog konfirmasi
      await tester.tap(find.byKey(const Key('aksi-jual-1')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hapus').last);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Hapus'));
      await tester.pumpAndSettle();

      expect(find.text('Rp 15.000 • Tercatat • diubah'), findsNothing);
      expect(
        find.text('Belum ada penjualan\npada periode ini.'),
        findsOneWidget,
      );
      expect(layanan.semuaPenjualan, isEmpty);
    },
  );

  testWidgets(
    'Tahap A3 — panduan "cara bayar"; Es Teh Tarik berlabel Resep belum diisi dan tidak bisa ditambah',
    (tester) async {
      await buka(tester, ukuranPonsel);
      expect(find.text('Atur jumlah & cara bayar'), findsOneWidget);
      expect(find.text('Atur jumlah & gula'), findsNothing);
      // Halaman Menu
      expect(find.text('Resep belum diisi'), findsOneWidget);

      // Halaman Penjualan: label sama, tombol + mati
      await mulaiDariMenu(tester);
      final kartu = find.ancestor(
        of: find.text('Es Teh Tarik'),
        matching: find.byType(Card),
      );
      await tester.ensureVisible(kartu);
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: kartu, matching: find.text('Resep belum diisi')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: kartu, matching: find.text('Habis')),
        findsNothing,
      );
      final tambah = tester.widget<IconButton>(
        find.descendant(
          of: kartu,
          matching: find.widgetWithIcon(IconButton, Icons.add_circle_outline),
        ),
      );
      expect(tambah.onPressed, isNull);
    },
  );

  testWidgets(
    'Tahap A2 — pilih QRIS di Penjualan, Laporan memisah total Tunai & QRIS',
    (tester) async {
      await buka(tester, ukuranPonsel);
      // Transaksi 1: Tunai (bawaan)
      await mulaiDariMenu(tester);
      await tambahGelas(tester, 'Es Teh Manis', 1);
      await simpanPenjualan(tester);
      // Transaksi 2: QRIS (tutup SnackBar dulu agar tidak menutupi tombol navigasi)
      tester
          .state<ScaffoldMessengerState>(find.byType(ScaffoldMessenger).first)
          .removeCurrentSnackBar();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Penjualan').last);
      await tester.pumpAndSettle();
      await tambahGelas(tester, 'Es Teh Susu', 1);
      await tester.tap(find.text('QRIS'));
      await tester.pump();
      await simpanPenjualan(tester);

      expect(layanan.semuaPenjualan.map((p) => p.metodeBayar), [
        metodeTunai,
        metodeQris,
      ]);
      expect(find.text('Tunai Rp 5.000'), findsOneWidget);
      expect(find.text('QRIS Rp 7.000'), findsOneWidget);
      expect(find.text('Rp 12.000'), findsWidgets); // total keduanya
    },
  );

  testWidgets(
    'Tahap C — Catat Pembelian per kemasan: pratinjau rumus, stok & harga rata-rata terbarui',
    (tester) async {
      await buka(tester, ukuranPonsel);
      await tester.tap(find.text('Stok').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Catat Pembelian'));
      await tester.pumpAndSettle();

      // Pilih Gula (stok 110 g @ Rp 15/g), beli 1 kemasan = 1.000 g seharga Rp 14.000
      await tester.tap(find.byKey(const Key('pilih-bahan')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Gula').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('kemasan (1000 gram)'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('isi-jumlah')), '1');
      await tester.enterText(find.byKey(const Key('isi-harga')), '14.000');
      await tester.pump();

      // (110 × 15 + 14.000) ÷ (110 + 1.000) = 14,099...
      expect(find.text('Stok: 110 → 1110 gram'), findsOneWidget);
      expect(
        find.text('Harga rata-rata: Rp 15 → Rp 14,10/gram'),
        findsOneWidget,
      );

      await tester.ensureVisible(find.byKey(const Key('simpan-pembelian')));
      await tester.tap(find.byKey(const Key('simpan-pembelian')));
      await tester.pumpAndSettle();

      // Kembali ke halaman Stok dengan angka baru
      expect(find.text('Stok Bahan'), findsOneWidget);
      expect(find.text('Stok: 1110 gram • Min: 200 gram'), findsOneWidget);
      expect(find.text('Rp 14,10/gram'), findsOneWidget);
      expect(layanan.semuaPembelian.single.jumlah, 1000);
    },
  );

  testWidgets('Alur 5 — dua ukuran layar bergantian: data dan tab tetap sama', (
    tester,
  ) async {
    await buka(tester, ukuranWeb);
    await mulaiDariMenu(tester);
    await tambahGelas(tester, 'Es Teh Manis', 2);
    await simpanPenjualan(tester);

    // Buka Stok di layar lebar
    await tester.tap(find.text('Stok').last);
    await tester.pumpAndSettle();
    const stokGula = 'Stok: 80 gram • Min: 200 gram';
    expect(find.text(stokGula), findsOneWidget);

    // Kecilkan jendela menjadi ukuran ponsel
    tester.view.physicalSize = ukuranPonsel;
    await tester.pumpAndSettle();

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('Stok Bahan'), findsOneWidget); // tab aktif tetap Stok
    expect(find.text(stokGula), findsOneWidget); // angka sama, satu sumber data
  });
}
