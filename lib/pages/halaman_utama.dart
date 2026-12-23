import 'package:flutter/material.dart';

import '../data/data_simulasi.dart';
import '../services/layanan_es_teh.dart';
import '../widgets/lebar_konten.dart';
import 'dashboard_page.dart';
import 'laporan_page.dart';
import 'menu_resep_page.dart';
import 'penjualan_page.dart';
import 'permintaan_page.dart';
import 'stok_bahan_page.dart';

/// Halaman utama — shell dengan NavigationBar (mobile) atau NavigationRail (web).
///
/// Minggu 12: HalamanUtama satu-satunya pemilik keadaan tab. Halaman anak
/// melapor lewat callback (onMulaiPenjualan, onPenjualanTersimpan), lalu
/// HalamanUtama yang memindahkan tab.
///
/// Minggu 15 (multi-role, lapis 1 dari 3): tab ditentukan oleh field `peran`
/// di users/{uid}.
///   Pemilik  : Menu, Penjualan, Stok, Laporan, Bisnis (dashboard & persetujuan)
///   Karyawan : Penjualan, Stok, Permintaan
/// Lapis 2 = layanan menolak aksi yang bukan haknya, lapis 3 = Firestore Rules.
class HalamanUtama extends StatefulWidget {
  const HalamanUtama({super.key});

  @override
  State<HalamanUtama> createState() => _HalamanUtamaState();
}

class _Tab {
  const _Tab(this.label, this.ikon, this.bangun);
  final String label;
  final IconData ikon;
  final Widget Function() bangun;
}

class _HalamanUtamaState extends State<HalamanUtama> {
  int _indeks = 0; // tab pertama sesuai peran
  bool _sesiDisiapkan = false;
  Stream<Pengguna?>? _streamPengguna;

  /// Hanya di sini tab boleh berubah.
  void _pindahKe(int tab) => setState(() => _indeks = tab);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final layanan = LayananScope.of(context);
    _streamPengguna ??= layanan.streamPenggunaSaya();
    if (_sesiDisiapkan) return;
    _sesiDisiapkan = true;
    // Pastikan profil users/{uid} ada dan data awal menu & bahan terisi.
    layanan.siapkanSesi().catchError((Object e) {
      debugPrint('Gagal menyiapkan sesi: $e');
    });
  }

  /// Semua halaman membaca stream dari layanan yang sama (satu sumber
  /// kebenaran), jadi angka stok dan laporan selalu sama di setiap layar.
  List<_Tab> _tabUntuk(Pengguna? pengguna) {
    if (pengguna?.isPemilik ?? false) {
      late final List<_Tab> tab;
      int posisi(String label) => tab.indexWhere((t) => t.label == label);
      tab = [
        _Tab(
          'Menu',
          Icons.menu_book,
          () => MenuResepPage(
            onMulaiPenjualan: () => _pindahKe(posisi('Penjualan')),
          ),
        ),
        _Tab(
          'Penjualan',
          Icons.point_of_sale,
          () => PenjualanPage(
            onPenjualanTersimpan: () => _pindahKe(posisi('Laporan')),
          ),
        ),
        _Tab(
          'Stok',
          Icons.inventory_2,
          () => const StokBahanPage(pemilik: true),
        ),
        _Tab(
          'Laporan',
          Icons.bar_chart,
          () => const LaporanPage(semuaKasir: true),
        ),
        _Tab('Bisnis', Icons.dashboard, () => const DashboardPage()),
      ];
      return tab;
    }
    // Karyawan (dan peran kosong/tidak dikenal): hak paling kecil.
    return [
      _Tab('Penjualan', Icons.point_of_sale, () => const PenjualanPage()),
      _Tab(
        'Stok',
        Icons.inventory_2,
        () => const StokBahanPage(pemilik: false),
      ),
      _Tab('Permintaan', Icons.assignment, () => const PermintaanPage()),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Pengguna?>(
      stream: _streamPengguna,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        final daftarTab = _tabUntuk(snapshot.data);
        final indeks = _indeks.clamp(0, daftarTab.length - 1);
        final halaman = daftarTab[indeks].bangun();
        final bool layarLebar = MediaQuery.sizeOf(context).width >= 600;

        if (layarLebar) {
          // Layout web: NavigationRail di kiri + konten
          return Scaffold(
            body: Row(
              children: [
                NavigationRail(
                  selectedIndex: indeks,
                  onDestinationSelected: _pindahKe,
                  extended: MediaQuery.sizeOf(context).width >= 900,
                  destinations: [
                    for (final t in daftarTab)
                      NavigationRailDestination(
                        icon: Icon(t.ikon),
                        label: Text(t.label),
                      ),
                  ],
                ),
                const VerticalDivider(width: 1),
                // Batasi lebar konten agar tidak terlalu lebar (maks. 900 px)
                Expanded(child: LebarKonten(child: halaman)),
              ],
            ),
          );
        }

        // Layout mobile: NavigationBar di bawah
        return Scaffold(
          body: halaman,
          bottomNavigationBar: NavigationBar(
            selectedIndex: indeks,
            onDestinationSelected: _pindahKe,
            destinations: [
              for (final t in daftarTab)
                NavigationDestination(icon: Icon(t.ikon), label: t.label),
            ],
          ),
        );
      },
    );
  }
}
