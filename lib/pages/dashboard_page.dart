import 'package:flutter/material.dart';

import '../data/data_simulasi.dart';
import '../services/layanan_es_teh.dart';
import '../theme/app_colors.dart';
import '../widgets/keadaan_stream.dart';
import '../widgets/tombol_keluar.dart';
import 'persetujuan_page.dart';

/// Minggu 15 — Dashboard Bisnis (khusus Pemilik).
/// KPI dihitung oleh fungsi murni [hitungMetrikBisnis] dari data nyata:
/// penjualan semua kasir, bahan, permintaan, dan nama pengguna.
class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  Stream<List<Penjualan>>? _penjualan;
  Stream<List<Bahan>>? _bahan;
  Stream<List<Permintaan>>? _permintaan;
  Stream<List<Pengguna>>? _pengguna;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_penjualan == null) _hubungkan();
  }

  void _hubungkan() {
    final l = LayananScope.of(context);
    _penjualan = l.streamSemuaPenjualan();
    _bahan = l.streamBahan();
    _permintaan = l.streamSemuaPermintaan();
    _pengguna = l.streamSemuaPengguna();
  }

  void _cobaLagi() => setState(_hubungkan);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard Bisnis'),
        actions: const [TombolKeluar()],
      ),
      body: StreamBuilder<List<Penjualan>>(
        stream: _penjualan,
        builder: (context, sPenjualan) => StreamBuilder<List<Bahan>>(
          stream: _bahan,
          builder: (context, sBahan) => StreamBuilder<List<Permintaan>>(
            stream: _permintaan,
            builder: (context, sPermintaan) => StreamBuilder<List<Pengguna>>(
              stream: _pengguna,
              builder: (context, sPengguna) {
                final semua = [sPenjualan, sBahan, sPermintaan];
                if (semua.any((s) => s.hasError)) {
                  return GagalMemuat(onCobaLagi: _cobaLagi);
                }
                if (semua.any((s) => !s.hasData)) return const MemuatData();

                final nama = {
                  for (final p in sPengguna.data ?? const <Pengguna>[])
                    p.idPengguna: p.namaLengkap,
                };
                final m = hitungMetrikBisnis(
                  penjualan: sPenjualan.data!,
                  bahan: sBahan.data!,
                  permintaan: sPermintaan.data!,
                  namaPengguna: nama,
                );
                return _isi(m);
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _isi(MetrikBisnis m) {
    final persen = m.tingkatPersetujuan;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text('Hari ini', style: TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            _Kpi(
              kunci: 'kpi-penjualan',
              judul: 'Penjualan',
              nilai: formatRupiah(m.penjualanHariIni),
            ),
            _Kpi(
              kunci: 'kpi-laba',
              judul: 'Laba kotor',
              nilai: formatRupiah(m.labaKotorHariIni),
              warna: AppColors.success,
            ),
            _Kpi(
              kunci: 'kpi-transaksi',
              judul: 'Transaksi',
              nilai: '${m.transaksiHariIni} (${m.gelasHariIni} gelas)',
            ),
          ],
        ),
        const SizedBox(height: 16),
        const Text(
          'Persediaan & persetujuan',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            _Kpi(
              kunci: 'kpi-bahan',
              judul: 'Bahan perlu dibeli',
              nilai: '${m.bahanPerluBelanja}',
              warna: m.bahanPerluBelanja > 0
                  ? AppColors.warning
                  : AppColors.success,
            ),
            _Kpi(
              kunci: 'kpi-menunggu',
              judul: 'Permintaan menunggu',
              nilai: '${m.permintaanMenunggu}',
              warna: m.permintaanMenunggu > 0
                  ? AppColors.warning
                  : AppColors.success,
            ),
            _Kpi(
              kunci: 'kpi-persetujuan',
              judul: 'Tingkat persetujuan',
              nilai: persen == null ? '—' : '${persen.round()}%',
            ),
          ],
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          key: const Key('buka-persetujuan'),
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const PersetujuanPage()),
          ),
          icon: const Icon(Icons.fact_check),
          label: Text('Perlu Keputusan (${m.permintaanMenunggu})'),
        ),
        const SizedBox(height: 24),
        _Peringkat(
          judul: 'Menu terlaris (7 hari)',
          isi: m.menuTerlaris,
          satuan: (v) => '$v gelas',
        ),
        const SizedBox(height: 16),
        _Peringkat(
          judul: 'Penjualan per kasir (7 hari)',
          isi: m.penjualanPerKasir,
          satuan: formatRupiah,
        ),
      ],
    );
  }
}

class _Kpi extends StatelessWidget {
  const _Kpi({
    required this.kunci,
    required this.judul,
    required this.nilai,
    this.warna = AppColors.primary,
  });

  final String kunci;
  final String judul;
  final String nilai;
  final Color warna;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 160,
      child: Card(
        key: Key(kunci),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                judul,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                nilai,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: warna,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Peringkat extends StatelessWidget {
  const _Peringkat({
    required this.judul,
    required this.isi,
    required this.satuan,
  });

  final String judul;
  final List<MapEntry<String, int>> isi;
  final String Function(int) satuan;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(judul, style: const TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            if (isi.isEmpty)
              const Text(
                'Belum ada penjualan.',
                style: TextStyle(color: AppColors.textSecondary),
              )
            else
              for (final (i, e) in isi.take(5).indexed)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(
                    children: [
                      Text('${i + 1}. '),
                      Expanded(child: Text(e.key)),
                      Text(
                        satuan(e.value),
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
          ],
        ),
      ),
    );
  }
}
