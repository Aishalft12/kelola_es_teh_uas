import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:es_teh_app/data/data_simulasi.dart';
import 'package:es_teh_app/main.dart';
import 'package:es_teh_app/pages/halaman_utama.dart';
import 'package:es_teh_app/services/layanan_memori.dart';

/// Minggu 15 — multi-role (Pemilik & Karyawan), alur permintaan bahan
/// dua aktor, dan Dashboard Bisnis.
void main() {
  // ===== Unit: fungsi murni =====
  group('Metrik bisnis & validasi', () {
    final kini = DateTime(2026, 12, 23, 10);
    Penjualan jual(
      int total,
      int biaya,
      DateTime t,
      String kasir,
      String menu,
      int gelas,
    ) => Penjualan(
      idPengguna: kasir,
      tanggal: t,
      total: total,
      items: [
        PenjualanItem(
          menuId: menu,
          namaMenu: menu,
          jumlah: gelas,
          tingkatGula: 'Normal',
          subtotal: total,
          biayaBahan: biaya,
        ),
      ],
    );
    Permintaan minta(String status) => Permintaan(
      idPengguna: 'k1',
      namaPengaju: 'Sari',
      idBahan: 'bahan2',
      namaBahan: 'Gula',
      satuan: 'gram',
      jumlah: 1000,
      status: status,
      dibuatPada: kini,
    );

    test('KPI hari ini, bahan perlu dibeli, permintaan, tingkat persetujuan, peringkat', () {
      final m = hitungMetrikBisnis(
        penjualan: [
          jual(10000, 1550, kini, 'p1', 'Es Teh Manis', 2),
          jual(
            7000,
            1090,
            kini.subtract(const Duration(hours: 2)),
            'k1',
            'Es Teh Susu',
            1,
          ),
          jual(
            5000,
            775,
            kini.subtract(const Duration(days: 1)),
            'k1',
            'Es Teh Manis',
            1,
          ),
          jual(
            99000,
            0,
            kini.subtract(const Duration(days: 10)),
            'k1',
            'Lama',
            99,
          ), // di luar 7 hari
        ],
        bahan: bahanAwal, // Gula 110/200 = Menipis
        permintaan: [
          minta(statusMenunggu),
          minta(statusDisetujui),
          minta(statusDisetujui),
          minta(statusDitolak),
        ],
        namaPengguna: {'p1': 'Bu Rina', 'k1': 'Sari'},
        sekarang: kini,
      );
      expect(m.penjualanHariIni, 17000);
      expect(m.labaKotorHariIni, 17000 - 1550 - 1090);
      expect(m.transaksiHariIni, 2);
      expect(m.gelasHariIni, 3);
      expect(m.bahanPerluBelanja, 1);
      expect(m.permintaanMenunggu, 1);
      expect(m.tingkatPersetujuan, closeTo(66.67, 0.01)); // 2 ÷ (2 + 1)
      expect(m.menuTerlaris.first, isA<MapEntry<String, int>>());
      expect(m.menuTerlaris.map((e) => '${e.key}:${e.value}'), [
        'Es Teh Manis:3',
        'Es Teh Susu:1',
      ]);
      expect(m.penjualanPerKasir.map((e) => '${e.key}:${e.value}'), [
        'Sari:12000',
        'Bu Rina:10000',
      ]);
    });

    test('Tanpa keputusan → tingkat persetujuan kosong', () {
      final m = hitungMetrikBisnis(
        penjualan: const [],
        bahan: const [],
        permintaan: [minta(statusMenunggu)],
      );
      expect(m.tingkatPersetujuan, isNull);
      expect(m.penjualanHariIni, 0);
    });

    test('Validasi permintaan & alasan tolak', () {
      expect(validasiPermintaan(idBahan: null, jumlah: 5), 'Pilih bahan dulu');
      expect(
        validasiPermintaan(idBahan: 'bahan2', jumlah: 0),
        'Jumlah harus lebih dari 0',
      );
      expect(validasiPermintaan(idBahan: 'bahan2', jumlah: 500), isNull);
      expect(
        validasiAlasanTolak('  ok '),
        'Alasan penolakan minimal 5 karakter',
      );
      expect(validasiAlasanTolak('stok masih cukup'), isNull);
    });
  });

  // ===== Layanan: RBAC lapis 2 =====
  group('Layanan permintaan', () {
    test('Karyawan tidak bisa memutuskan; pemilik wajib beralasan saat menolak; keputusan hanya sekali', () async {
      final l = LayananMemori(
        uidAktif: 'k1',
        peran: peranKaryawan,
        nama: 'Sari',
      );
      l.tambahPengguna('p1', nama: 'Bu Rina', peran: peranPemilik);

      expect(
        (await l.ajukanPermintaan(idBahan: 'bahan2', jumlah: 1000)).berhasil,
        isTrue,
      );
      final id = l.semuaPermintaanSaatIni.single.id;
      expect(l.semuaPermintaanSaatIni.single.namaPengaju, 'Sari');

      final olehKaryawan = await l.putuskanPermintaan(
        idPermintaan: id,
        setuju: true,
      );
      expect(olehKaryawan.berhasil, isFalse);
      expect(l.semuaPermintaanSaatIni.single.status, statusMenunggu);

      l.masukSebagai('p1');
      final tanpaAlasan = await l.putuskanPermintaan(
        idPermintaan: id,
        setuju: false,
        alasan: 'no',
      );
      expect(tanpaAlasan.pesan, 'Alasan penolakan minimal 5 karakter');

      expect(
        (await l.putuskanPermintaan(idPermintaan: id, setuju: true)).berhasil,
        isTrue,
      );
      final ulang = await l.putuskanPermintaan(
        idPermintaan: id,
        setuju: false,
        alasan: 'berubah pikiran',
      );
      expect(ulang.pesan, 'Permintaan ini sudah diputuskan.');
      expect(l.semuaPermintaanSaatIni.single.status, statusDisetujui);
    });
  });

  // ===== Widget: RBAC lapis 1 + alur dua aktor =====
  group('Tampilan per peran', () {
    const ukuran = Size(420, 1400);

    Future<void> buka(WidgetTester tester, LayananMemori l) async {
      tester.view.physicalSize = ukuran;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        EsTehApp(layanan: l, halamanAwal: const HalamanUtama()),
      );
      await tester.pumpAndSettle();
    }

    Future<void> keTab(WidgetTester tester, String tab) async {
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text(tab),
        ),
      );
      await tester.pumpAndSettle();
    }

    Finder tab(String label) => find.descendant(
      of: find.byType(NavigationBar),
      matching: find.text(label),
    );

    testWidgets(
      'Karyawan hanya melihat Penjualan, Stok, Permintaan; tanpa Catat Pembelian',
      (tester) async {
        await buka(tester, LayananMemori(peran: peranKaryawan, nama: 'Sari'));
        expect(tab('Penjualan'), findsOneWidget);
        expect(tab('Stok'), findsOneWidget);
        expect(tab('Permintaan'), findsOneWidget);
        for (final t in ['Menu', 'Laporan', 'Bisnis']) {
          expect(tab(t), findsNothing, reason: t);
        }
        await keTab(tester, 'Stok');
        expect(find.text('Catat Pembelian'), findsNothing);
        expect(find.text('Ajukan Permintaan Bahan'), findsOneWidget);
      },
    );

    testWidgets('Pemilik melihat 5 tab termasuk Bisnis', (tester) async {
      await buka(tester, LayananMemori());
      for (final t in ['Menu', 'Penjualan', 'Stok', 'Laporan', 'Bisnis']) {
        expect(tab(t), findsOneWidget, reason: t);
      }
      await keTab(tester, 'Bisnis');
      expect(find.text('Dashboard Bisnis'), findsOneWidget);
      expect(find.text('Perlu Keputusan (0)'), findsOneWidget);
    });

    testWidgets(
      'Alur Karyawan → Pemilik → Karyawan: ajukan, tolak dengan alasan, karyawan melihat alasan',
      (tester) async {
        final l = LayananMemori(
          uidAktif: 'k1',
          peran: peranKaryawan,
          nama: 'Sari',
        );
        l.tambahPengguna('p1', nama: 'Bu Rina', peran: peranPemilik);
        await buka(tester, l);

        // 1. Karyawan mengajukan 1.000 gram gula
        await keTab(tester, 'Permintaan');
        expect(
          find.text('Belum ada permintaan.\nAjukan bahan yang perlu dibeli.'),
          findsOneWidget,
        );
        await tester.tap(find.byKey(const Key('tombol-ajukan')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('minta-bahan')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Gula (Menipis)').last);
        await tester.pumpAndSettle();
        await tester.enterText(find.byKey(const Key('minta-jumlah')), '1000');
        await tester.tap(find.byKey(const Key('kirim-permintaan')));
        await tester.pumpAndSettle();
        expect(find.text('Gula • 1000 gram'), findsOneWidget);
        expect(find.text(statusMenunggu), findsOneWidget);

        // 2. Pemilik masuk → Bisnis → Perlu Keputusan (1)
        l.masukSebagai('p1');
        await tester.pumpAndSettle();
        await keTab(tester, 'Bisnis');
        expect(find.text('Perlu Keputusan (1)'), findsOneWidget);
        await tester.tap(find.byKey(const Key('buka-persetujuan')));
        await tester.pumpAndSettle();
        expect(find.text('Diajukan oleh Sari'), findsOneWidget);

        // Tolak tanpa alasan cukup → ditahan dialog
        final idMinta = l.semuaPermintaanSaatIni.single.id;
        await tester.tap(find.byKey(Key('tolak-$idMinta')));
        await tester.pumpAndSettle();
        await tester.enterText(find.byKey(const Key('isi-alasan')), 'no');
        await tester.tap(find.byKey(const Key('konfirmasi-tolak')));
        await tester.pumpAndSettle();
        expect(
          find.text('Alasan penolakan minimal 5 karakter'),
          findsOneWidget,
        );
        expect(l.semuaPermintaanSaatIni.single.status, statusMenunggu);

        await tester.enterText(
          find.byKey(const Key('isi-alasan')),
          'Stok gudang masih cukup',
        );
        await tester.tap(find.byKey(const Key('konfirmasi-tolak')));
        await tester.pumpAndSettle();
        expect(l.semuaPermintaanSaatIni.single.status, statusDitolak);
        expect(find.text(statusDitolak), findsOneWidget);

        // 3. Karyawan masuk lagi → melihat status & alasan
        await tester.pageBack();
        await tester.pumpAndSettle();
        l.masukSebagai('k1');
        await tester.pumpAndSettle();
        await keTab(tester, 'Permintaan');
        expect(find.text(statusDitolak), findsOneWidget);
        expect(
          find.text('Alasan ditolak: Stok gudang masih cukup'),
          findsOneWidget,
        );
      },
    );
  });
}
