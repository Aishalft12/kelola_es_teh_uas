import '../data/data_simulasi.dart';

/// Minggu 13 — pencarian dan filter status stok, dikerjakan di Dart (memori).
///
/// Alasan menyaring di Dart, bukan query Firestore:
/// - daftar bahan satu usaha kecil (puluhan dokumen), sudah dilanggan lewat
///   satu stream di halaman Stok;
/// - pencarian "mengandung kata" tanpa beda huruf tidak didukung query
///   Firestore biasa dan butuh indeks/layanan tambahan;
/// - status stok (Aman/Menipis/Habis) dihitung dari stok vs stok minimum,
///   tidak tersimpan sebagai field, jadi memang harus dihitung di aplikasi.

const String statusSemua = 'Semua';
const List<String> daftarStatusStok = ['Aman', 'Menipis', 'Habis'];

/// Rapikan teks untuk dibandingkan: huruf kecil, spasi ganda jadi satu.
String normalisasi(String teks) =>
    teks.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

/// Saring bahan berdasarkan kata kunci (nama ATAU satuan) dan status stok.
/// Keduanya harus cocok bila dipakai bersamaan.
List<Bahan> saringBahan(
  List<Bahan> daftar, {
  String kataKunci = '',
  String status = statusSemua,
}) {
  final kunci = normalisasi(kataKunci);
  return daftar.where((b) {
    final cocokStatus = status == statusSemua || statusStok(b) == status;
    if (!cocokStatus) return false;
    if (kunci.isEmpty) return true;
    return normalisasi(b.nama).contains(kunci) ||
        normalisasi(b.satuan).contains(kunci);
  }).toList();
}

/// Jumlah bahan per status + total. Dihitung dari daftar LENGKAP
/// (bukan hasil saringan), supaya angka di chip tidak berubah saat mencari.
Map<String, int> hitungStatusStok(List<Bahan> daftar) {
  final hasil = {for (final s in daftarStatusStok) s: 0};
  for (final b in daftar) {
    final s = statusStok(b);
    hasil[s] = (hasil[s] ?? 0) + 1;
  }
  hasil['total'] = daftar.length;
  return hasil;
}

/// true bila pengguna sedang mencari atau memilih status selain Semua.
bool filterAktif({required String kataKunci, required String status}) =>
    normalisasi(kataKunci).isNotEmpty || status != statusSemua;
