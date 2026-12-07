import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:es_teh_app/data/data_simulasi.dart';
import 'package:es_teh_app/main.dart';
import 'package:es_teh_app/pages/halaman_utama.dart';
import 'package:es_teh_app/services/layanan_memori.dart';
import 'package:es_teh_app/utils/filter_bahan.dart';

/// Minggu 13 — pencarian, filter status stok, ringkasan, dan tata letak 1/2 kolom.
/// Data awal: Teh 110/100 (Aman), Gula 110/200 (Menipis),
/// Susu 500/100 (Aman), Gelas 200/50 (Aman).
void main() {
  // ===== Unit test fungsi penyaring (tanpa widget) =====
  group('saringBahan & hitungStatusStok', () {
    test('Cari nama tanpa beda huruf besar/kecil dan spasi berlebih', () {
      final hasil = saringBahan(bahanAwal, kataKunci: '  GuLa ');
      expect(hasil.map((b) => b.nama), ['Gula']);
    });

    test('Cari di field kedua: satuan', () {
      final hasil = saringBahan(bahanAwal, kataKunci: 'ml');
      expect(hasil.map((b) => b.nama), ['Susu']);
      expect(saringBahan(bahanAwal, kataKunci: 'pcs').map((b) => b.nama), [
        'Gelas',
      ]);
    });

    test('Filter status saja', () {
      expect(saringBahan(bahanAwal, status: 'Menipis').map((b) => b.nama), [
        'Gula',
      ]);
      expect(saringBahan(bahanAwal, status: 'Habis'), isEmpty);
      expect(saringBahan(bahanAwal).length, 4); // Semua
    });

    test('Gabungan kata kunci + status: harus cocok keduanya', () {
      // "gram" cocok Teh & Gula, tetapi status Aman hanya Teh
      expect(
        saringBahan(
          bahanAwal,
          kataKunci: 'gram',
          status: 'Aman',
        ).map((b) => b.nama),
        ['Teh'],
      );
      expect(
        saringBahan(bahanAwal, kataKunci: 'susu', status: 'Menipis'),
        isEmpty,
      );
    });

    test('Jumlah per status dari data lengkap', () {
      expect(hitungStatusStok(bahanAwal), {
        'Aman': 3,
        'Menipis': 1,
        'Habis': 0,
        'total': 4,
      });
      expect(hitungStatusStok(const []), {
        'Aman': 0,
        'Menipis': 0,
        'Habis': 0,
        'total': 0,
      });
    });

    test('filterAktif membedakan "belum ada" dan "tidak cocok"', () {
      expect(filterAktif(kataKunci: '', status: statusSemua), isFalse);
      expect(filterAktif(kataKunci: '  ', status: statusSemua), isFalse);
      expect(filterAktif(kataKunci: 'kopi', status: statusSemua), isTrue);
      expect(filterAktif(kataKunci: '', status: 'Habis'), isTrue);
    });
  });

  // ===== Widget test halaman Stok =====
  group('Halaman Stok Minggu 13', () {
    late LayananMemori layanan;
    setUp(() => layanan = LayananMemori());

    Future<void> bukaStok(WidgetTester tester, Size ukuran) async {
      tester.view.physicalSize = ukuran;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        EsTehApp(layanan: layanan, halamanAwal: const HalamanUtama()),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Stok').last);
      await tester.pumpAndSettle();
    }

    Finder kartu(String nama) =>
        find.ancestor(of: find.text(nama), matching: find.byType(Card));

    testWidgets('Ringkasan dan chip berjumlah; jumlah tetap saat mencari', (
      tester,
    ) async {
      await bukaStok(tester, const Size(420, 1400));
      expect(find.text('Semua (4)'), findsOneWidget);
      expect(find.text('Aman (3)'), findsOneWidget);
      expect(find.text('Menipis (1)'), findsOneWidget);
      expect(find.text('Habis (0)'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key('ringkasan-Total')),
          matching: find.text('4'),
        ),
        findsOneWidget,
      );

      await tester.enterText(find.byKey(const Key('cari-bahan')), 'GULA');
      await tester.pump();
      expect(kartu('Gula'), findsOneWidget);
      expect(kartu('Teh'), findsNothing);
      // Jumlah chip tidak ikut berubah
      expect(find.text('Aman (3)'), findsOneWidget);
    });

    testWidgets(
      'Chip Menipis + kata kunci; kata yang tidak ada → pesan "tidak cocok"',
      (tester) async {
        await bukaStok(tester, const Size(420, 1400));
        await tester.tap(find.byKey(const Key('chip-Menipis')));
        await tester.pump();
        expect(kartu('Gula'), findsOneWidget);
        expect(kartu('Susu'), findsNothing);

        await tester.enterText(find.byKey(const Key('cari-bahan')), 'kopi');
        await tester.pump();
        expect(
          find.text(
            'Tidak ada bahan yang cocok.\nUbah kata kunci atau filter.',
          ),
          findsOneWidget,
        );
        expect(
          find.text('Belum ada bahan.\nTambahkan bahan baku pertama.'),
          findsNothing,
        );

        // Reset mengembalikan semua bahan
        await tester.tap(find.text('Reset'));
        await tester.pump();
        expect(kartu('Teh'), findsOneWidget);
        expect(kartu('Gelas'), findsOneWidget);
      },
    );

    testWidgets('Tanpa data sama sekali → pesan "belum ada bahan"', (
      tester,
    ) async {
      layanan = LayananMemori(bahan: const []);
      await bukaStok(tester, const Size(420, 1400));
      expect(
        find.text('Belum ada bahan.\nTambahkan bahan baku pertama.'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('cari-bahan')), findsNothing);
    });

    testWidgets(
      'Lebar 1440 px → grid 2 kolom; 390 px → 1 kolom; tidak meluber',
      (tester) async {
        await bukaStok(tester, const Size(1440, 1000));
        expect(find.byKey(const Key('grid-bahan')), findsOneWidget);
        final teh = tester.getTopLeft(kartu('Teh'));
        final gula = tester.getTopLeft(kartu('Gula'));
        expect(teh.dy, gula.dy); // sebaris = dua kolom
        expect(tester.takeException(), isNull);

        tester.view.physicalSize = const Size(390, 1400);
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('list-bahan')), findsOneWidget);
        expect(find.byKey(const Key('grid-bahan')), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
