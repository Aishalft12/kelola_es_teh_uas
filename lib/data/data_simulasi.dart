/// Model data dan logika inti Aplikasi Es Teh.
///
/// Sejak Minggu 10 data disimpan di Cloud Firestore. File ini berisi:
/// - model + toMap()/fromMap() untuk dokumen Firestore
/// - data awal (dipakai untuk auto-seed collection menu & bahan)
/// - logika murni tanpa Firebase, sehingga bisa diuji dengan unit test:
///   B1 pengurangan stok sesuai resep, B2 laba kotor dari resep,
///   B3 validasi kecukupan stok.
library;

import 'dart:math';

// ===== Bantu konversi angka dari Firestore =====
// Firestore bisa mengembalikan int atau double untuk field angka.
double _keDouble(Object? v) => (v as num?)?.toDouble() ?? 0;
int _keInt(Object? v) => (v as num?)?.toInt() ?? 0;

// ===== Model =====

/// Profil pengguna — collection `users`, Document ID = uid Firebase Auth.
/// Tahap B — peran pengguna (field `peran` di collection `users`).
/// pemilik  : semua menu (Menu, Penjualan, Stok, Laporan) + kelola karyawan
/// karyawan : hanya Penjualan dan Stok
/// Bila field kosong/tidak dikenal, dianggap karyawan (hak paling kecil).
const String peranPemilik = 'pemilik';
const String peranKaryawan = 'karyawan';

class Pengguna {
  final String idPengguna;
  final String namaLengkap;
  final String email;
  final String peran;

  const Pengguna({
    required this.idPengguna,
    required this.namaLengkap,
    required this.email,
    this.peran = peranKaryawan,
  });

  bool get isPemilik => peran == peranPemilik;

  /// Label untuk tampilan: "Pemilik" / "Karyawan".
  String get labelPeran => isPemilik ? 'Pemilik' : 'Karyawan';

  factory Pengguna.fromMap(String id, Map<String, dynamic> d) => Pengguna(
    idPengguna: id,
    namaLengkap: (d['nama_lengkap'] as String?) ?? '',
    email: (d['email'] as String?) ?? '',
    // Hanya 'pemilik' yang diakui sebagai pemilik; selain itu karyawan.
    peran: d['peran'] == peranPemilik ? peranPemilik : peranKaryawan,
  );
}

/// Satu baris resep: kebutuhan satu bahan untuk satu gelas.
/// Disimpan DI DALAM dokumen menu (denormalisasi): nama_bahan ikut disalin
/// supaya halaman Resep tidak perlu membaca collection bahan lagi.
class ResepItem {
  final String bahanId;
  final String namaBahan;
  final double jumlahPerGelas;

  const ResepItem({
    required this.bahanId,
    required this.namaBahan,
    required this.jumlahPerGelas,
  });

  Map<String, dynamic> toMap() => {
    'id_bahan': bahanId,
    'nama_bahan': namaBahan,
    'jumlah_per_gelas': jumlahPerGelas,
  };

  factory ResepItem.fromMap(Map<String, dynamic> d) => ResepItem(
    bahanId: (d['id_bahan'] as String?) ?? '',
    namaBahan: (d['nama_bahan'] as String?) ?? '',
    jumlahPerGelas: _keDouble(d['jumlah_per_gelas']),
  );
}

/// Menu — collection `menu`.
class Menu {
  final String id;
  final String nama;
  final String kategori;
  final int harga;
  final bool ketersediaan;
  final List<ResepItem> resep;
  final DateTime? dibuatPada;

  const Menu({
    required this.id,
    required this.nama,
    required this.kategori,
    required this.harga,
    required this.ketersediaan,
    this.resep = const [],
    this.dibuatPada,
  });

  /// Tahap A3: menu tanpa resep tidak boleh dijual, karena penjualannya
  /// tidak akan mengurangi stok dan biaya bahannya terhitung Rp 0.
  bool get punyaResep => resep.isNotEmpty;

  /// Boleh dijual = resep sudah diisi DAN ditandai tersedia.
  bool get bisaDijual => punyaResep && ketersediaan;

  Map<String, dynamic> toMap() => {
    'id_menu': id,
    'nama': nama,
    'kategori': kategori,
    'harga': harga,
    'tersedia': ketersediaan,
    'resep': resep.map((r) => r.toMap()).toList(),
  };

  factory Menu.fromMap(
    String id,
    Map<String, dynamic> d, {
    DateTime? dibuatPada,
  }) => Menu(
    id: id,
    nama: (d['nama'] as String?) ?? '',
    kategori: (d['kategori'] as String?) ?? '',
    harga: _keInt(d['harga']),
    ketersediaan: (d['tersedia'] as bool?) ?? true,
    resep: ((d['resep'] as List?) ?? const [])
        .map((r) => ResepItem.fromMap(Map<String, dynamic>.from(r as Map)))
        .toList(),
    dibuatPada: dibuatPada,
  );
}

/// Bahan baku — collection `bahan`.
class Bahan {
  final String id;
  final String nama;
  final String satuan;
  final double stok;
  final double stokMinimum;

  /// Harga satu kemasan beli (mis. 1 pack teh 500 gram = Rp 25.000).
  final int hargaBeli;

  /// Jumlah satuan di dalam satu kemasan (mis. 500 gram per pack).
  final double isiKemasan;

  /// Tahap C — harga rata-rata tertimbang per satuan (rupiah per gram/ml/pcs).
  /// null = belum pernah ada pembelian tercatat; dipakai harga kemasan awal.
  final double? hargaRata;

  const Bahan({
    required this.id,
    required this.nama,
    required this.satuan,
    required this.stok,
    required this.stokMinimum,
    required this.hargaBeli,
    required this.isiKemasan,
    this.hargaRata,
  });

  /// Biaya satu satuan bahan (rupiah per gram / ml / pcs).
  /// Memakai harga rata-rata tertimbang bila sudah ada pembelian (Tahap C),
  /// sehingga biaya bahan & laba kotor mengikuti harga beli sebenarnya.
  double get biayaPerSatuan =>
      hargaRata ?? (isiKemasan == 0 ? 0 : hargaBeli / isiKemasan);

  Bahan denganStok(double stokBaru) => Bahan(
    id: id,
    nama: nama,
    satuan: satuan,
    stok: stokBaru,
    stokMinimum: stokMinimum,
    hargaBeli: hargaBeli,
    isiKemasan: isiKemasan,
    hargaRata: hargaRata,
  );

  /// Tahap C — bahan setelah pembelian: stok dan harga rata-rata baru.
  Bahan setelahPembelian(double stokBaru, double hargaRataBaru) => Bahan(
    id: id,
    nama: nama,
    satuan: satuan,
    stok: stokBaru,
    stokMinimum: stokMinimum,
    hargaBeli: hargaBeli,
    isiKemasan: isiKemasan,
    hargaRata: hargaRataBaru,
  );

  Map<String, dynamic> toMap() => {
    'id_bahan': id,
    'nama': nama,
    'satuan': satuan,
    'stok': stok,
    'stok_minimum': stokMinimum,
    'harga_beli': hargaBeli,
    'isi_kemasan': isiKemasan,
    if (hargaRata != null) 'harga_rata': hargaRata,
  };

  factory Bahan.fromMap(String id, Map<String, dynamic> d) => Bahan(
    id: id,
    nama: (d['nama'] as String?) ?? '',
    satuan: (d['satuan'] as String?) ?? '',
    stok: _keDouble(d['stok']),
    stokMinimum: _keDouble(d['stok_minimum']),
    hargaBeli: _keInt(d['harga_beli']),
    isiKemasan: _keDouble(d['isi_kemasan']),
    // Bahan lama belum punya harga_rata → null (pakai harga kemasan)
    hargaRata: d['harga_rata'] == null ? null : _keDouble(d['harga_rata']),
  );
}

/// Satu baris penjualan. nama_menu disalin (denormalisasi) supaya Laporan
/// tidak perlu membaca collection menu; biaya_bahan disimpan agar laba kotor
/// tetap benar walau harga bahan berubah di kemudian hari.
class PenjualanItem {
  final String menuId;
  final String namaMenu;
  final int jumlah;
  final String tingkatGula;
  final int subtotal;
  final int biayaBahan;

  const PenjualanItem({
    required this.menuId,
    required this.namaMenu,
    required this.jumlah,
    required this.tingkatGula,
    required this.subtotal,
    required this.biayaBahan,
  });

  int get labaKotor => subtotal - biayaBahan;

  Map<String, dynamic> toMap() => {
    'id_menu': menuId,
    'nama_menu': namaMenu,
    'jumlah': jumlah,
    'tingkat_gula': tingkatGula,
    'subtotal': subtotal,
    'biaya_bahan': biayaBahan,
  };

  factory PenjualanItem.fromMap(Map<String, dynamic> d) => PenjualanItem(
    menuId: (d['id_menu'] as String?) ?? '',
    namaMenu: (d['nama_menu'] as String?) ?? '',
    jumlah: _keInt(d['jumlah']),
    tingkatGula: (d['tingkat_gula'] as String?) ?? 'Normal',
    subtotal: _keInt(d['subtotal']),
    biayaBahan: _keInt(d['biaya_bahan']),
  );
}

/// Status penjualan (Minggu 11).
/// Tercatat : masih boleh diubah/dihapus oleh pemiliknya.
/// Dikunci  : sudah direkap/disetor (diisi manual di Console), tidak boleh diubah.
const String statusTercatat = 'Tercatat';
const String statusDikunci = 'Dikunci';

/// Metode bayar (Tahap A2). Dokumen lama tanpa field ini dianggap Tunai.
const String metodeTunai = 'Tunai';
const String metodeQris = 'QRIS';
const List<String> daftarMetodeBayar = [metodeTunai, metodeQris];

/// Penjualan — collection `penjualan`, satu dokumen per transaksi.
class Penjualan {
  final String id;
  final String idPengguna;
  final DateTime tanggal;
  final List<PenjualanItem> items;
  final int total;
  final String status;
  final DateTime? diubahPada;
  final String metodeBayar;

  const Penjualan({
    this.id = '',
    this.idPengguna = '',
    required this.tanggal,
    required this.items,
    required this.total,
    this.status = statusTercatat,
    this.diubahPada,
    this.metodeBayar = metodeTunai,
  });

  /// Menu Ubah/Hapus hanya aktif selama status masih Tercatat.
  bool get bisaDiubah => status == statusTercatat;

  /// Keranjang (menuId → jumlah) dari baris penjualan, untuk mode ubah.
  Map<String, int> get keranjang {
    final hasil = <String, int>{};
    for (final i in items) {
      hasil[i.menuId] = (hasil[i.menuId] ?? 0) + i.jumlah;
    }
    return hasil;
  }

  /// Tingkat gula per menu, untuk mode ubah.
  Map<String, String> get gula => {
    for (final i in items) i.menuId: i.tingkatGula,
  };

  Penjualan salin({String? id, String? status}) => Penjualan(
    id: id ?? this.id,
    idPengguna: idPengguna,
    tanggal: tanggal,
    items: items,
    total: total,
    status: status ?? this.status,
    diubahPada: diubahPada,
    metodeBayar: metodeBayar,
  );

  int get totalBiayaBahan =>
      items.fold(0, (sum, item) => sum + item.biayaBahan);

  /// Laba kotor = total penjualan − total biaya bahan.
  int get labaKotor => total - totalBiayaBahan;

  Map<String, dynamic> toMap() => {
    'id_penjualan': id,
    'id_pengguna': idPengguna,
    'total': total,
    'biaya_bahan': totalBiayaBahan,
    'laba_kotor': labaKotor,
    'status': status,
    'metode_bayar': metodeBayar,
    'items': items.map((i) => i.toMap()).toList(),
  };

  factory Penjualan.fromMap(
    String id,
    Map<String, dynamic> d, {
    required DateTime tanggal,
    DateTime? diubahPada,
  }) => Penjualan(
    id: id,
    idPengguna: (d['id_pengguna'] as String?) ?? '',
    tanggal: tanggal,
    // Dokumen Minggu 10 belum punya field status → dianggap Tercatat
    status: (d['status'] as String?) ?? statusTercatat,
    diubahPada: diubahPada,
    // Penjualan sebelum Tahap A2 belum punya metode_bayar → dianggap Tunai
    metodeBayar: (d['metode_bayar'] as String?) ?? metodeTunai,
    total: _keInt(d['total']),
    items: ((d['items'] as List?) ?? const [])
        .map((i) => PenjualanItem.fromMap(Map<String, dynamic>.from(i as Map)))
        .toList(),
  );
}

/// Minggu 14 (BUG-07): batas waktu menunggu server sebelum menyerah.
const Duration batasWaktuServer = Duration(seconds: 15);

/// Pesan saat batas waktu habis. Simpan ulang aman karena memakai id yang sama.
const String pesanBatasWaktu =
    'Koneksi terputus atau terlalu lambat. Periksa internet lalu tekan Simpan lagi '
    '— data tidak akan tercatat dua kali.';

/// Id acak 20 karakter (seperti auto-ID Firestore) untuk satu percobaan simpan.
/// Dipakai ulang saat simpan diulang, sehingga simpan bersifat idempoten.
String buatIdAcak() {
  const huruf =
      'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789';
  final acak = Random.secure();
  return List.generate(20, (_) => huruf[acak.nextInt(huruf.length)]).join();
}

/// Pesan bila server tidak bisa dihubungi (offline / jaringan putus).
const String pesanTidakTerhubung =
    'Tidak dapat terhubung ke server. Periksa koneksi internet.';

/// Hasil percobaan menyimpan penjualan.
class HasilSimpan {
  final bool berhasil;
  final String pesan;

  const HasilSimpan(this.berhasil, this.pesan);
}

// ===== Data awal (auto-seed Firestore & data uji) =====

/// Menu awal. Resep ada di dalam setiap menu.
const List<Menu> menuAwal = [
  Menu(
    id: 'menu1',
    nama: 'Es Teh Manis',
    kategori: 'Es Teh',
    harga: 5000,
    ketersediaan: true,
    resep: [
      ResepItem(bahanId: 'bahan1', namaBahan: 'Teh', jumlahPerGelas: 5),
      ResepItem(bahanId: 'bahan2', namaBahan: 'Gula', jumlahPerGelas: 15),
      ResepItem(bahanId: 'bahan4', namaBahan: 'Gelas', jumlahPerGelas: 1),
    ],
  ),
  Menu(
    id: 'menu2',
    nama: 'Es Teh Susu',
    kategori: 'Es Teh Susu',
    harga: 7000,
    ketersediaan: true,
    resep: [
      ResepItem(bahanId: 'bahan1', namaBahan: 'Teh', jumlahPerGelas: 5),
      ResepItem(bahanId: 'bahan3', namaBahan: 'Susu', jumlahPerGelas: 30),
      ResepItem(bahanId: 'bahan4', namaBahan: 'Gelas', jumlahPerGelas: 1),
    ],
  ),
  Menu(
    id: 'menu3',
    nama: 'Es Teh Lemon',
    kategori: 'Es Teh Lemon',
    harga: 8000,
    ketersediaan: true,
    resep: [
      ResepItem(bahanId: 'bahan1', namaBahan: 'Teh', jumlahPerGelas: 5),
      ResepItem(bahanId: 'bahan2', namaBahan: 'Gula', jumlahPerGelas: 10),
      ResepItem(bahanId: 'bahan4', namaBahan: 'Gelas', jumlahPerGelas: 1),
    ],
  ),
  Menu(
    id: 'menu4',
    nama: 'Es Teh Tarik',
    kategori: 'Es Teh Tarik',
    harga: 8000,
    ketersediaan: false,
  ),
];

/// Bahan awal. Stok gula sengaja di bawah minimum agar status Menipis
/// dan penolakan stok tidak cukup mudah didemokan.
const List<Bahan> bahanAwal = [
  Bahan(
    id: 'bahan1',
    nama: 'Teh',
    satuan: 'gram',
    stok: 110,
    stokMinimum: 100,
    hargaBeli: 25000,
    isiKemasan: 500,
  ),
  Bahan(
    id: 'bahan2',
    nama: 'Gula',
    satuan: 'gram',
    stok: 110,
    stokMinimum: 200,
    hargaBeli: 15000,
    isiKemasan: 1000,
  ),
  Bahan(
    id: 'bahan3',
    nama: 'Susu',
    satuan: 'ml',
    stok: 500,
    stokMinimum: 100,
    hargaBeli: 18000,
    isiKemasan: 1000,
  ),
  Bahan(
    id: 'bahan4',
    nama: 'Gelas',
    satuan: 'pcs',
    stok: 200,
    stokMinimum: 50,
    hargaBeli: 15000,
    isiKemasan: 50,
  ),
];

// ===== Fungsi bantu tampilan =====

/// Format rupiah sederhana: 12500 → "Rp 12.500"
String formatRupiah(int nilai) {
  final negatif = nilai < 0;
  final str = nilai.abs().toString();
  var hasil = '';
  for (var i = 0; i < str.length; i++) {
    if (i > 0 && (str.length - i) % 3 == 0) hasil += '.';
    hasil += str[i];
  }
  return 'Rp ${negatif ? '-' : ''}$hasil';
}

/// Harga per satuan dengan 2 angka desimal bila perlu: 50 → "Rp 50",
/// 14.074 → "Rp 14,07" (harga rata-rata tertimbang jarang bulat).
String formatHargaSatuan(double nilai) {
  final bulat = nilai.roundToDouble();
  if ((nilai - bulat).abs() < 0.005) return formatRupiah(bulat.toInt());
  final bagian = nilai.toStringAsFixed(2).split('.');
  return '${formatRupiah(int.parse(bagian[0]))},${bagian[1]}';
}

/// Format angka desimal tanpa nol di belakang koma (110.0 → "110")
String formatJumlah(double nilai) {
  if (nilai == nilai.roundToDouble()) return nilai.toStringAsFixed(0);
  return nilai.toStringAsFixed(1);
}

/// Takaran satu baris resep beserta satuannya: "5 gram per gelas".
/// Satuan diambil dari data bahan (collection `bahan`), bukan disalin ke resep,
/// jadi bila satuan bahan diubah, halaman Resep ikut berubah.
/// Bahan yang tidak ditemukan tetap tampil tanpa satuan: "5 per gelas".
String teksTakaranResep(ResepItem resep, List<Bahan> daftarBahan) {
  final jumlah = formatJumlah(resep.jumlahPerGelas);
  final bahan = _cariBahan(daftarBahan, resep.bahanId);
  final satuan = bahan?.satuan.trim() ?? '';
  return satuan.isEmpty ? '$jumlah per gelas' : '$jumlah $satuan per gelas';
}

/// Status stok: 'Aman', 'Menipis', atau 'Habis'
String statusStok(Bahan bahan) {
  if (bahan.stok <= 0) return 'Habis';
  if (bahan.stok <= bahan.stokMinimum) return 'Menipis';
  return 'Aman';
}

// ===== Logika inti (murni, tanpa Firebase) =====

Bahan? _cariBahan(List<Bahan> daftar, String id) {
  for (final b in daftar) {
    if (b.id == id) return b;
  }
  return null;
}

/// Cari bahan berdasarkan id; null bila id kosong atau tidak ditemukan.
Bahan? cariBahanById(List<Bahan> daftar, String? id) =>
    id == null ? null : _cariBahan(daftar, id);

Menu? cariMenu(List<Menu> daftar, String id) {
  for (final m in daftar) {
    if (m.id == id) return m;
  }
  return null;
}

/// B2 — biaya bahan satu gelas = Σ (jumlah per gelas × biaya per satuan).
int biayaBahanMenu(Menu menu, List<Bahan> daftarBahan) {
  double biaya = 0;
  for (final r in menu.resep) {
    final bahan = _cariBahan(daftarBahan, r.bahanId);
    if (bahan == null) continue;
    biaya += bahan.biayaPerSatuan * r.jumlahPerGelas;
  }
  return biaya.round();
}

/// Kebutuhan tiap bahan untuk seluruh keranjang: bahanId → jumlah.
Map<String, double> kebutuhanBahanKeranjang(
  Map<String, int> keranjang,
  List<Menu> daftarMenu,
) {
  final hasil = <String, double>{};
  for (final entry in keranjang.entries) {
    if (entry.value <= 0) continue;
    final menu = cariMenu(daftarMenu, entry.key);
    if (menu == null) continue;
    for (final r in menu.resep) {
      hasil[r.bahanId] =
          (hasil[r.bahanId] ?? 0) + r.jumlahPerGelas * entry.value;
    }
  }
  return hasil;
}

/// B3 — null bila stok cukup; pesan kekurangan bila tidak.
String? cekKecukupanStok(
  Map<String, int> keranjang,
  List<Menu> daftarMenu,
  List<Bahan> daftarBahan,
) {
  final kebutuhan = kebutuhanBahanKeranjang(keranjang, daftarMenu);
  for (final butuh in kebutuhan.entries) {
    final bahan = _cariBahan(daftarBahan, butuh.key);
    if (bahan == null) continue;
    if (bahan.stok < butuh.value) {
      final kurang = butuh.value - bahan.stok;
      return 'Stok bahan tidak cukup — ${bahan.nama} kurang '
          '${formatJumlah(kurang)} ${bahan.satuan}';
    }
  }
  return null;
}

/// Rencana penulisan satu penjualan: data penjualan + stok baru tiap bahan.
/// Dipakai oleh LayananFirestore (di dalam transaction) dan LayananMemori.
class RencanaPenjualan {
  final Penjualan penjualan;

  /// bahanId → stok setelah dikurangi resep (B1)
  final Map<String, double> stokBaru;

  const RencanaPenjualan(this.penjualan, this.stokBaru);
}

/// Hasil penyusunan: berisi rencana bila valid, atau pesan penolakan.
class HasilSusun {
  final RencanaPenjualan? rencana;
  final String? pesanGagal;

  const HasilSusun.berhasil(RencanaPenjualan this.rencana) : pesanGagal = null;
  const HasilSusun.gagal(String this.pesanGagal) : rencana = null;
}

/// B1 + B2 + B3 — susun penjualan dari keranjang tanpa mengubah data apa pun.
HasilSusun susunPenjualan({
  required Map<String, int> keranjang,
  required Map<String, String> gula,
  required List<Menu> daftarMenu,
  required List<Bahan> daftarBahan,
  required String idPengguna,
  DateTime? tanggal,
  String metodeBayar = metodeTunai,
}) {
  final terpilih = keranjang.entries.where((e) => e.value > 0).toList();
  if (terpilih.isEmpty) {
    return const HasilSusun.gagal('Lengkapi data — pilih minimal 1 menu');
  }

  // Tahap A3 — menu tanpa resep ditolak, walau tombolnya sudah dimatikan
  for (final e in terpilih) {
    final menu = cariMenu(daftarMenu, e.key);
    if (menu != null && !menu.punyaResep) {
      return HasilSusun.gagal(
        '${menu.nama} belum punya resep — isi resep dulu sebelum dijual.',
      );
    }
  }

  // B3 — validasi dulu sebelum menyusun perubahan
  final kekurangan = cekKecukupanStok(keranjang, daftarMenu, daftarBahan);
  if (kekurangan != null) return HasilSusun.gagal(kekurangan);

  // B2 — baris penjualan beserta biaya bahan
  final items = <PenjualanItem>[];
  var total = 0;
  for (final e in terpilih) {
    final menu = cariMenu(daftarMenu, e.key);
    if (menu == null) continue;
    final subtotal = menu.harga * e.value;
    items.add(
      PenjualanItem(
        menuId: menu.id,
        namaMenu: menu.nama,
        jumlah: e.value,
        tingkatGula: gula[menu.id] ?? 'Normal',
        subtotal: subtotal,
        biayaBahan: biayaBahanMenu(menu, daftarBahan) * e.value,
      ),
    );
    total += subtotal;
  }
  if (items.isEmpty) {
    return const HasilSusun.gagal('Lengkapi data — menu tidak ditemukan');
  }

  // B1 — stok baru tiap bahan sesuai resep
  final stokBaru = <String, double>{};
  kebutuhanBahanKeranjang(keranjang, daftarMenu).forEach((bahanId, butuh) {
    final bahan = _cariBahan(daftarBahan, bahanId);
    if (bahan == null) return;
    final sisa = bahan.stok - butuh;
    stokBaru[bahanId] = sisa < 0 ? 0 : sisa;
  });

  return HasilSusun.berhasil(
    RencanaPenjualan(
      Penjualan(
        idPengguna: idPengguna,
        tanggal: tanggal ?? DateTime.now(),
        items: items,
        total: total,
        metodeBayar: metodeBayar,
      ),
      stokBaru,
    ),
  );
}

/// Tahap A2 — total penjualan per metode bayar, untuk Laporan.
/// Selalu berisi Tunai dan QRIS (0 bila belum ada).
Map<String, int> totalPerMetodeBayar(List<Penjualan> daftar) {
  final hasil = {for (final m in daftarMetodeBayar) m: 0};
  for (final p in daftar) {
    hasil[p.metodeBayar] = (hasil[p.metodeBayar] ?? 0) + p.total;
  }
  return hasil;
}

/// Tahap A3 — label status menu di halaman Menu dan Penjualan.
/// Resep kosong didahulukan: masalahnya data belum lengkap, bukan bahan habis.
const String labelResepBelumDiisi = 'Resep belum diisi';

String labelStatusMenu(Menu menu) {
  if (!menu.punyaResep) return labelResepBelumDiisi;
  if (!menu.ketersediaan) return 'Habis';
  return 'Tersedia';
}

/// Validasi nama menu baru (dipakai form & layanan).
String? validasiNamaMenu(String? value, List<Menu> daftarMenu) {
  final nama = value?.trim() ?? '';
  if (nama.isEmpty) return 'Nama menu tidak boleh kosong';
  if (nama.length < 3) return 'Nama menu minimal 3 karakter';
  final sudahAda = daftarMenu.any(
    (m) => m.nama.toLowerCase() == nama.toLowerCase(),
  );
  if (sudahAda) return 'Nama menu sudah ada, gunakan nama lain';
  return null;
}

// ===== Minggu 11: ubah & hapus penjualan =====

/// Aturan bisnis ubah/hapus: hanya pemilik dan hanya status Tercatat.
/// Mengembalikan null bila boleh, atau pesan penolakan bila tidak.
String? alasanTidakBoleh({
  required Penjualan penjualan,
  required String uidAktif,
  required String aksi,
}) {
  if (penjualan.idPengguna != uidAktif) {
    return 'Penjualan ini bukan milik Anda, tidak bisa $aksi.';
  }
  if (!penjualan.bisaDiubah) {
    return 'Penjualan berstatus ${penjualan.status} tidak bisa $aksi.';
  }
  return null;
}

/// Daftar bahan dengan stok ditambah [kembali] (bahanId → jumlah).
List<Bahan> stokDikembalikan(
  List<Bahan> daftarBahan,
  Map<String, double> kembali,
) => [for (final b in daftarBahan) b.denganStok(b.stok + (kembali[b.id] ?? 0))];

/// Hapus/batalkan penjualan: stok baru tiap bahan setelah resep dikembalikan.
Map<String, double> stokSetelahBatal(
  Penjualan lama,
  List<Menu> daftarMenu,
  List<Bahan> daftarBahan,
) {
  final kembali = kebutuhanBahanKeranjang(lama.keranjang, daftarMenu);
  return {
    for (final b in stokDikembalikan(daftarBahan, kembali))
      if (kembali.containsKey(b.id)) b.id: b.stok,
  };
}

/// Ubah penjualan. Seperti cek bentrok yang mengecualikan dokumen sendiri:
/// stok yang dipakai penjualan lama DIKEMBALIKAN dulu, baru keranjang baru
/// diperiksa. Tanpa langkah ini, mengubah 2 gelas menjadi 2 gelas pun bisa
/// ditolak karena stoknya dianggap terpakai dua kali.
HasilSusun susunUbahPenjualan({
  required Penjualan lama,
  required Map<String, int> keranjang,
  required Map<String, String> gula,
  required List<Menu> daftarMenu,
  required List<Bahan> daftarBahan,
  String? metodeBayar,
}) {
  final kembali = kebutuhanBahanKeranjang(lama.keranjang, daftarMenu);
  final bahanEfektif = stokDikembalikan(daftarBahan, kembali);

  final hasil = susunPenjualan(
    keranjang: keranjang,
    gula: gula,
    daftarMenu: daftarMenu,
    daftarBahan: bahanEfektif,
    idPengguna: lama.idPengguna,
    tanggal: lama.tanggal,
  );
  final rencana = hasil.rencana;
  if (rencana == null) return hasil;

  // Bahan yang hanya dipakai penjualan lama tetap harus dikembalikan.
  final stokBaru = Map<String, double>.of(rencana.stokBaru);
  for (final b in bahanEfektif) {
    if (kembali.containsKey(b.id)) stokBaru.putIfAbsent(b.id, () => b.stok);
  }
  final penjualanBaru = Penjualan(
    id: lama.id,
    idPengguna: lama.idPengguna,
    tanggal: lama.tanggal,
    items: rencana.penjualan.items,
    total: rencana.penjualan.total,
    status: lama.status,
    diubahPada: DateTime.now(),
    // Tidak diisi = metode bayar lama dipertahankan
    metodeBayar: metodeBayar ?? lama.metodeBayar,
  );
  return HasilSusun.berhasil(RencanaPenjualan(penjualanBaru, stokBaru));
}

// ===== Tahap C: Catat Pembelian (bahan masuk) =====

/// Hasil hitung satu pembelian, sebelum disimpan.
class HasilHitungPembelian {
  final double stokLama;
  final double stokBaru;
  final double hargaRataLama;
  final double hargaRataBaru;

  const HasilHitungPembelian({
    required this.stokLama,
    required this.stokBaru,
    required this.hargaRataLama,
    required this.hargaRataBaru,
  });
}

/// Rumus harga rata-rata tertimbang (Bab II):
///
///   harga baru = (stok lama × harga lama + harga pembelian) ÷ (stok lama + jumlah beli)
///
/// - harga lama      : harga rata-rata per satuan sebelum pembelian
/// - harga pembelian : harga TOTAL yang dibayar untuk pembelian ini
/// - jumlah beli     : dalam satuan dasar (gram / ml / pcs)
/// Stok minus dianggap 0 supaya harga tidak ikut terdistorsi.
HasilHitungPembelian hitungPembelian({
  required Bahan bahan,
  required double jumlahBeli,
  required int hargaTotal,
}) {
  final stokLama = bahan.stok < 0 ? 0.0 : bahan.stok;
  final hargaLama = bahan.biayaPerSatuan;
  final stokBaru = stokLama + jumlahBeli;
  final hargaBaru = (stokLama * hargaLama + hargaTotal) / stokBaru;
  return HasilHitungPembelian(
    stokLama: stokLama,
    stokBaru: stokBaru,
    hargaRataLama: hargaLama,
    hargaRataBaru: hargaBaru,
  );
}

/// Validasi isian form pembelian. null = valid.
String? validasiPembelian({
  required double? jumlahBeli,
  required int? hargaTotal,
}) {
  if (jumlahBeli == null || jumlahBeli <= 0) {
    return 'Jumlah beli harus lebih dari 0';
  }
  if (hargaTotal == null || hargaTotal <= 0) {
    return 'Harga total harus lebih dari 0';
  }
  return null;
}

/// Pembelian — collection `pembelian`, satu dokumen per bahan masuk.
/// Menyimpan angka sebelum & sesudah supaya hitungan bisa diperiksa ulang.
class Pembelian {
  final String id;
  final String idPengguna;
  final String idBahan;
  final String namaBahan;
  final String satuan;
  final double jumlah;
  final int hargaTotal;
  final double stokLama;
  final double stokBaru;
  final double hargaRataLama;
  final double hargaRataBaru;
  final DateTime tanggal;

  const Pembelian({
    this.id = '',
    required this.idPengguna,
    required this.idBahan,
    required this.namaBahan,
    required this.satuan,
    required this.jumlah,
    required this.hargaTotal,
    required this.stokLama,
    required this.stokBaru,
    required this.hargaRataLama,
    required this.hargaRataBaru,
    required this.tanggal,
  });

  Map<String, dynamic> toMap() => {
    'id_pembelian': id,
    'id_pengguna': idPengguna,
    'id_bahan': idBahan,
    'nama_bahan': namaBahan,
    'satuan': satuan,
    'jumlah': jumlah,
    'harga_total': hargaTotal,
    'stok_lama': stokLama,
    'stok_baru': stokBaru,
    'harga_rata_lama': hargaRataLama,
    'harga_rata_baru': hargaRataBaru,
  };
}

// ===== Minggu 15: Multi-role — Permintaan bahan (karyawan → pemilik) =====

const String statusMenunggu = 'Menunggu';
const String statusDisetujui = 'Disetujui';
const String statusDitolak = 'Ditolak';

/// Permintaan — collection `permintaan`. Karyawan mengajukan bahan yang perlu
/// dibeli; pemilik menyetujui atau menolak dengan alasan.
class Permintaan {
  final String id;
  final String idPengguna;
  final String namaPengaju;
  final String idBahan;
  final String namaBahan;
  final String satuan;
  final double jumlah;
  final String catatan;
  final String status;
  final String alasan;
  final DateTime dibuatPada;
  final DateTime? diputusPada;

  const Permintaan({
    this.id = '',
    required this.idPengguna,
    required this.namaPengaju,
    required this.idBahan,
    required this.namaBahan,
    required this.satuan,
    required this.jumlah,
    this.catatan = '',
    this.status = statusMenunggu,
    this.alasan = '',
    required this.dibuatPada,
    this.diputusPada,
  });

  bool get menunggu => status == statusMenunggu;

  Permintaan diputus({
    required bool setuju,
    String alasan = '',
    DateTime? pada,
  }) => Permintaan(
    id: id,
    idPengguna: idPengguna,
    namaPengaju: namaPengaju,
    idBahan: idBahan,
    namaBahan: namaBahan,
    satuan: satuan,
    jumlah: jumlah,
    catatan: catatan,
    status: setuju ? statusDisetujui : statusDitolak,
    alasan: alasan.trim(),
    dibuatPada: dibuatPada,
    diputusPada: pada ?? DateTime.now(),
  );

  Map<String, dynamic> toMap() => {
    'id_permintaan': id,
    'id_pengguna': idPengguna,
    'nama_pengaju': namaPengaju,
    'id_bahan': idBahan,
    'nama_bahan': namaBahan,
    'satuan': satuan,
    'jumlah': jumlah,
    'catatan': catatan,
    'status': status,
    'alasan': alasan,
  };

  factory Permintaan.fromMap(
    String id,
    Map<String, dynamic> d, {
    required DateTime dibuatPada,
    DateTime? diputusPada,
  }) => Permintaan(
    id: id,
    idPengguna: (d['id_pengguna'] as String?) ?? '',
    namaPengaju: (d['nama_pengaju'] as String?) ?? '',
    idBahan: (d['id_bahan'] as String?) ?? '',
    namaBahan: (d['nama_bahan'] as String?) ?? '',
    satuan: (d['satuan'] as String?) ?? '',
    jumlah: _keDouble(d['jumlah']),
    catatan: (d['catatan'] as String?) ?? '',
    status: (d['status'] as String?) ?? statusMenunggu,
    alasan: (d['alasan'] as String?) ?? '',
    dibuatPada: dibuatPada,
    diputusPada: diputusPada,
  );
}

/// Validasi pengajuan permintaan. null = valid.
String? validasiPermintaan({
  required String? idBahan,
  required double? jumlah,
}) {
  if (idBahan == null || idBahan.isEmpty) return 'Pilih bahan dulu';
  if (jumlah == null || jumlah <= 0) return 'Jumlah harus lebih dari 0';
  return null;
}

/// Penolakan wajib beralasan supaya karyawan tahu apa yang harus diperbaiki.
const int panjangMinAlasan = 5;
String? validasiAlasanTolak(String? alasan) {
  if ((alasan ?? '').trim().length < panjangMinAlasan) {
    return 'Alasan penolakan minimal $panjangMinAlasan karakter';
  }
  return null;
}

// ===== Minggu 15: Dashboard Bisnis (fungsi murni) =====

class MetrikBisnis {
  final int penjualanHariIni;
  final int labaKotorHariIni;
  final int transaksiHariIni;
  final int gelasHariIni;
  final int bahanPerluBelanja;
  final int permintaanMenunggu;

  /// Disetujui ÷ (Disetujui + Ditolak) × 100; null bila belum ada keputusan.
  final double? tingkatPersetujuan;

  /// 7 hari terakhir, urut terbesar.
  final List<MapEntry<String, int>> menuTerlaris;
  final List<MapEntry<String, int>> penjualanPerKasir;

  const MetrikBisnis({
    required this.penjualanHariIni,
    required this.labaKotorHariIni,
    required this.transaksiHariIni,
    required this.gelasHariIni,
    required this.bahanPerluBelanja,
    required this.permintaanMenunggu,
    required this.tingkatPersetujuan,
    required this.menuTerlaris,
    required this.penjualanPerKasir,
  });
}

bool _hariSama(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// Hitung KPI dashboard pemilik dari data yang sudah dilanggan.
/// [namaPengguna]: uid → nama, untuk ranking penjualan per kasir.
MetrikBisnis hitungMetrikBisnis({
  required List<Penjualan> penjualan,
  required List<Bahan> bahan,
  required List<Permintaan> permintaan,
  Map<String, String> namaPengguna = const {},
  DateTime? sekarang,
}) {
  final kini = sekarang ?? DateTime.now();
  final hariIni = penjualan.where((p) => _hariSama(p.tanggal, kini)).toList();
  final batas7Hari = DateTime(
    kini.year,
    kini.month,
    kini.day,
  ).subtract(const Duration(days: 6));
  final pekanIni = penjualan
      .where((p) => !p.tanggal.isBefore(batas7Hari))
      .toList();

  final perMenu = <String, int>{};
  final perKasir = <String, int>{};
  for (final p in pekanIni) {
    for (final i in p.items) {
      perMenu[i.namaMenu] = (perMenu[i.namaMenu] ?? 0) + i.jumlah;
    }
    final nama = namaPengguna[p.idPengguna] ?? 'Tanpa nama';
    perKasir[nama] = (perKasir[nama] ?? 0) + p.total;
  }
  List<MapEntry<String, int>> urut(Map<String, int> m) =>
      m.entries.toList()..sort((a, b) => b.value.compareTo(a.value));

  final disetujui = permintaan.where((r) => r.status == statusDisetujui).length;
  final ditolak = permintaan.where((r) => r.status == statusDitolak).length;

  return MetrikBisnis(
    penjualanHariIni: hariIni.fold(0, (s, p) => s + p.total),
    labaKotorHariIni: hariIni.fold(0, (s, p) => s + p.labaKotor),
    transaksiHariIni: hariIni.length,
    gelasHariIni: hariIni.fold(
      0,
      (s, p) => s + p.items.fold(0, (t, i) => t + i.jumlah),
    ),
    bahanPerluBelanja: bahan.where((b) => statusStok(b) != 'Aman').length,
    permintaanMenunggu: permintaan.where((r) => r.menunggu).length,
    tingkatPersetujuan: disetujui + ditolak == 0
        ? null
        : disetujui * 100 / (disetujui + ditolak),
    menuTerlaris: urut(perMenu),
    penjualanPerKasir: urut(perKasir),
  );
}
