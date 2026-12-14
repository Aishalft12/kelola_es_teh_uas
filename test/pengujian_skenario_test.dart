import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:es_teh_app/data/data_simulasi.dart';
import 'package:es_teh_app/main.dart';
import 'package:es_teh_app/pages/halaman_utama.dart';
import 'package:es_teh_app/pages/resep_page.dart';
import 'package:es_teh_app/services/layanan_es_teh.dart';
import 'package:es_teh_app/services/layanan_memori.dart';

/// Minggu 14 — pengujian empat kondisi: input benar, input salah,
/// data kosong, dan koneksi gagal (disimulasikan lewat LayananMemori
/// gagalMuat / gagalTulis, jadi hasilnya pasti dan bisa diulang).
void main() {
  late LayananMemori layanan;
  setUp(() => layanan = LayananMemori());

  const ukuranPonsel = Size(420, 1400);

  Future<void> buka(WidgetTester tester) async {
    tester.view.physicalSize = ukuranPonsel;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      EsTehApp(layanan: layanan, halamanAwal: const HalamanUtama()),
    );
    await tester.pumpAndSettle();
  }

  Future<void> keTab(WidgetTester tester, String tab) async {
    await tester.tap(find.text(tab).last);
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
    final tombol = find.descendant(
      of: kartu,
      matching: find.byIcon(Icons.add_circle_outline),
    );
    for (var i = 0; i < kali; i++) {
      await tester.tap(tombol);
      await tester.pump();
    }
  }

  void tutupSnackBar(WidgetTester tester) => tester
      .state<ScaffoldMessengerState>(find.byType(ScaffoldMessenger).first)
      .removeCurrentSnackBar();

  // ===== Input benar =====
  testWidgets(
    'TC-01 Input benar: jual 1 Es Teh Manis → tersimpan, stok berkurang sesuai resep',
    (tester) async {
      await buka(tester);
      await keTab(tester, 'Penjualan');
      await tambahGelas(tester, 'Es Teh Manis', 1);
      await tester.tap(find.text('Simpan Penjualan'));
      await tester.pumpAndSettle();

      expect(find.text('Penjualan tersimpan — Total Rp 5.000'), findsOneWidget);
      expect(layanan.semuaPenjualan.single.total, 5000);
      // Teh 110 − 5, Gula 110 − 15, Gelas 200 − 1
      expect(layanan.bahanSaatIni.map((b) => b.stok).toList(), [
        105,
        95,
        500,
        199,
      ]);
    },
  );

  // ===== Input salah =====
  testWidgets(
    'TC-02 Input salah: Simpan tanpa memilih menu → ditolak, tetap di Penjualan',
    (tester) async {
      await buka(tester);
      await keTab(tester, 'Penjualan');
      await tester.tap(find.text('Simpan Penjualan'));
      await tester.pumpAndSettle();

      expect(find.text('Lengkapi data — pilih minimal 1 menu'), findsOneWidget);
      expect(find.text('Simpan Penjualan'), findsOneWidget);
      expect(layanan.semuaPenjualan, isEmpty);
    },
  );

  testWidgets(
    'TC-03 Input salah: Catat Pembelian jumlah & harga kosong → pesan merah, stok tetap',
    (tester) async {
      await buka(tester);
      await keTab(tester, 'Stok');
      await tester.tap(find.text('Catat Pembelian'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('pilih-bahan')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Gula').last);
      await tester.pumpAndSettle();

      await tester.enterText(find.byKey(const Key('isi-jumlah')), '0');
      await tester.ensureVisible(find.byKey(const Key('simpan-pembelian')));
      await tester.tap(find.byKey(const Key('simpan-pembelian')));
      await tester.pumpAndSettle();

      expect(find.text('Jumlah beli harus lebih dari 0'), findsOneWidget);
      expect(find.text('Harga total harus lebih dari 0'), findsOneWidget);
      expect(
        find.byKey(const Key('simpan-pembelian')),
        findsOneWidget,
      ); // masih di form
      expect(layanan.semuaPembelian, isEmpty);
    },
  );

  // ===== Data kosong =====
  testWidgets(
    'TC-04 Data kosong: akun tanpa penjualan → Laporan "Belum ada penjualan"',
    (tester) async {
      await buka(tester);
      await keTab(tester, 'Laporan');
      expect(
        find.text('Belum ada penjualan\npada periode ini.'),
        findsOneWidget,
      );
    },
  );

  // ===== Koneksi gagal: memuat =====
  testWidgets(
    'TC-05 Koneksi gagal (muat): Stok tampil galat + Coba Lagi memulihkan',
    (tester) async {
      layanan = LayananMemori(gagalMuat: true);
      await buka(tester);
      await keTab(tester, 'Stok');
      expect(
        find.text(
          'Data gagal dimuat.\nPeriksa koneksi internet lalu coba lagi.',
        ),
        findsOneWidget,
      );
      expect(find.text('Coba Lagi'), findsOneWidget);

      // Koneksi pulih → Coba Lagi
      layanan.aturSimulasiGagal(gagalMuat: false);
      await tester.tap(find.text('Coba Lagi'));
      await tester.pumpAndSettle();
      expect(find.text('Coba Lagi'), findsNothing);
      expect(find.text('Teh'), findsOneWidget);
    },
  );

  testWidgets(
    'TC-06 Koneksi gagal (muat): Menu, Penjualan, Laporan punya Coba Lagi',
    (tester) async {
      layanan = LayananMemori(gagalMuat: true);
      await buka(tester);
      // Menu (beranda)
      expect(find.text('Coba Lagi'), findsOneWidget);
      for (final tab in ['Penjualan', 'Laporan']) {
        await keTab(tester, tab);
        expect(find.text('Coba Lagi'), findsOneWidget, reason: tab);
      }

      layanan.aturSimulasiGagal(gagalMuat: false);
      await tester.tap(find.text('Coba Lagi'));
      await tester.pumpAndSettle();
      expect(
        find.text('Belum ada penjualan\npada periode ini.'),
        findsOneWidget,
      );
    },
  );

  // ===== Koneksi gagal: menulis =====
  testWidgets(
    'TC-07 Koneksi gagal (tulis): Simpan Penjualan → pesan galat, keranjang & tombol tetap, tidak pindah tab',
    (tester) async {
      await buka(tester);
      await keTab(tester, 'Penjualan');
      await tambahGelas(tester, 'Es Teh Manis', 2);

      layanan.aturSimulasiGagal(gagalTulis: true);
      await tester.tap(find.text('Simpan Penjualan'));
      await tester.pumpAndSettle();

      expect(find.text(pesanTidakTerhubung), findsOneWidget);
      expect(
        find.text('Simpan Penjualan'),
        findsOneWidget,
      ); // tetap di Penjualan
      expect(find.text('2'), findsOneWidget); // keranjang tidak dikosongkan
      final tombol = tester.widget<ButtonStyleButton>(
        find.ancestor(
          of: find.text('Simpan Penjualan'),
          matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
        ),
      );
      expect(tombol.enabled, isTrue); // loading berhenti, tombol aktif lagi
      expect(layanan.semuaPenjualan, isEmpty);

      // Koneksi pulih → simpan ulang berhasil tanpa mengisi ulang
      tutupSnackBar(tester);
      await tester.pumpAndSettle(); // SnackBar benar-benar hilang sebelum tap
      layanan.aturSimulasiGagal(gagalTulis: false);
      await tester.tap(find.text('Simpan Penjualan'));
      await tester.pumpAndSettle();
      expect(layanan.semuaPenjualan.single.total, 10000);
    },
  );

  testWidgets(
    'TC-10 Koneksi putus setelah data terkirim: Simpan diulang tidak menggandakan penjualan & stok (BUG-07)',
    (tester) async {
      await buka(tester);
      await keTab(tester, 'Penjualan');
      await tambahGelas(tester, 'Es Teh Manis', 1);

      // Data sampai di server, tetapi balasan hilang → pengguna melihat pesan batas waktu
      layanan.aturSimulasiGagal(balasanHilang: true);
      await tester.tap(find.text('Simpan Penjualan'));
      await tester.pumpAndSettle();
      expect(find.text(pesanBatasWaktu), findsOneWidget);
      expect(layanan.semuaPenjualan.length, 1);

      // Koneksi pulih → pengguna menekan Simpan lagi tanpa mengubah keranjang
      tutupSnackBar(tester);
      await tester.pumpAndSettle();
      layanan.aturSimulasiGagal(balasanHilang: false);
      await tester.tap(find.text('Simpan Penjualan'));
      await tester.pumpAndSettle();

      expect(
        find.text('Penjualan sudah tersimpan sebelumnya.'),
        findsOneWidget,
      );
      expect(layanan.semuaPenjualan.length, 1); // tidak dobel
      expect(
        layanan.bahanSaatIni.firstWhere((b) => b.id == 'bahan2').stok,
        95,
      ); // gula −15 sekali saja
    },
  );

  testWidgets(
    'TC-08 Koneksi gagal (tulis): Catat Pembelian → pesan galat, tetap di form, stok tidak berubah',
    (tester) async {
      await buka(tester);
      await keTab(tester, 'Stok');
      await tester.tap(find.text('Catat Pembelian'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('pilih-bahan')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Gula').last);
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('isi-jumlah')), '1000');
      await tester.enterText(find.byKey(const Key('isi-harga')), '14000');

      layanan.aturSimulasiGagal(gagalTulis: true);
      await tester.ensureVisible(find.byKey(const Key('simpan-pembelian')));
      await tester.tap(find.byKey(const Key('simpan-pembelian')));
      await tester.pumpAndSettle();

      expect(find.text(pesanTidakTerhubung), findsOneWidget);
      expect(
        find.byKey(const Key('simpan-pembelian')),
        findsOneWidget,
      ); // masih di form
      expect(
        layanan.bahanSaatIni.firstWhere((b) => b.id == 'bahan2').stok,
        110,
      );
      expect(layanan.semuaPembelian, isEmpty);
    },
  );

  testWidgets(
    'TC-09 Koneksi gagal (muat): Resep memberi tahu satuan gagal dimuat',
    (tester) async {
      layanan = LayananMemori(gagalMuat: true);
      tester.view.physicalSize = ukuranPonsel;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        LayananScope(
          layanan: layanan,
          child: MaterialApp(home: ResepPage(menu: menuAwal.first)),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('peringatan-satuan')), findsOneWidget);
      expect(find.text('5 per gelas'), findsOneWidget); // takaran tetap tampil
    },
  );
}
