import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Widget keadaan kosong — dipakai ulang di beberapa halaman
/// Sesuai wireframe: ikon + pesan yang jelas
class KeadaanKosong extends StatelessWidget {
  final IconData ikon;
  final String pesan;

  /// Minggu 14: aksi pemulihan opsional, mis. "Coba Lagi" atau "Reset".
  final String? labelAksi;
  final VoidCallback? onAksi;

  const KeadaanKosong({
    super.key,
    required this.ikon,
    required this.pesan,
    this.labelAksi,
    this.onAksi,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(ikon, size: 64, color: AppColors.textSecondary),
            const SizedBox(height: 16),
            Text(
              pesan,
              style: const TextStyle(
                fontSize: 16,
                color: AppColors.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
            if (labelAksi != null && onAksi != null) ...[
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: onAksi,
                icon: const Icon(Icons.refresh),
                label: Text(labelAksi!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
