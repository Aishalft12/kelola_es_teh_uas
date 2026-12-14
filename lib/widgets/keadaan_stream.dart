import 'package:flutter/material.dart';

import 'keadaan_kosong.dart';

/// Tampilan untuk keadaan "waiting" StreamBuilder (data pertama belum datang).
class MemuatData extends StatelessWidget {
  const MemuatData({super.key});

  @override
  Widget build(BuildContext context) =>
      const Center(child: CircularProgressIndicator());
}

/// Tampilan untuk keadaan "error" StreamBuilder (koneksi / Security Rules).
/// Minggu 14 (BUG-01): sediakan tombol "Coba Lagi" supaya pengguna bisa
/// memulihkan layar tanpa memuat ulang browser.
class GagalMemuat extends StatelessWidget {
  const GagalMemuat({super.key, this.onCobaLagi});

  /// Membuka langganan stream baru. null = tanpa tombol.
  final VoidCallback? onCobaLagi;

  @override
  Widget build(BuildContext context) => KeadaanKosong(
    ikon: Icons.cloud_off,
    pesan: 'Data gagal dimuat.\nPeriksa koneksi internet lalu coba lagi.',
    labelAksi: 'Coba Lagi',
    onAksi: onCobaLagi,
  );
}
