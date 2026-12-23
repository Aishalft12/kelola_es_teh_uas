import 'package:flutter/material.dart';

import '../data/data_simulasi.dart';
import '../services/layanan_es_teh.dart';
import '../theme/app_colors.dart';
import '../widgets/keadaan_stream.dart';
import '../widgets/lebar_konten.dart';

/// Minggu 15 — form Karyawan: ajukan bahan yang perlu dibeli ke pemilik.
class AjukanPermintaanPage extends StatefulWidget {
  const AjukanPermintaanPage({super.key, this.idBahanAwal});

  /// Bahan yang langsung terpilih (mis. dibuka dari kartu bahan menipis).
  final String? idBahanAwal;

  @override
  State<AjukanPermintaanPage> createState() => _AjukanPermintaanPageState();
}

class _AjukanPermintaanPageState extends State<AjukanPermintaanPage> {
  final _formKey = GlobalKey<FormState>();
  final _jumlahController = TextEditingController();
  final _catatanController = TextEditingController();
  Stream<List<Bahan>>? _streamBahan;
  String? _idBahan;
  bool _sedangMengirim = false;

  @override
  void initState() {
    super.initState();
    _idBahan = widget.idBahanAwal;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _streamBahan ??= LayananScope.of(context).streamBahan();
  }

  @override
  void dispose() {
    _jumlahController.dispose();
    _catatanController.dispose();
    super.dispose();
  }

  double? _bacaJumlah() =>
      double.tryParse(_jumlahController.text.trim().replaceAll(',', '.'));

  Future<void> _kirim() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _sedangMengirim = true);
    final layanan = LayananScope.of(context);
    HasilSimpan hasil;
    try {
      hasil = await layanan.ajukanPermintaan(
        idBahan: _idBahan!,
        jumlah: _bacaJumlah()!,
        catatan: _catatanController.text,
      );
    } catch (_) {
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
      setState(() => _sedangMengirim = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Ajukan Permintaan')),
      body: LebarKonten(
        child: StreamBuilder<List<Bahan>>(
          stream: _streamBahan,
          builder: (context, snapshot) {
            if (!snapshot.hasData) {
              return snapshot.hasError
                  ? const GagalMemuat()
                  : const MemuatData();
            }
            final daftarBahan = snapshot.data!;
            final bahan = cariBahanById(daftarBahan, _idBahan);
            return Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  DropdownButtonFormField<String>(
                    key: const Key('minta-bahan'),
                    initialValue: _idBahan,
                    decoration: const InputDecoration(
                      labelText: 'Bahan',
                      border: OutlineInputBorder(),
                    ),
                    items: [
                      for (final b in daftarBahan)
                        DropdownMenuItem(
                          value: b.id,
                          child: Text('${b.nama} (${statusStok(b)})'),
                        ),
                    ],
                    onChanged: (id) => setState(() => _idBahan = id),
                    validator: (id) => id == null ? 'Pilih bahan dulu' : null,
                  ),
                  if (bahan != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      'Stok sekarang: ${formatJumlah(bahan.stok)} ${bahan.satuan} • '
                      'minimum ${formatJumlah(bahan.stokMinimum)} ${bahan.satuan}',
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  TextFormField(
                    key: const Key('minta-jumlah'),
                    controller: _jumlahController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(
                      labelText: 'Jumlah yang diminta',
                      suffixText: bahan?.satuan,
                      border: const OutlineInputBorder(),
                    ),
                    validator: (_) => validasiPermintaan(
                      idBahan: _idBahan ?? 'x',
                      jumlah: _bacaJumlah(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    key: const Key('minta-catatan'),
                    controller: _catatanController,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Catatan (opsional)',
                      hintText: 'mis. untuk stok akhir pekan',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 24),
                  FilledButton.icon(
                    key: const Key('kirim-permintaan'),
                    onPressed: _sedangMengirim ? null : _kirim,
                    icon: const Icon(Icons.send),
                    label: const Text('Kirim ke Pemilik'),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
