import 'dart:async';

import '../data/data_simulasi.dart';
import 'layanan_es_teh.dart';

/// Implementasi di memori — dipakai widget test dan unit test supaya tidak
/// membutuhkan koneksi internet atau Firebase asli.
class LayananMemori implements LayananEsTeh {
  /// uid pengguna yang dianggap sedang login. Bisa diganti untuk menguji
  /// isolasi data antar-akun.
  String uidAktif;

  /// Minggu 14 — simulasi koneksi gagal untuk pengujian:
  /// gagalMuat  : stream langsung mengirim error (seperti offline / ditolak)
  /// gagalTulis : simpan/ubah/hapus/tambah ditolak dengan pesan tidak terhubung
  bool gagalMuat;
  bool gagalTulis;

  /// Simulasi "data sudah sampai server, tetapi balasannya hilang":
  /// data tersimpan, namun pemanggil menerima pesan batas waktu.
  bool balasanHilang;

  /// id percobaan simpan yang sudah tercatat (meniru dokumen ber-id tetap).
  final Set<String> _idTercatat = {};

  final Map<String, Pengguna> _pengguna = {};
  final List<Menu> _menu;
  final List<Bahan> _bahan;
  final List<Penjualan> _penjualan = [];
  final List<Pembelian> _pembelian = [];
  final List<Permintaan> _permintaan = [];
  final _berubah = StreamController<void>.broadcast();
  int _nomor = 0;

  LayananMemori({
    this.uidAktif = 'uji-1',
    this.gagalMuat = false,
    this.gagalTulis = false,
    this.balasanHilang = false,
    List<Menu> menu = menuAwal,
    List<Bahan> bahan = bahanAwal,
    // Minggu 15: profil pengguna awal. Bawaan pemilik supaya tes lama
    // (yang memakai semua tab) tetap berjalan.
    bool profilAwal = true,
    String peran = peranPemilik,
    String nama = 'Penguji',
  }) : _menu = List.of(menu),
       _bahan = List.of(bahan) {
    if (profilAwal) tambahPengguna(uidAktif, nama: nama, peran: peran);
  }

  /// Khusus tes: daftarkan pengguna lain (mis. karyawan).
  void tambahPengguna(
    String uid, {
    required String nama,
    required String peran,
  }) {
    _pengguna[uid] = Pengguna(
      idPengguna: uid,
      namaLengkap: nama,
      email: '$uid@esteh.id',
      peran: peran,
    );
    _beriTahu();
  }

  /// Khusus tes: berpindah akun (seperti keluar lalu masuk dengan akun lain).
  void masukSebagai(String uid) {
    uidAktif = uid;
    _beriTahu();
  }

  List<Permintaan> get semuaPermintaanSaatIni => List.unmodifiable(_permintaan);

  bool get _sayaPemilik => _pengguna[uidAktif]?.isPemilik ?? false;

  List<Permintaan> _urutPermintaan(Iterable<Permintaan> d) =>
      d.toList()..sort((a, b) {
        if (a.menunggu != b.menunggu) return a.menunggu ? -1 : 1;
        return b.dibuatPada.compareTo(a.dibuatPada);
      });

  // Akses langsung untuk pemeriksaan di tes
  List<Menu> get menuSaatIni => List.unmodifiable(_menu);
  List<Bahan> get bahanSaatIni => List.unmodifiable(_bahan);
  List<Penjualan> get semuaPenjualan => List.unmodifiable(_penjualan);
  List<Pembelian> get semuaPembelian => List.unmodifiable(_pembelian);

  void _beriTahu() => _berubah.add(null);

  /// Ubah simulasi gagal di tengah tes (mis. "koneksi pulih").
  void aturSimulasiGagal({
    bool? gagalMuat,
    bool? gagalTulis,
    bool? balasanHilang,
  }) {
    if (gagalMuat != null) this.gagalMuat = gagalMuat;
    if (gagalTulis != null) this.gagalTulis = gagalTulis;
    if (balasanHilang != null) this.balasanHilang = balasanHilang;
  }

  static const _gagalTulis = HasilSimpan(false, pesanTidakTerhubung);

  /// Stream yang langsung memberi nilai saat ini, lalu nilai baru tiap ada perubahan.
  Stream<T> _pantau<T>(T Function() ambil, {bool bisaGagal = true}) async* {
    if (gagalMuat && bisaGagal) throw StateError(pesanTidakTerhubung);
    yield ambil();
    await for (final _ in _berubah.stream) {
      yield ambil();
    }
  }

  @override
  /// Profil dianggap sudah termuat bersama sesi login, jadi simulasi
  /// gagalMuat hanya berlaku untuk data usaha (menu, bahan, penjualan, ...).
  Stream<Pengguna?> streamPenggunaSaya() =>
      _pantau(() => _pengguna[uidAktif], bisaGagal: false);

  @override
  Stream<List<Menu>> streamMenu() =>
      _pantau(() => List<Menu>.unmodifiable(_menu));

  @override
  Stream<List<Bahan>> streamBahan() =>
      _pantau(() => List<Bahan>.unmodifiable(_bahan));

  @override
  Stream<List<Penjualan>> streamPenjualanSaya() => _pantau(() {
    final milikSaya = _penjualan.where((p) => p.idPengguna == uidAktif).toList()
      ..sort((a, b) => b.tanggal.compareTo(a.tanggal));
    return List<Penjualan>.unmodifiable(milikSaya);
  });

  @override
  Future<void> simpanPenggunaSaatLogin({
    required String uid,
    required String email,
    String? namaLengkap,
  }) async {
    final nama = (namaLengkap ?? '').trim();
    if (_pengguna.containsKey(uid) && nama.isEmpty) return;
    _pengguna[uid] = Pengguna(
      idPengguna: uid,
      namaLengkap: nama.isNotEmpty ? nama : email.split('@').first,
      email: email,
      peran: peranKaryawan,
    );
    _beriTahu();
  }

  @override
  Future<void> isiDataAwalJikaKosong() async {}

  @override
  Future<void> siapkanSesi() async {}

  @override
  Future<void> tambahMenu({
    required String nama,
    required String kategori,
    required int harga,
    required bool ketersediaan,
  }) async {
    if (gagalTulis) throw StateError(pesanTidakTerhubung);
    final pesan = validasiNamaMenu(nama, _menu);
    if (pesan != null) throw NamaMenuDuplikatException(pesan);
    _menu.insert(
      0,
      Menu(
        id: 'menu-${DateTime.now().microsecondsSinceEpoch}',
        nama: nama.trim(),
        kategori: kategori,
        harga: harga,
        ketersediaan: ketersediaan,
        dibuatPada: DateTime.now(),
      ),
    );
    _beriTahu();
  }

  @override
  Future<HasilSimpan> simpanPenjualan({
    required Map<String, int> keranjang,
    required Map<String, String> gula,
    required List<Menu> daftarMenu,
    String metodeBayar = metodeTunai,
    String? idPenjualan,
  }) async {
    if (gagalTulis) return _gagalTulis;
    if (idPenjualan != null && _idTercatat.contains(idPenjualan)) {
      return const HasilSimpan(true, 'Penjualan sudah tersimpan sebelumnya.');
    }
    final hasil = susunPenjualan(
      keranjang: keranjang,
      gula: gula,
      daftarMenu: daftarMenu,
      daftarBahan: _bahan,
      idPengguna: uidAktif,
      metodeBayar: metodeBayar,
    );
    final rencana = hasil.rencana;
    if (rencana == null) return HasilSimpan(false, hasil.pesanGagal!);

    for (var i = 0; i < _bahan.length; i++) {
      final baru = rencana.stokBaru[_bahan[i].id];
      if (baru != null) _bahan[i] = _bahan[i].denganStok(baru);
    }
    _penjualan.add(rencana.penjualan.salin(id: 'jual-${++_nomor}'));
    if (idPenjualan != null) _idTercatat.add(idPenjualan);
    _beriTahu();
    if (balasanHilang) return const HasilSimpan(false, pesanBatasWaktu);
    return HasilSimpan(
      true,
      'Penjualan tersimpan — Total ${formatRupiah(rencana.penjualan.total)}',
    );
  }

  /// Khusus tes: mengganti status penjualan (di aplikasi asli lewat Console).
  void aturStatusPenjualan(String idPenjualan, String status) {
    final i = _penjualan.indexWhere((p) => p.id == idPenjualan);
    if (i < 0) return;
    _penjualan[i] = _penjualan[i].salin(status: status);
    _beriTahu();
  }

  void _terapkanStok(Map<String, double> stokBaru) {
    for (var i = 0; i < _bahan.length; i++) {
      final baru = stokBaru[_bahan[i].id];
      if (baru != null) _bahan[i] = _bahan[i].denganStok(baru);
    }
  }

  @override
  Future<HasilSimpan> ubahPenjualan({
    required String idPenjualan,
    required Map<String, int> keranjang,
    required Map<String, String> gula,
    required List<Menu> daftarMenu,
    String? metodeBayar,
  }) async {
    if (gagalTulis) return _gagalTulis;
    final i = _penjualan.indexWhere((p) => p.id == idPenjualan);
    if (i < 0) return const HasilSimpan(false, 'Penjualan tidak ditemukan.');
    final lama = _penjualan[i];
    final alasan = alasanTidakBoleh(
      penjualan: lama,
      uidAktif: uidAktif,
      aksi: 'diubah',
    );
    if (alasan != null) return HasilSimpan(false, alasan);

    final hasil = susunUbahPenjualan(
      lama: lama,
      keranjang: keranjang,
      gula: gula,
      daftarMenu: daftarMenu,
      daftarBahan: _bahan,
      metodeBayar: metodeBayar,
    );
    final rencana = hasil.rencana;
    if (rencana == null) return HasilSimpan(false, hasil.pesanGagal!);

    _terapkanStok(rencana.stokBaru);
    _penjualan[i] = rencana.penjualan;
    _beriTahu();
    return HasilSimpan(
      true,
      'Perubahan tersimpan — Total ${formatRupiah(rencana.penjualan.total)}',
    );
  }

  @override
  Future<HasilSimpan> hapusPenjualan({
    required String idPenjualan,
    required List<Menu> daftarMenu,
  }) async {
    if (gagalTulis) return _gagalTulis;
    final i = _penjualan.indexWhere((p) => p.id == idPenjualan);
    if (i < 0) return const HasilSimpan(false, 'Penjualan tidak ditemukan.');
    final lama = _penjualan[i];
    final alasan = alasanTidakBoleh(
      penjualan: lama,
      uidAktif: uidAktif,
      aksi: 'dihapus',
    );
    if (alasan != null) return HasilSimpan(false, alasan);

    _terapkanStok(stokSetelahBatal(lama, daftarMenu, _bahan));
    _penjualan.removeAt(i);
    _beriTahu();
    return const HasilSimpan(
      true,
      'Penjualan dihapus — stok bahan dikembalikan',
    );
  }

  @override
  Future<HasilSimpan> catatPembelian({
    required String idBahan,
    required double jumlahBeli,
    required int hargaTotal,
    String? idPembelian,
  }) async {
    if (gagalTulis) return _gagalTulis;
    if (idPembelian != null && _idTercatat.contains(idPembelian)) {
      return const HasilSimpan(true, 'Pembelian sudah tersimpan sebelumnya.');
    }
    final salah = validasiPembelian(
      jumlahBeli: jumlahBeli,
      hargaTotal: hargaTotal,
    );
    if (salah != null) return HasilSimpan(false, salah);
    final i = _bahan.indexWhere((b) => b.id == idBahan);
    if (i < 0) return const HasilSimpan(false, 'Bahan tidak ditemukan.');
    final bahan = _bahan[i];
    final h = hitungPembelian(
      bahan: bahan,
      jumlahBeli: jumlahBeli,
      hargaTotal: hargaTotal,
    );

    _bahan[i] = bahan.setelahPembelian(h.stokBaru, h.hargaRataBaru);
    _pembelian.add(
      Pembelian(
        id: 'beli-${_pembelian.length + 1}',
        idPengguna: uidAktif,
        idBahan: bahan.id,
        namaBahan: bahan.nama,
        satuan: bahan.satuan,
        jumlah: jumlahBeli,
        hargaTotal: hargaTotal,
        stokLama: h.stokLama,
        stokBaru: h.stokBaru,
        hargaRataLama: h.hargaRataLama,
        hargaRataBaru: h.hargaRataBaru,
        tanggal: DateTime.now(),
      ),
    );
    if (idPembelian != null) _idTercatat.add(idPembelian);
    _beriTahu();
    if (balasanHilang) return const HasilSimpan(false, pesanBatasWaktu);
    return HasilSimpan(
      true,
      'Pembelian tersimpan — stok ${bahan.nama} ${formatJumlah(h.stokBaru)} ${bahan.satuan}',
    );
  }

  // ===== Minggu 15: Multi-role =====

  @override
  Stream<List<Penjualan>> streamSemuaPenjualan() => _pantau(
    () => List<Penjualan>.unmodifiable(
      _penjualan.toList()..sort((a, b) => b.tanggal.compareTo(a.tanggal)),
    ),
  );

  @override
  Stream<List<Pengguna>> streamSemuaPengguna() =>
      _pantau(() => List<Pengguna>.unmodifiable(_pengguna.values));

  @override
  Stream<List<Permintaan>> streamPermintaanSaya() => _pantau(
    () => _urutPermintaan(_permintaan.where((r) => r.idPengguna == uidAktif)),
  );

  @override
  Stream<List<Permintaan>> streamSemuaPermintaan() =>
      _pantau(() => _urutPermintaan(_permintaan));

  @override
  Future<HasilSimpan> ajukanPermintaan({
    required String idBahan,
    required double jumlah,
    String catatan = '',
  }) async {
    if (gagalTulis) return _gagalTulis;
    final salah = validasiPermintaan(idBahan: idBahan, jumlah: jumlah);
    if (salah != null) return HasilSimpan(false, salah);
    final bahan = cariBahanById(_bahan, idBahan);
    if (bahan == null) {
      return const HasilSimpan(false, 'Bahan tidak ditemukan.');
    }
    _permintaan.add(
      Permintaan(
        id: 'minta-${_permintaan.length + 1}',
        idPengguna: uidAktif,
        namaPengaju: _pengguna[uidAktif]?.namaLengkap ?? uidAktif,
        idBahan: bahan.id,
        namaBahan: bahan.nama,
        satuan: bahan.satuan,
        jumlah: jumlah,
        catatan: catatan.trim(),
        dibuatPada: DateTime.now(),
      ),
    );
    _beriTahu();
    return HasilSimpan(
      true,
      'Permintaan ${bahan.nama} ${formatJumlah(jumlah)} ${bahan.satuan} terkirim ke pemilik',
    );
  }

  @override
  Future<HasilSimpan> putuskanPermintaan({
    required String idPermintaan,
    required bool setuju,
    String alasan = '',
  }) async {
    if (gagalTulis) return _gagalTulis;
    // Meniru Rules: hanya pemilik yang boleh memutuskan
    if (!_sayaPemilik) {
      return const HasilSimpan(
        false,
        'Akses ditolak — hanya pemilik yang dapat memutuskan.',
      );
    }
    if (!setuju) {
      final salah = validasiAlasanTolak(alasan);
      if (salah != null) return HasilSimpan(false, salah);
    }
    final i = _permintaan.indexWhere((r) => r.id == idPermintaan);
    if (i < 0) return const HasilSimpan(false, 'Permintaan tidak ditemukan.');
    if (!_permintaan[i].menunggu) {
      return const HasilSimpan(false, 'Permintaan ini sudah diputuskan.');
    }
    _permintaan[i] = _permintaan[i].diputus(setuju: setuju, alasan: alasan);
    _beriTahu();
    return HasilSimpan(
      true,
      setuju ? 'Permintaan disetujui' : 'Permintaan ditolak',
    );
  }
}
