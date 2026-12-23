import 'package:flutter/material.dart';

import '../data/data_simulasi.dart';
import '../services/layanan_es_teh.dart';
import '../theme/app_colors.dart';
import '../widgets/keadaan_kosong.dart';
import '../widgets/keadaan_stream.dart';
import '../widgets/tombol_keluar.dart';
import 'penjualan_page.dart';

/// Halaman Laporan — frame Must dari wireframe Figma
/// Menampilkan: pilihan periode, total penjualan, laba kotor,
/// menu terlaris, keadaan kosong
/// Minggu 10: dibaca real-time dari collection `penjualan`, hanya milik
/// pengguna yang sedang login.
/// Minggu 11: setiap penjualan punya menu aksi Ubah dan Hapus (aktif hanya
/// selama status Tercatat); hapus selalu lewat dialog konfirmasi.
class LaporanPage extends StatefulWidget {
  const LaporanPage({super.key, this.semuaKasir = false});

  /// Minggu 15: pemilik melihat penjualan semua kasir.
  final bool semuaKasir;

  @override
  State<LaporanPage> createState() => _LaporanPageState();
}

class _LaporanPageState extends State<LaporanPage> {
  String _periode = 'minggu';
  Stream<List<Penjualan>>? _streamPenjualan;

  Stream<List<Penjualan>> _bukaStream() {
    final layanan = LayananScope.of(context);
    return widget.semuaKasir
        ? layanan.streamSemuaPenjualan()
        : layanan.streamPenjualanSaya();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _streamPenjualan ??= _bukaStream();
  }

  /// Mode ubah: buka halaman Penjualan yang sama dengan data lama terisi.
  void _ubah(Penjualan p) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => PenjualanPage(penjualanAwal: p)),
    );
  }

  /// Hapus selalu lewat dialog konfirmasi. Batal = tidak ada perubahan.
  Future<void> _hapus(Penjualan p) async {
    final ringkas = p.items.map((i) => '${i.jumlah}× ${i.namaMenu}').join(', ');
    final yakin = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus penjualan?'),
        content: Text(
          'Penjualan ${_formatWaktu(p.tanggal)} ($ringkas, ${formatRupiah(p.total)}) '
          'akan dihapus permanen dan stok bahannya dikembalikan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.error,
              minimumSize: const Size(0, 40),
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (yakin != true || !mounted) return;

    final layanan = LayananScope.of(context);
    final daftarMenu = await layanan.streamMenu().first;
    final hasil = await layanan.hapusPenjualan(
      idPenjualan: p.id,
      daftarMenu: daftarMenu,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(hasil.pesan),
        backgroundColor: hasil.berhasil ? AppColors.success : AppColors.error,
      ),
    );
  }

  static String _formatWaktu(DateTime t) =>
      '${t.day}/${t.month}/${t.year} • '
      '${t.hour.toString().padLeft(2, '0')}.${t.minute.toString().padLeft(2, '0')}';

  /// Minggu 14: buka langganan stream baru setelah gagal (tombol Coba Lagi).
  void _cobaLagi() {
    setState(() => _streamPenjualan = _bukaStream());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Laporan'),
        actions: const [TombolKeluar()],
      ),
      body: StreamBuilder<List<Penjualan>>(
        stream: _streamPenjualan,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData) {
            return const MemuatData();
          }
          if (snapshot.hasError) return GagalMemuat(onCobaLagi: _cobaLagi);
          return _isi(snapshot.data ?? const <Penjualan>[]);
        },
      ),
    );
  }

  Widget _isi(List<Penjualan> daftarPenjualan) {
    // Filter periode: hari ini / 7 hari terakhir / 30 hari terakhir
    final sekarang = DateTime.now();
    final DateTime batasAwal;
    switch (_periode) {
      case 'hari':
        batasAwal = DateTime(sekarang.year, sekarang.month, sekarang.day);
        break;
      case 'bulan':
        batasAwal = sekarang.subtract(const Duration(days: 30));
        break;
      default:
        batasAwal = sekarang.subtract(const Duration(days: 7));
    }
    final penjualanPeriode = daftarPenjualan
        .where((p) => !p.tanggal.isBefore(batasAwal))
        .toList();

    final totalPenjualan = penjualanPeriode.fold(0, (sum, p) => sum + p.total);
    // Tahap A2: rincian total per metode bayar
    final perMetode = totalPerMetodeBayar(penjualanPeriode);

    // Hitung jumlah gelas terjual dan menu terlaris
    final Map<String, int> menuCount = {};
    int totalGelas = 0;
    for (final p in penjualanPeriode) {
      for (final item in p.items) {
        menuCount[item.namaMenu] =
            (menuCount[item.namaMenu] ?? 0) + item.jumlah;
        totalGelas += item.jumlah;
      }
    }

    // Menu terlaris
    String? menuTerlaris;
    int jumlahTerlaris = 0;
    if (menuCount.isNotEmpty) {
      final sorted = menuCount.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));
      menuTerlaris = sorted.first.key;
      jumlahTerlaris = sorted.first.value;
    }

    // B2 — laba kotor dihitung dari resep × harga beli bahan tiap baris
    // penjualan, bukan persentase tetap.
    final totalBiayaBahan = penjualanPeriode.fold(
      0,
      (sum, p) => sum + p.totalBiayaBahan,
    );
    final labaKotor = totalPenjualan - totalBiayaBahan;

    return Column(
      children: [
        // Pilihan periode
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              const Text('Periode: ', style: TextStyle(fontSize: 16)),
              const SizedBox(width: 8),
              Expanded(
                child: SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(
                      value: 'hari',
                      label: Text('Hari'),
                      icon: Icon(Icons.today),
                    ),
                    ButtonSegment(
                      value: 'minggu',
                      label: Text('Minggu'),
                      icon: Icon(Icons.date_range),
                    ),
                    ButtonSegment(
                      value: 'bulan',
                      label: Text('Bulan'),
                      icon: Icon(Icons.calendar_month),
                    ),
                  ],
                  selected: {_periode},
                  onSelectionChanged: (Set<String> selection) {
                    setState(() {
                      _periode = selection.first;
                    });
                  },
                ),
              ),
            ],
          ),
        ),
        // Area konten
        Expanded(
          child: penjualanPeriode.isEmpty
              ? const KeadaanKosong(
                  ikon: Icons.bar_chart_outlined,
                  pesan: 'Belum ada penjualan\npada periode ini.',
                )
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    // Kartu ringkasan: Total Penjualan
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Total Penjualan',
                              style: TextStyle(
                                fontSize: 14,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              formatRupiah(totalPenjualan),
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                            ),
                            const SizedBox(height: 8),
                            // Tahap A2: total tunai dan total QRIS
                            Wrap(
                              spacing: 16,
                              runSpacing: 4,
                              children: [
                                Text(
                                  'Tunai ${formatRupiah(perMetode[metodeTunai]!)}',
                                  key: const Key('total-tunai'),
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                                Text(
                                  'QRIS ${formatRupiah(perMetode[metodeQris]!)}',
                                  key: const Key('total-qris'),
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    // Kartu ringkasan: Laba Kotor
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Laba Kotor',
                              style: TextStyle(
                                fontSize: 14,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              formatRupiah(labaKotor),
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w700,
                                color: AppColors.success,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Penjualan ${formatRupiah(totalPenjualan)} − '
                              'biaya bahan ${formatRupiah(totalBiayaBahan)}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    // Kartu ringkasan: Jumlah Gelas
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Jumlah Gelas Terjual',
                              style: TextStyle(
                                fontSize: 14,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              '$totalGelas gelas',
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    // Menu terlaris
                    if (menuTerlaris != null) ...[
                      const Text(
                        'Menu Terlaris',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Card(
                        color: AppColors.primary.withValues(alpha: 0.08),
                        child: ListTile(
                          leading: const Icon(
                            Icons.emoji_events,
                            color: AppColors.warning,
                          ),
                          title: Text(
                            menuTerlaris,
                            style: const TextStyle(fontSize: 16),
                          ),
                          subtitle: Text(
                            '$jumlahTerlaris gelas terjual',
                            style: const TextStyle(fontSize: 14),
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    // Rincian penjualan per hari
                    const Text(
                      'Rincian Penjualan',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    // Minggu 12: petunjuk langkah terakhir alur
                    const Text(
                      'Ketuk ⋮ pada penjualan untuk mengubah atau menghapusnya.',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    for (final p in penjualanPeriode)
                      Card(
                        child: ExpansionTile(
                          leading: const Icon(Icons.receipt),
                          title: Text(
                            '${_formatWaktu(p.tanggal)} • ${p.metodeBayar}',
                            style: const TextStyle(fontSize: 16),
                          ),
                          subtitle: Text(
                            '${formatRupiah(p.total)} • ${p.status}'
                            '${p.diubahPada != null ? ' • diubah' : ''}',
                            style: TextStyle(
                              fontSize: 14,
                              color: p.bisaDiubah
                                  ? AppColors.primary
                                  : AppColors.textSecondary,
                            ),
                          ),
                          // Menu aksi: aktif hanya untuk status Tercatat
                          trailing: PopupMenuButton<String>(
                            key: Key('aksi-${p.id}'),
                            tooltip: 'Aksi penjualan',
                            icon: Icon(
                              p.bisaDiubah
                                  ? Icons.more_vert
                                  : Icons.lock_outline,
                            ),
                            onSelected: (aksi) {
                              if (aksi == 'ubah') {
                                _ubah(p);
                              } else {
                                _hapus(p);
                              }
                            },
                            itemBuilder: (_) => [
                              PopupMenuItem(
                                value: 'ubah',
                                enabled: p.bisaDiubah,
                                child: const ListTile(
                                  leading: Icon(Icons.edit),
                                  title: Text('Ubah'),
                                ),
                              ),
                              PopupMenuItem(
                                value: 'hapus',
                                enabled: p.bisaDiubah,
                                child: const ListTile(
                                  leading: Icon(
                                    Icons.delete_outline,
                                    color: AppColors.error,
                                  ),
                                  title: Text('Hapus'),
                                ),
                              ),
                            ],
                          ),
                          children: [
                            for (final item in p.items)
                              ListTile(
                                leading: const Icon(Icons.local_cafe, size: 20),
                                title: Text(
                                  item.namaMenu,
                                  style: const TextStyle(fontSize: 14),
                                ),
                                subtitle: Text(
                                  '${item.jumlah} gelas • Gula: ${item.tingkatGula}',
                                  style: const TextStyle(fontSize: 12),
                                ),
                                trailing: Text(
                                  formatRupiah(item.subtotal),
                                  style: const TextStyle(fontSize: 14),
                                ),
                              ),
                          ],
                        ),
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}
