import 'package:flutter/material.dart';

import '../services/layanan_es_teh.dart';
import '../widgets/lebar_konten.dart';
import 'laporan_page.dart';
import 'menu_resep_page.dart';
import 'penjualan_page.dart';
import 'stok_bahan_page.dart';

/// Halaman utama — shell dengan NavigationBar (mobile) atau NavigationRail (web)
/// Mengelola indeks halaman aktif dengan setState.
///
/// Minggu 12: HalamanUtama satu-satunya pemilik keadaan tab. Halaman anak
/// tidak berpindah tab sendiri; mereka melapor lewat callback
/// (onMulaiPenjualan, onPenjualanTersimpan), lalu HalamanUtama yang
/// memindahkan tab. Alur: Menu → Penjualan → Simpan → Laporan → Ubah/Hapus.
class HalamanUtama extends StatefulWidget {
  const HalamanUtama({super.key});

  @override
  State<HalamanUtama> createState() => _HalamanUtamaState();
}

class _HalamanUtamaState extends State<HalamanUtama> {
  int _indeks = tabMenu; // awal: beranda (Menu)
  bool _sesiDisiapkan = false;

  static const int tabMenu = 0;
  static const int tabPenjualan = 1;
  static const int tabStok = 2;
  static const int tabLaporan = 3;

  /// Hanya di sini tab boleh berubah.
  void _pindahKe(int tab) => setState(() => _indeks = tab);

  /// Semua halaman membaca stream dari layanan yang sama (satu sumber
  /// kebenaran), jadi angka stok dan laporan selalu sama di setiap layar.
  Widget _halaman(int i) => switch (i) {
        tabPenjualan => PenjualanPage(onPenjualanTersimpan: () => _pindahKe(tabLaporan)),
        tabStok => const StokBahanPage(),
        tabLaporan => const LaporanPage(),
        _ => MenuResepPage(onMulaiPenjualan: () => _pindahKe(tabPenjualan)),
      };

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_sesiDisiapkan) return;
    _sesiDisiapkan = true;
    // Pastikan profil users/{uid} ada dan data awal menu & bahan terisi.
    LayananScope.of(context).siapkanSesi().catchError((Object e) {
      debugPrint('Gagal menyiapkan sesi: $e');
    });
  }

  static const List<NavigationDestination> _tujuan = [
    NavigationDestination(
      icon: Icon(Icons.menu_book),
      selectedIcon: Icon(Icons.menu_book),
      label: 'Menu',
    ),
    NavigationDestination(
      icon: Icon(Icons.point_of_sale),
      selectedIcon: Icon(Icons.point_of_sale),
      label: 'Penjualan',
    ),
    NavigationDestination(
      icon: Icon(Icons.inventory_2),
      selectedIcon: Icon(Icons.inventory_2),
      label: 'Stok',
    ),
    NavigationDestination(
      icon: Icon(Icons.bar_chart),
      selectedIcon: Icon(Icons.bar_chart),
      label: 'Laporan',
    ),
  ];

  static const List<NavigationRailDestination> _tujuanRail = [
    NavigationRailDestination(
      icon: Icon(Icons.menu_book),
      selectedIcon: Icon(Icons.menu_book),
      label: Text('Menu'),
    ),
    NavigationRailDestination(
      icon: Icon(Icons.point_of_sale),
      selectedIcon: Icon(Icons.point_of_sale),
      label: Text('Penjualan'),
    ),
    NavigationRailDestination(
      icon: Icon(Icons.inventory_2),
      selectedIcon: Icon(Icons.inventory_2),
      label: Text('Stok'),
    ),
    NavigationRailDestination(
      icon: Icon(Icons.bar_chart),
      selectedIcon: Icon(Icons.bar_chart),
      label: Text('Laporan'),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final bool layarLebar = MediaQuery.sizeOf(context).width >= 600;

    final halaman = _halaman(_indeks);

    if (layarLebar) {
      // Layout web: NavigationRail di kiri + konten
      return Scaffold(
        body: Row(
          children: [
            NavigationRail(
              selectedIndex: _indeks,
              onDestinationSelected: (i) => setState(() => _indeks = i),
              destinations: _tujuanRail,
              extended: MediaQuery.sizeOf(context).width >= 900,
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
        selectedIndex: _indeks,
        onDestinationSelected: (i) => setState(() => _indeks = i),
        destinations: _tujuan,
      ),
    );
  }
}
