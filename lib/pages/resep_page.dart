import 'package:flutter/material.dart';

import '../data/data_simulasi.dart';
import '../services/layanan_es_teh.dart';
import '../theme/app_colors.dart';
import '../widgets/lebar_konten.dart';
import '../widgets/keadaan_kosong.dart';

/// Halaman turunan: Resep untuk satu menu
/// Dibuka dengan Navigator.push dari MenuResepPage
/// Kembali dengan Navigator.pop (tombol back AppBar)
///
/// Satuan takaran ("5 gram per gelas") dibaca dari stream bahan yang sama
/// dengan halaman Stok, jadi tetap satu sumber kebenaran.
class ResepPage extends StatefulWidget {
  final Menu menu;

  const ResepPage({super.key, required this.menu});

  @override
  State<ResepPage> createState() => _ResepPageState();
}

class _ResepPageState extends State<ResepPage> {
  Stream<List<Bahan>>? _streamBahan;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _streamBahan ??= LayananScope.of(context).streamBahan();
  }

  @override
  Widget build(BuildContext context) {
    final menu = widget.menu;
    // Resep tersimpan di dalam dokumen menu (denormalisasi)
    final resepMenu = menu.resep;

    return Scaffold(
      appBar: AppBar(title: Text('Resep ${menu.nama}')),
      body: LebarKonten(
        child: Column(
          children: [
            // Info menu di atas
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              color: AppColors.primary.withValues(alpha: 0.08),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    menu.nama,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${menu.kategori} • ${formatRupiah(menu.harga)}',
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            // Daftar bahan resep
            Expanded(
              child: resepMenu.isEmpty
                  ? const KeadaanKosong(
                      ikon: Icons.receipt_long_outlined,
                      pesan: 'Belum ada resep untuk menu ini.\nTambahkan bahan pertama.',
                    )
                  : StreamBuilder<List<Bahan>>(
                      stream: _streamBahan,
                      builder: (context, snapshot) {
                        // Selama data bahan belum tiba, takaran tampil tanpa satuan
                        final daftarBahan = snapshot.data ?? const <Bahan>[];
                        return ListView.builder(
                          padding: const EdgeInsets.all(16),
                          // Minggu 14 (BUG-03): beri tahu bila satuan gagal dimuat
                          itemCount:
                              resepMenu.length + (snapshot.hasError ? 1 : 0),
                          itemBuilder: (context, iTampil) {
                            if (snapshot.hasError && iTampil == 0) {
                              return const Padding(
                                key: Key('peringatan-satuan'),
                                padding: EdgeInsets.only(bottom: 8),
                                child: Text(
                                  'Satuan bahan gagal dimuat — periksa koneksi internet.',
                                  style: TextStyle(color: AppColors.error),
                                ),
                              );
                            }
                            final i = snapshot.hasError ? iTampil - 1 : iTampil;
                            final resep = resepMenu[i];
                            return Card(
                              child: ListTile(
                                leading: const Icon(Icons.science_outlined),
                                title: Text(
                                  resep.namaBahan,
                                  style: const TextStyle(fontSize: 16),
                                ),
                                subtitle: Text(
                                  teksTakaranResep(resep, daftarBahan),
                                  style: const TextStyle(fontSize: 14),
                                ),
                                trailing: const Icon(Icons.chevron_right),
                              ),
                            );
                          },
                        );
                      },
                    ),
            ),
            // Tombol kembali
            Padding(
              padding: const EdgeInsets.all(16),
              child: OutlinedButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Kembali'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
