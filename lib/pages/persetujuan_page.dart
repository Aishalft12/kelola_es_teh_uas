import 'package:flutter/material.dart';

import '../data/data_simulasi.dart';
import '../services/layanan_es_teh.dart';
import '../theme/app_colors.dart';
import '../widgets/keadaan_kosong.dart';
import '../widgets/keadaan_stream.dart';
import '../widgets/lebar_konten.dart';
import 'catat_pembelian_page.dart';
import 'permintaan_page.dart';

/// Minggu 15 — halaman Pemilik: memutuskan permintaan bahan dari semua
/// karyawan. Setujui langsung; Tolak wajib dengan alasan (≥ 5 karakter).
class PersetujuanPage extends StatefulWidget {
  const PersetujuanPage({super.key});

  @override
  State<PersetujuanPage> createState() => _PersetujuanPageState();
}

class _PersetujuanPageState extends State<PersetujuanPage> {
  Stream<List<Permintaan>>? _stream;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _stream ??= LayananScope.of(context).streamSemuaPermintaan();
  }

  void _cobaLagi() => setState(
    () => _stream = LayananScope.of(context).streamSemuaPermintaan(),
  );

  Future<void> _putuskan(Permintaan r, {required bool setuju}) async {
    var alasan = '';
    if (!setuju) {
      final isian = await _mintaAlasan(r);
      if (isian == null || !mounted) return; // batal
      alasan = isian;
    }
    final hasil = await LayananScope.of(context)
        .putuskanPermintaan(idPermintaan: r.id, setuju: setuju, alasan: alasan);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(hasil.pesan),
        backgroundColor: hasil.berhasil ? AppColors.success : AppColors.error,
        action: hasil.berhasil && setuju
            ? SnackBarAction(
                label: 'Catat Pembelian',
                textColor: Colors.white,
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const CatatPembelianPage()),
                ),
              )
            : null,
      ),
    );
  }

  /// Dialog alasan penolakan. null = dibatalkan.
  Future<String?> _mintaAlasan(Permintaan r) {
    final controller = TextEditingController();
    final formKey = GlobalKey<FormState>();
    return showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Tolak permintaan ${r.namaBahan}?'),
        content: Form(
          key: formKey,
          child: TextFormField(
            key: const Key('isi-alasan'),
            controller: controller,
            autofocus: true,
            maxLines: 2,
            decoration: const InputDecoration(
              labelText: 'Alasan penolakan',
              hintText: 'mis. stok gudang masih cukup',
            ),
            validator: validasiAlasanTolak,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Batal'),
          ),
          FilledButton(
            key: const Key('konfirmasi-tolak'),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.error,
              minimumSize: const Size(0, 40),
            ),
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.pop(dialogContext, controller.text.trim());
              }
            },
            child: const Text('Tolak'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Persetujuan Permintaan')),
      body: LebarKonten(
        child: StreamBuilder<List<Permintaan>>(
          stream: _stream,
          builder: (context, snapshot) {
            if (snapshot.hasError) return GagalMemuat(onCobaLagi: _cobaLagi);
            if (!snapshot.hasData) return const MemuatData();
            final daftar = snapshot.data!;
            if (daftar.isEmpty) {
              return const KeadaanKosong(
                ikon: Icons.inbox_outlined,
                pesan: 'Belum ada permintaan dari karyawan.',
              );
            }
            return ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: daftar.length,
              itemBuilder: (context, i) {
                final r = daftar[i];
                return KartuPermintaan(
                  permintaan: r,
                  aksi: r.menunggu
                      ? Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                key: Key('tolak-${r.id}'),
                                onPressed: () => _putuskan(r, setuju: false),
                                child: const Text('Tolak'),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: FilledButton(
                                key: Key('setujui-${r.id}'),
                                style: FilledButton.styleFrom(
                                  minimumSize: const Size(0, 40),
                                ),
                                onPressed: () => _putuskan(r, setuju: true),
                                child: const Text('Setujui'),
                              ),
                            ),
                          ],
                        )
                      : null,
                );
              },
            );
          },
        ),
      ),
    );
  }
}
