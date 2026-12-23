import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/data_simulasi.dart';
import '../services/layanan_es_teh.dart';
import '../theme/app_colors.dart';
import '../widgets/keadaan_stream.dart';
import '../widgets/lebar_konten.dart';

/// Tahap C — form Catat Pembelian (bahan masuk).
///
/// Pengguna memilih bahan, mengisi jumlah beli (dalam satuan dasar atau
/// per kemasan) dan harga total. Sebelum disimpan, form menampilkan
/// pratinjau stok dan harga rata-rata baru dengan rumus Bab II, jadi
/// hasilnya bisa dicocokkan dengan hitungan di kertas.
class CatatPembelianPage extends StatefulWidget {
  const CatatPembelianPage({super.key});

  @override
  State<CatatPembelianPage> createState() => _CatatPembelianPageState();
}

class _CatatPembelianPageState extends State<CatatPembelianPage> {
  final _formKey = GlobalKey<FormState>();
  final _jumlahController = TextEditingController();
  final _hargaController = TextEditingController();

  Stream<List<Bahan>>? _streamBahan;
  String? _idBahan;
  bool _perKemasan = false;
  bool _sedangMenyimpan = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _streamBahan ??= LayananScope.of(context).streamBahan();
  }

  @override
  void dispose() {
    _jumlahController.dispose();
    _hargaController.dispose();
    super.dispose();
  }

  /// "1,5" atau "1.5" → 1.5
  double? _bacaJumlah() =>
      double.tryParse(_jumlahController.text.trim().replaceAll(',', '.'));

  /// "14.000" atau "14000" → 14000
  int? _bacaHarga() =>
      int.tryParse(_hargaController.text.trim().replaceAll('.', ''));

  /// Jumlah beli dalam satuan dasar (gram / ml / pcs).
  double? _jumlahDasar(Bahan bahan) {
    final isian = _bacaJumlah();
    if (isian == null) return null;
    return _perKemasan ? isian * bahan.isiKemasan : isian;
  }

  // Minggu 14 (BUG-07): id tetap untuk isian yang sama supaya simpan ulang
  // setelah koneksi putus tidak menambah stok dua kali.
  String? _idPercobaan;
  String? _isiPercobaan;

  Future<void> _simpan(Bahan bahan) async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _sedangMenyimpan = true);

    final jumlah = _jumlahDasar(bahan)!;
    final harga = _bacaHarga()!;
    final isi = '${bahan.id}|$jumlah|$harga';
    if (isi != _isiPercobaan || _idPercobaan == null) {
      _isiPercobaan = isi;
      _idPercobaan = buatIdAcak();
    }

    final layanan = LayananScope.of(context);
    HasilSimpan hasil;
    try {
      hasil = await layanan.catatPembelian(
        idBahan: bahan.id,
        jumlahBeli: jumlah,
        hargaTotal: harga,
        idPembelian: _idPercobaan,
      );
    } catch (_) {
      // Minggu 14 (BUG-07): tombol tidak boleh menggantung
      hasil = const HasilSimpan(false, pesanTidakTerhubung);
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(hasil.pesan),
        backgroundColor: hasil.berhasil ? AppColors.success : AppColors.error,
      ),
    );
    if (hasil.berhasil) {
      Navigator.pop(context, true);
    } else {
      setState(() => _sedangMenyimpan = false);
    }
  }

  /// Minggu 14: buka langganan stream baru setelah gagal (tombol Coba Lagi).
  void _cobaLagi() {
    setState(() => _streamBahan = LayananScope.of(context).streamBahan());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Catat Pembelian')),
      body: LebarKonten(
        child: StreamBuilder<List<Bahan>>(
          stream: _streamBahan,
          builder: (context, snapshot) {
            if (!snapshot.hasData) {
              return snapshot.hasError
                  ? GagalMemuat(onCobaLagi: _cobaLagi)
                  : const MemuatData();
            }
            final daftarBahan = snapshot.data!;
            final bahan = cariBahanById(daftarBahan, _idBahan);
            return Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  // 1. Pilih bahan
                  DropdownButtonFormField<String>(
                    key: const Key('pilih-bahan'),
                    initialValue: _idBahan,
                    decoration: const InputDecoration(
                      labelText: 'Bahan',
                      border: OutlineInputBorder(),
                    ),
                    items: [
                      for (final b in daftarBahan)
                        DropdownMenuItem(value: b.id, child: Text(b.nama)),
                    ],
                    onChanged: _sedangMenyimpan
                        ? null
                        : (id) => setState(() => _idBahan = id),
                    validator: (id) => id == null ? 'Pilih bahan dulu' : null,
                  ),
                  if (bahan != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      'Stok sekarang: ${formatJumlah(bahan.stok)} ${bahan.satuan} • '
                      'harga rata-rata ${formatHargaSatuan(bahan.biayaPerSatuan)}/${bahan.satuan}',
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 16),

                    // 2. Satuan jumlah: dasar atau kemasan
                    SegmentedButton<bool>(
                      key: const Key('pilih-satuan'),
                      segments: [
                        ButtonSegment(value: false, label: Text(bahan.satuan)),
                        ButtonSegment(
                          value: true,
                          label: Text(
                            'kemasan (${formatJumlah(bahan.isiKemasan)} ${bahan.satuan})',
                          ),
                        ),
                      ],
                      selected: {_perKemasan},
                      onSelectionChanged: (pilihan) =>
                          setState(() => _perKemasan = pilihan.first),
                    ),
                    const SizedBox(height: 16),

                    // 3. Jumlah beli
                    TextFormField(
                      key: const Key('isi-jumlah'),
                      controller: _jumlahController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: InputDecoration(
                        labelText: 'Jumlah beli',
                        suffixText: _perKemasan ? 'kemasan' : bahan.satuan,
                        border: const OutlineInputBorder(),
                      ),
                      onChanged: (_) => setState(() {}),
                      validator: (_) {
                        final j = _bacaJumlah();
                        return j == null || j <= 0
                            ? 'Jumlah beli harus lebih dari 0'
                            : null;
                      },
                    ),
                    const SizedBox(height: 16),

                    // 4. Harga total
                    TextFormField(
                      key: const Key('isi-harga'),
                      controller: _hargaController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                      ],
                      decoration: const InputDecoration(
                        labelText: 'Harga total pembelian',
                        prefixText: 'Rp ',
                        helperText:
                            'Total yang dibayar, bukan harga per satuan',
                        border: OutlineInputBorder(),
                      ),
                      onChanged: (_) => setState(() {}),
                      validator: (_) {
                        final h = _bacaHarga();
                        return h == null || h <= 0
                            ? 'Harga total harus lebih dari 0'
                            : null;
                      },
                    ),
                    const SizedBox(height: 16),

                    // 5. Pratinjau hitungan (rumus Bab II)
                    _Pratinjau(
                      bahan: bahan,
                      jumlahBeli: _jumlahDasar(bahan),
                      hargaTotal: _bacaHarga(),
                    ),
                    const SizedBox(height: 24),
                    FilledButton.icon(
                      key: const Key('simpan-pembelian'),
                      onPressed: _sedangMenyimpan ? null : () => _simpan(bahan),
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
                      label: const Text('Simpan Pembelian'),
                    ),
                  ],
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Kartu pratinjau: stok dan harga rata-rata sebelum → sesudah.
class _Pratinjau extends StatelessWidget {
  const _Pratinjau({
    required this.bahan,
    required this.jumlahBeli,
    required this.hargaTotal,
  });

  final Bahan bahan;
  final double? jumlahBeli;
  final int? hargaTotal;

  @override
  Widget build(BuildContext context) {
    final salah = validasiPembelian(
      jumlahBeli: jumlahBeli,
      hargaTotal: hargaTotal,
    );
    if (salah != null) {
      return const Text(
        'Isi jumlah dan harga untuk melihat stok dan harga rata-rata baru.',
        style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
      );
    }
    final h = hitungPembelian(
      bahan: bahan,
      jumlahBeli: jumlahBeli!,
      hargaTotal: hargaTotal!,
    );
    final s = bahan.satuan;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Setelah disimpan',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Text(
              'Stok: ${formatJumlah(h.stokLama)} → ${formatJumlah(h.stokBaru)} $s',
              key: const Key('pratinjau-stok'),
            ),
            Text(
              'Harga rata-rata: ${formatHargaSatuan(h.hargaRataLama)} → '
              '${formatHargaSatuan(h.hargaRataBaru)}/$s',
              key: const Key('pratinjau-harga'),
            ),
            const SizedBox(height: 8),
            Text(
              '= (${formatJumlah(h.stokLama)} × ${formatHargaSatuan(h.hargaRataLama)} + '
              '${formatRupiah(hargaTotal!)}) ÷ (${formatJumlah(h.stokLama)} + ${formatJumlah(jumlahBeli!)})',
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
