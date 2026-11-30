import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Panduan alur bisnis inti di halaman Menu (Minggu 12).
/// Pengguna langsung tahu urutan langkah dan bisa memulai dari sini.
class PanduanAlur extends StatelessWidget {
  const PanduanAlur({super.key, this.onMulai});

  /// Dipanggil saat tombol "Mulai Catat Penjualan" ditekan.
  /// Perpindahan tab dilakukan oleh HalamanUtama, bukan oleh halaman ini.
  final VoidCallback? onMulai;

  static const List<String> langkah = [
    'Pilih menu',
    'Atur jumlah & cara bayar',
    'Simpan penjualan',
    'Lihat di Laporan',
    'Ubah / hapus bila perlu',
  ];

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Alur pencatatan penjualan',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                for (var i = 0; i < langkah.length; i++) ...[
                  Chip(
                    visualDensity: VisualDensity.compact,
                    avatar: CircleAvatar(
                      backgroundColor: AppColors.primary,
                      child: Text(
                        '${i + 1}',
                        style: const TextStyle(
                          fontSize: 11,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    label: Text(
                      langkah[i],
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                  if (i < langkah.length - 1)
                    const Icon(
                      Icons.arrow_forward,
                      size: 16,
                      color: AppColors.textSecondary,
                    ),
                ],
              ],
            ),
            if (onMulai != null) ...[
              const SizedBox(height: 12),
              FilledButton.icon(
                key: const Key('tombol-mulai-jual'),
                onPressed: onMulai,
                icon: const Icon(Icons.point_of_sale),
                label: const Text('Mulai Catat Penjualan'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
