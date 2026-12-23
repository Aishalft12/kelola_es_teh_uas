import 'package:flutter/material.dart';

import '../data/data_simulasi.dart';
import '../services/layanan_es_teh.dart';
import '../theme/app_colors.dart';
import '../widgets/keadaan_kosong.dart';
import '../widgets/keadaan_stream.dart';
import '../widgets/tombol_keluar.dart';
import 'ajukan_permintaan_page.dart';

/// Minggu 15 — halaman Karyawan: riwayat permintaan bahan miliknya beserta
/// keputusan pemilik (Menunggu / Disetujui / Ditolak + alasan).
class PermintaanPage extends StatefulWidget {
  const PermintaanPage({super.key});

  @override
  State<PermintaanPage> createState() => _PermintaanPageState();
}

class _PermintaanPageState extends State<PermintaanPage> {
  Stream<List<Permintaan>>? _stream;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _stream ??= LayananScope.of(context).streamPermintaanSaya();
  }

  void _cobaLagi() =>
      setState(() => _stream = LayananScope.of(context).streamPermintaanSaya());

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Permintaan Bahan'),
        actions: const [TombolKeluar()],
      ),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<List<Permintaan>>(
              stream: _stream,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return GagalMemuat(onCobaLagi: _cobaLagi);
                }
                if (!snapshot.hasData) return const MemuatData();
                final daftar = snapshot.data!;
                if (daftar.isEmpty) {
                  return const KeadaanKosong(
                    ikon: Icons.assignment_outlined,
                    pesan: 'Belum ada permintaan.\nAjukan bahan yang perlu dibeli.',
                  );
                }
                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: daftar.length,
                  itemBuilder: (context, i) =>
                      KartuPermintaan(permintaan: daftar[i]),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: FilledButton.icon(
              key: const Key('tombol-ajukan'),
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AjukanPermintaanPage()),
              ),
              icon: const Icon(Icons.add),
              label: const Text('Ajukan Permintaan'),
            ),
          ),
        ],
      ),
    );
  }
}

/// Warna label status permintaan.
Color warnaStatusPermintaan(String status) => switch (status) {
  statusDisetujui => AppColors.success,
  statusDitolak => AppColors.error,
  _ => AppColors.warning,
};

/// Kartu satu permintaan — dipakai karyawan dan pemilik.
class KartuPermintaan extends StatelessWidget {
  const KartuPermintaan({super.key, required this.permintaan, this.aksi});

  final Permintaan permintaan;

  /// Tombol keputusan (khusus halaman Persetujuan pemilik).
  final Widget? aksi;

  @override
  Widget build(BuildContext context) {
    final r = permintaan;
    final warna = warnaStatusPermintaan(r.status);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${r.namaBahan} • ${formatJumlah(r.jumlah)} ${r.satuan}',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: warna.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: warna),
                  ),
                  child: Text(
                    r.status,
                    style: TextStyle(color: warna, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Diajukan oleh ${r.namaPengaju}',
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            ),
            if (r.catatan.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                'Catatan: ${r.catatan}',
                style: const TextStyle(fontSize: 13),
              ),
            ],
            if (r.status == statusDitolak && r.alasan.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                'Alasan ditolak: ${r.alasan}',
                style: const TextStyle(fontSize: 13, color: AppColors.error),
              ),
            ],
            if (aksi != null) ...[const SizedBox(height: 12), aksi!],
          ],
        ),
      ),
    );
  }
}
