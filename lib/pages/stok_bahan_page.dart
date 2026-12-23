import 'package:flutter/material.dart';

import '../data/data_simulasi.dart';
import '../services/layanan_es_teh.dart';
import '../theme/app_colors.dart';
import '../utils/filter_bahan.dart';
import '../widgets/keadaan_kosong.dart';
import '../widgets/keadaan_stream.dart';
import '../widgets/status_badge.dart';
import '../widgets/tombol_keluar.dart';
import 'ajukan_permintaan_page.dart';
import 'catat_pembelian_page.dart';

/// Halaman Stok Bahan — frame Must dari wireframe Figma
/// Menampilkan: daftar bahan (stok, batas minimum, status Aman/Menipis),
/// tombol Catat Pembelian, keadaan kosong
/// Minggu 10: stok dibaca real-time dari collection `bahan`.
/// Minggu 13: pencarian (nama/satuan), filter status berjumlah, ringkasan,
/// dan grid dua kolom pada layar ≥ 860 px — semuanya dari SATU stream.
class StokBahanPage extends StatefulWidget {
  const StokBahanPage({super.key, this.pemilik = true});

  /// Minggu 15: pemilik mencatat pembelian; karyawan hanya mengajukan
  /// permintaan bahan (keputusan belanja ada di pemilik).
  final bool pemilik;

  /// Lebar minimum isi halaman untuk menampilkan dua kolom.
  static const double lebarDuaKolom = 860;

  @override
  State<StokBahanPage> createState() => _StokBahanPageState();
}

class _StokBahanPageState extends State<StokBahanPage> {
  Stream<List<Bahan>>? _streamBahan;
  final _cariController = TextEditingController();
  String _kataKunci = '';
  String _status = statusSemua;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _streamBahan ??= LayananScope.of(context).streamBahan();
  }

  @override
  void dispose() {
    _cariController.dispose();
    super.dispose();
  }

  void _hapusFilter() {
    _cariController.clear();
    setState(() {
      _kataKunci = '';
      _status = statusSemua;
    });
  }

  /// Minggu 14: buka langganan stream baru setelah gagal (tombol Coba Lagi).
  void _cobaLagi() {
    setState(() => _streamBahan = LayananScope.of(context).streamBahan());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Stok Bahan'),
        actions: const [TombolKeluar()],
      ),
      body: Column(
        children: [
          // Satu langganan stream membangun ringkasan, chip, dan daftar
          Expanded(
            child: StreamBuilder<List<Bahan>>(
              stream: _streamBahan,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting &&
                    !snapshot.hasData) {
                  return const MemuatData();
                }
                if (snapshot.hasError) {
                  return GagalMemuat(onCobaLagi: _cobaLagi);
                }
                final semua = snapshot.data ?? const <Bahan>[];

                // Belum ada data sama sekali: tidak perlu kotak cari/filter
                if (semua.isEmpty) {
                  return const KeadaanKosong(
                    ikon: Icons.inventory_2_outlined,
                    pesan: 'Belum ada bahan.\nTambahkan bahan baku pertama.',
                  );
                }

                // Jumlah dari data LENGKAP; daftar dari hasil saringan
                final jumlah = hitungStatusStok(semua);
                final hasil = saringBahan(
                  semua,
                  kataKunci: _kataKunci,
                  status: _status,
                );

                return Column(
                  children: [
                    _Ringkasan(jumlah: jumlah),
                    _kotakCari(),
                    _chipStatus(jumlah),
                    Expanded(
                      child: hasil.isEmpty
                          ? KeadaanKosong(
                              ikon: Icons.search_off,
                              pesan:
                                  filterAktif(
                                    kataKunci: _kataKunci,
                                    status: _status,
                                  )
                                  ? 'Tidak ada bahan yang cocok.\nUbah kata kunci atau filter.'
                                  : 'Belum ada bahan.',
                              // Minggu 14: pemulihan langsung dari pesan kosong
                              labelAksi: 'Reset Filter',
                              onAksi: _hapusFilter,
                            )
                          : _daftar(hasil),
                    ),
                  ],
                );
              },
            ),
          ),
          // Aksi utama di bawah
          Padding(
            padding: const EdgeInsets.all(16),
            child: widget.pemilik
                ? FilledButton.icon(
                    // Tahap C: buka form Catat Pembelian (bahan masuk)
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const CatatPembelianPage(),
                      ),
                    ),
                    icon: const Icon(Icons.shopping_cart),
                    label: const Text('Catat Pembelian'),
                  )
                : FilledButton.icon(
                    // Minggu 15: karyawan mengajukan, pemilik yang memutuskan
                    key: const Key('stok-ajukan'),
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const AjukanPermintaanPage(),
                      ),
                    ),
                    icon: const Icon(Icons.playlist_add),
                    label: const Text('Ajukan Permintaan Bahan'),
                  ),
          ),
        ],
      ),
    );
  }

  /// Pencarian nama atau satuan bahan, tanpa beda huruf besar/kecil.
  Widget _kotakCari() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: TextField(
        key: const Key('cari-bahan'),
        controller: _cariController,
        decoration: InputDecoration(
          hintText: 'Cari nama bahan atau satuan (mis. gula, ml)',
          prefixIcon: const Icon(Icons.search),
          suffixIcon: _kataKunci.isEmpty
              ? null
              : IconButton(
                  tooltip: 'Hapus pencarian',
                  icon: const Icon(Icons.clear),
                  onPressed: () {
                    _cariController.clear();
                    setState(() => _kataKunci = '');
                  },
                ),
          border: const OutlineInputBorder(),
          isDense: true,
        ),
        onChanged: (teks) => setState(() => _kataKunci = teks),
      ),
    );
  }

  /// Chip status berjumlah. Bisa digabung dengan pencarian.
  Widget _chipStatus(Map<String, int> jumlah) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Wrap(
          spacing: 8,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            for (final s in [statusSemua, ...daftarStatusStok])
              FilterChip(
                key: Key('chip-$s'),
                label: Text(
                  '$s (${s == statusSemua ? jumlah['total'] : jumlah[s] ?? 0})',
                ),
                selected: _status == s,
                onSelected: (_) => setState(() => _status = s),
              ),
            if (filterAktif(kataKunci: _kataKunci, status: _status))
              TextButton(onPressed: _hapusFilter, child: const Text('Reset')),
          ],
        ),
      ),
    );
  }

  /// Satu kolom di ponsel, dua kolom bila isi halaman ≥ 860 px.
  Widget _daftar(List<Bahan> hasil) {
    return LayoutBuilder(
      builder: (context, batas) {
        if (batas.maxWidth >= StokBahanPage.lebarDuaKolom) {
          return GridView.builder(
            key: const Key('grid-bahan'),
            padding: const EdgeInsets.all(16),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              // Tinggi kartu dipatok, bukan rasio, supaya tidak meluber
              mainAxisExtent: 150,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
            ),
            itemCount: hasil.length,
            itemBuilder: (context, i) => _KartuBahan(bahan: hasil[i]),
          );
        }
        return ListView.builder(
          key: const Key('list-bahan'),
          padding: const EdgeInsets.all(16),
          itemCount: hasil.length,
          itemBuilder: (context, i) => _KartuBahan(bahan: hasil[i]),
        );
      },
    );
  }
}

/// Ringkasan jumlah bahan Aman / Menipis / Habis / Total.
class _Ringkasan extends StatelessWidget {
  const _Ringkasan({required this.jumlah});

  final Map<String, int> jumlah;

  @override
  Widget build(BuildContext context) {
    Widget kotak(String label, int nilai, Color warna) => Expanded(
      child: Container(
        key: Key('ringkasan-$label'),
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: warna.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          children: [
            Text(
              '$nilai',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: warna,
              ),
            ),
            Text(label, style: const TextStyle(fontSize: 12)),
          ],
        ),
      ),
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Row(
        children: [
          kotak('Aman', jumlah['Aman'] ?? 0, AppColors.success),
          const SizedBox(width: 8),
          kotak('Menipis', jumlah['Menipis'] ?? 0, AppColors.warning),
          const SizedBox(width: 8),
          kotak('Habis', jumlah['Habis'] ?? 0, AppColors.error),
          const SizedBox(width: 8),
          kotak('Total', jumlah['total'] ?? 0, AppColors.primary),
        ],
      ),
    );
  }
}

/// Kartu satu bahan — dipakai oleh daftar satu kolom dan grid dua kolom.
class _KartuBahan extends StatelessWidget {
  const _KartuBahan({required this.bahan});

  final Bahan bahan;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: const Icon(Icons.inventory_2),
        title: Text(
          bahan.nama,
          style: const TextStyle(fontSize: 16),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text(
              'Stok: ${formatJumlah(bahan.stok)} ${bahan.satuan} • Min: ${formatJumlah(bahan.stokMinimum)} ${bahan.satuan}',
              style: const TextStyle(fontSize: 14),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 8),
            StatusBadge(status: statusStok(bahan)),
          ],
        ),
        // Biaya per satuan — dasar perhitungan laba kotor
        trailing: Text(
          '${formatHargaSatuan(bahan.biayaPerSatuan)}/${bahan.satuan}',
          style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
        ),
      ),
    );
  }
}
