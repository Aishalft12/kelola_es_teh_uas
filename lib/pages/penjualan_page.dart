import 'package:flutter/material.dart';

import '../data/data_simulasi.dart';
import '../services/layanan_es_teh.dart';
import '../theme/app_colors.dart';
import '../widgets/keadaan_kosong.dart';
import '../widgets/keadaan_stream.dart';
import '../widgets/lebar_konten.dart';
import '../widgets/tombol_keluar.dart';

/// Halaman Penjualan — frame Must dari wireframe Figma
/// Menampilkan: daftar menu dengan pengatur jumlah, pilihan tingkat gula,
/// total, tombol Simpan Penjualan
/// Minggu 10: menu & bahan dibaca real-time dari Firestore; penjualan disimpan
/// ke collection `penjualan` dengan validasi stok (ditolak bila tidak cukup).
/// Minggu 11: satu halaman, dua mode. Bila [penjualanAwal] diisi, halaman
/// bekerja sebagai mode ubah: jumlah & gula terisi data lama dan tombol
/// menjadi "Simpan Perubahan".
class PenjualanPage extends StatefulWidget {
  /// null = mode tambah; terisi = mode ubah
  final Penjualan? penjualanAwal;

  /// Minggu 12: dipanggil setelah penjualan BERHASIL tersimpan (mode tambah),
  /// supaya HalamanUtama memindahkan pengguna ke Laporan. Bila gagal (stok
  /// kurang), callback tidak dipanggil dan pengguna tetap di halaman ini.
  final VoidCallback? onPenjualanTersimpan;

  const PenjualanPage({
    super.key,
    this.penjualanAwal,
    this.onPenjualanTersimpan,
  });

  @override
  State<PenjualanPage> createState() => _PenjualanPageState();
}

class _PenjualanPageState extends State<PenjualanPage> {
  // Map menuId -> jumlah yang dipilih
  final Map<String, int> _jumlahDipilih = {};
  // Map menuId -> tingkat gula
  final Map<String, String> _gulaDipilih = {};
  // Tahap A2: metode bayar transaksi ini
  String _metodeBayar = metodeTunai;

  Stream<List<Menu>>? _streamMenu;
  Stream<List<Bahan>>? _streamBahan;
  bool _sedangMenyimpan = false;

  bool get _modeUbah => widget.penjualanAwal != null;

  @override
  void initState() {
    super.initState();
    // Mode ubah: isi awal dari data lama
    final awal = widget.penjualanAwal;
    if (awal != null) {
      _jumlahDipilih.addAll(awal.keranjang);
      _gulaDipilih.addAll(awal.gula);
      _metodeBayar = awal.metodeBayar;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final layanan = LayananScope.of(context);
    _streamMenu ??= layanan.streamMenu();
    _streamBahan ??= layanan.streamBahan();
  }

  int _total(List<Menu> daftarMenu) {
    int total = 0;
    for (final menu in daftarMenu) {
      total += menu.harga * (_jumlahDipilih[menu.id] ?? 0);
    }
    return total;
  }

  /// Biaya bahan keranjang saat ini (dari resep) — laba kotor terlihat sejak awal.
  int _biayaBahan(List<Menu> daftarMenu, List<Bahan> daftarBahan) {
    int biaya = 0;
    for (final menu in daftarMenu) {
      final jumlah = _jumlahDipilih[menu.id] ?? 0;
      if (jumlah == 0) continue;
      biaya += biayaBahanMenu(menu, daftarBahan) * jumlah;
    }
    return biaya;
  }

  // Minggu 14 (BUG-07): id tetap untuk isi keranjang yang sama. Bila simpan
  // diulang setelah koneksi putus, server mengenali penjualan yang sudah
  // tercatat sehingga tidak tergandakan. Isi berubah → id baru.
  String? _idPercobaan;
  String? _isiPercobaan;

  String _idUntukIsiSekarang() {
    final isi = '$_jumlahDipilih|$_gulaDipilih|$_metodeBayar';
    if (isi != _isiPercobaan || _idPercobaan == null) {
      _isiPercobaan = isi;
      _idPercobaan = buatIdAcak();
    }
    return _idPercobaan!;
  }

  Future<void> _simpanPenjualan(List<Menu> daftarMenu) async {
    setState(() => _sedangMenyimpan = true);
    final layanan = LayananScope.of(context);

    // Satu tombol, dua tujuan.
    // Tambah: cek stok (B3), kurangi stok (B1), catat penjualan (B2).
    // Ubah: stok penjualan lama dikembalikan dulu, baru keranjang baru dicek.
    HasilSimpan hasil;
    try {
      if (_modeUbah) {
        hasil = await layanan.ubahPenjualan(
          idPenjualan: widget.penjualanAwal!.id,
          keranjang: Map.of(_jumlahDipilih),
          gula: Map.of(_gulaDipilih),
          daftarMenu: daftarMenu,
          metodeBayar: _metodeBayar,
        );
      } else {
        hasil = await layanan.simpanPenjualan(
          keranjang: Map.of(_jumlahDipilih),
          gula: Map.of(_gulaDipilih),
          daftarMenu: daftarMenu,
          metodeBayar: _metodeBayar,
          idPenjualan: _idUntukIsiSekarang(),
        );
      }
    } catch (_) {
      // Minggu 14 (BUG-07): apa pun yang terjadi, tombol tidak boleh menggantung
      hasil = const HasilSimpan(false, pesanTidakTerhubung);
    }
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(hasil.pesan),
        backgroundColor: hasil.berhasil ? AppColors.success : AppColors.error,
      ),
    );

    if (_modeUbah && hasil.berhasil) {
      Navigator.pop(context, true);
      return;
    }

    setState(() {
      _sedangMenyimpan = false;
      // Bila ditolak, keranjang dibiarkan supaya jumlahnya bisa diperbaiki.
      if (hasil.berhasil) {
        _idPercobaan = null; // transaksi berikutnya memakai id baru
        _jumlahDipilih.clear();
        _gulaDipilih.clear();
        _metodeBayar = metodeTunai;
      }
    });

    // Periksa hasil dulu: hanya penjualan yang tersimpan yang melanjutkan alur.
    if (hasil.berhasil) widget.onPenjualanTersimpan?.call();
  }

  /// Minggu 14: buka langganan stream baru setelah gagal (tombol Coba Lagi).
  void _cobaLagi() {
    final layanan = LayananScope.of(context);
    setState(() {
      _streamMenu = layanan.streamMenu();
      _streamBahan = layanan.streamBahan();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_modeUbah ? 'Ubah Penjualan' : 'Penjualan'),
        actions: _modeUbah ? null : const [TombolKeluar()],
      ),
      body: LebarKonten(
        child: StreamBuilder<List<Menu>>(
          stream: _streamMenu,
          builder: (context, snapMenu) {
            return StreamBuilder<List<Bahan>>(
              stream: _streamBahan,
              builder: (context, snapBahan) {
                final menunggu =
                    (snapMenu.connectionState == ConnectionState.waiting &&
                        !snapMenu.hasData) ||
                    (snapBahan.connectionState == ConnectionState.waiting &&
                        !snapBahan.hasData);
                if (menunggu) return const MemuatData();
                if (snapMenu.hasError || snapBahan.hasError) {
                  return GagalMemuat(onCobaLagi: _cobaLagi);
                }
                final daftarMenu = snapMenu.data ?? const <Menu>[];
                final daftarBahan = snapBahan.data ?? const <Bahan>[];
                return _isi(daftarMenu, daftarBahan);
              },
            );
          },
        ),
      ),
    );
  }

  Widget _isi(List<Menu> daftarMenu, List<Bahan> daftarBahan) {
    final total = _total(daftarMenu);
    final biayaBahan = _biayaBahan(daftarMenu, daftarBahan);
    return Column(
      children: [
        Expanded(
          child: daftarMenu.isEmpty
              ? const KeadaanKosong(
                  ikon: Icons.point_of_sale_outlined,
                  pesan: 'Belum ada menu tersedia.\nTambahkan menu terlebih dahulu.',
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: daftarMenu.length,
                  itemBuilder: (context, i) {
                    final menu = daftarMenu[i];
                    final jumlah = _jumlahDipilih[menu.id] ?? 0;
                    final gula = _gulaDipilih[menu.id] ?? 'Normal';

                    return Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Nama menu & harga
                            Row(
                              children: [
                                Icon(
                                  Icons.local_cafe,
                                  color: menu.bisaDijual
                                      ? AppColors.primary
                                      : AppColors.textSecondary,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    menu.nama,
                                    style: const TextStyle(fontSize: 16),
                                  ),
                                ),
                                Text(
                                  formatRupiah(menu.harga),
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            // Pengatur jumlah
                            Row(
                              children: [
                                const Text(
                                  'Jumlah: ',
                                  style: TextStyle(fontSize: 14),
                                ),
                                IconButton(
                                  // Tombol − tetap aktif bila sudah ada jumlah,
                                  // supaya penjualan lama bisa dikurangi saat diubah.
                                  onPressed: menu.bisaDijual || jumlah > 0
                                      ? () {
                                          setState(() {
                                            final current =
                                                _jumlahDipilih[menu.id] ?? 0;
                                            if (current > 0) {
                                              _jumlahDipilih[menu.id] =
                                                  current - 1;
                                            }
                                          });
                                        }
                                      : null,
                                  icon: const Icon(Icons.remove_circle_outline),
                                ),
                                Text(
                                  '$jumlah',
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                IconButton(
                                  // Tahap A3: menu tanpa resep / habis tidak bisa ditambah
                                  onPressed: menu.bisaDijual
                                      ? () {
                                          setState(() {
                                            final current =
                                                _jumlahDipilih[menu.id] ?? 0;
                                            _jumlahDipilih[menu.id] =
                                                current + 1;
                                          });
                                        }
                                      : null,
                                  icon: const Icon(Icons.add_circle_outline),
                                ),
                                // Label menempel di kanan kartu
                                if (!menu.bisaDijual)
                                  Expanded(
                                    child: Text(
                                      labelStatusMenu(menu),
                                      textAlign: TextAlign.right,
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: menu.punyaResep
                                            ? AppColors.error
                                            : AppColors.warning,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            // Pilihan tingkat gula
                            if (menu.bisaDijual && jumlah > 0) ...[
                              const Text(
                                'Tingkat Gula:',
                                style: TextStyle(fontSize: 14),
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 8,
                                children: ['Normal', 'Less', 'Extra'].map((g) {
                                  final isSelected = gula == g;
                                  return ChoiceChip(
                                    label: Text(g),
                                    selected: isSelected,
                                    onSelected: (_) {
                                      setState(() {
                                        _gulaDipilih[menu.id] = g;
                                      });
                                    },
                                  );
                                }).toList(),
                              ),
                            ],
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
        // Total dan tombol simpan
        Container(
          padding: const EdgeInsets.all(16),
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(top: BorderSide(color: AppColors.divider)),
          ),
          child: Column(
            children: [
              // Tahap A2: pilihan metode bayar, disimpan di data transaksi
              Row(
                children: [
                  const Text('Bayar:', style: TextStyle(fontSize: 16)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: SegmentedButton<String>(
                      key: const Key('pilihan-bayar'),
                      segments: const [
                        ButtonSegment(
                          value: metodeTunai,
                          label: Text('Tunai'),
                          icon: Icon(Icons.payments_outlined),
                        ),
                        ButtonSegment(
                          value: metodeQris,
                          label: Text('QRIS'),
                          icon: Icon(Icons.qr_code_2),
                        ),
                      ],
                      selected: {_metodeBayar},
                      onSelectionChanged: _sedangMenyimpan
                          ? null
                          : (pilihan) =>
                                setState(() => _metodeBayar = pilihan.first),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Total:',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                  Text(
                    formatRupiah(total),
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
              // Biaya bahan dihitung dari resep, bukan persentase tetap
              if (total > 0) ...[
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Flexible: di layar sempit teks turun baris, tidak meluap
                    const Flexible(
                      child: Text(
                        'Biaya bahan · laba kotor',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        '${formatRupiah(biayaBahan)} · '
                        '${formatRupiah(total - biayaBahan)}',
                        textAlign: TextAlign.right,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.success,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _sedangMenyimpan
                    ? null
                    : () => _simpanPenjualan(daftarMenu),
                icon: _sedangMenyimpan
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.save),
                label: Text(
                  _modeUbah ? 'Simpan Perubahan' : 'Simpan Penjualan',
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
