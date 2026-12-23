# Aplikasi Es Teh

Aplikasi penjualan dan persediaan bahan baku untuk UMKM es teh. Kasir mencatat penjualan,
stok bahan berkurang otomatis sesuai resep, karyawan mengajukan bahan yang perlu dibeli,
dan pemilik memantau laba serta memutuskan permintaan dari satu dashboard.

Mata Kuliah: Mobile and Web Application Development

## Aplikasi Online

**https://es-teh-23010550012.web.app** (Flutter Web di Firebase Hosting, bisa dibuka di HP dan laptop)

| Peran | Email | Password |
|---|---|---|
| Pemilik | `rina@esteh.id` | `esteh123` |
| Karyawan | `karyawan@esteh.id` | `esteh123` |

## Panduan Penggunaan

### Pemilik
1. **Menu** — lihat menu & resep (takaran + satuan), tambah menu baru. Tombol **Mulai Catat Penjualan** membuka kasir.
2. **Penjualan** — pilih jumlah, tingkat gula, dan cara bayar (Tunai/QRIS), lalu **Simpan**. Stok bahan langsung berkurang.
3. **Stok** — cari bahan, saring status Aman/Menipis/Habis, dan **Catat Pembelian** (stok bertambah, harga rata-rata tertimbang diperbarui).
4. **Laporan** — total penjualan semua kasir (Tunai/QRIS), laba kotor, menu terlaris, ubah/hapus penjualan sendiri.
5. **Bisnis** — dashboard KPI dan **Perlu Keputusan**: setujui atau tolak (wajib alasan) permintaan bahan dari karyawan.

### Karyawan
1. **Penjualan** — mencatat penjualan seperti pemilik.
2. **Stok** — melihat stok; bila ada yang menipis, tekan **Ajukan Permintaan Bahan**.
3. **Permintaan** — melihat status permintaan (Menunggu / Disetujui / Ditolak + alasan).

### Menjadikan akun sebagai Pemilik
Akun baru (tab **Daftar**) selalu menjadi **karyawan**. Pemilik ditetapkan secara sadar lewat
Firebase Console: **Firestore Database → users → dokumen akun → field `peran` → ubah menjadi `pemilik`**.
Dari aplikasi, peran tidak bisa diubah (dijaga Security Rules).

### Menjalankan & menerbitkan
```powershell
flutter pub get
flutter analyze
flutter test
flutter run -d chrome            # coba lokal
flutter build web --release      # build produksi
firebase deploy --only "hosting,firestore:rules"
```

## Identitas

- **Nama:** Aisha Lufita
- **NIM:** 23.01.55.0012
- **Kelas:** A1
- **Semester:** 7 (Ganjil 2026/2027)
- **Wireframe Figma:** [Wireframe Aplikasi Es Teh](https://www.figma.com/design/OIUH6K8uZkULTgP4ne7uVc/Wireframe-Aplikasi-Es-Teh-%E2%80%94-sesuai-referensi?node-id=0-1&t=BqVC1PR9g8v6TiHa-1)
- **Video presentasi UTS:** https://youtu.be/pa9LfBGsTgs

## Deskripsi

Aplikasi ini membantu UMKM es teh untuk:
- Mencatat penjualan (pilih menu, atur jumlah & tingkat gula)
- Melihat stok bahan baku dengan status Aman/Menipis/Habis
- Melihat laporan penjualan, laba kotor, dan menu terlaris
- Mengelola menu dan resep (bahan per gelas)
- Menyimpan seluruh data di Cloud Firestore secara real-time (Minggu 10)
- Menambah menu baru melalui form dengan validasi input
- Masuk, daftar, dan keluar dengan Firebase Authentication (Minggu 9)

## Screenshot Aplikasi

Seluruh screenshot diambil langsung dari aplikasi yang berjalan (Flutter Web, viewport
420×900), bukan mockup. Data yang tampil adalah data simulasi aplikasi.

### Halaman Utama (Minggu 6)

#### Halaman Menu dan Resep

Daftar menu beserta kategori, harga, dan status ketersediaan. Setiap kartu dapat diketuk
untuk membuka halaman resep.

![Halaman Menu dan Resep](screenshots/menu-dan-resep.png)

#### Halaman Penjualan

Pemilihan menu dengan pengatur jumlah, pilihan tingkat gula (Normal/Less/Extra), dan total
yang dihitung otomatis. Contoh: 2 Es Teh Manis + 1 Es Teh Susu = Rp 17.000.

![Halaman Penjualan](screenshots/penjualan.png)

#### Halaman Stok Bahan

Stok setiap bahan dengan batas minimum dan badge status: **Aman** (hijau) dan
**Menipis** (oranye). Gula berstatus Menipis karena stok 80 gram di bawah minimum 200 gram.

![Halaman Stok Bahan](screenshots/stok-bahan.png)

#### Halaman Laporan

Ringkasan total penjualan, laba kotor, jumlah gelas terjual, menu terlaris, dan rincian
penjualan per tanggal yang bisa dibuka.

![Halaman Laporan](screenshots/laporan.png)

#### Navigasi Push: Halaman Turunan Resep

Halaman turunan yang dibuka dengan `Navigator.push` saat kartu menu diketuk. Tombol
**Kembali** memanggil `Navigator.pop` untuk kembali ke daftar menu.

![Halaman Resep Menu](screenshots/resep-menu.png)

#### Keadaan Kosong

Saat data simulasi dikosongkan, setiap halaman menampilkan pesan keadaan kosong yang jelas
alih-alih daftar kosong tanpa keterangan.

![Keadaan Kosong Menu](screenshots/keadaan-kosong-menu.png)

![Keadaan Kosong Stok Bahan](screenshots/keadaan-kosong-stok.png)

### Form dan Validasi (Minggu 7)

#### 1. Form Tambah Menu

Halaman form dengan empat kolom input: Nama Menu, Kategori (dropdown),
Harga, dan Ketersediaan (switch).

![Form Tambah Menu](screenshots/form-tambah-menu.png)

#### 2. Validasi Input

Ketika tombol **Simpan Menu** ditekan dalam keadaan kosong, setiap kolom
menampilkan pesan kesalahan dan SnackBar merah "Periksa kembali data yang dimasukkan" muncul.

![Validasi Form](screenshots/validasi-form.png)

#### 3. Berhasil Menambah Menu

Setelah data valid disimpan, muncul SnackBar hijau
"Menu "Es Teh Melon" berhasil ditambahkan" dan menu baru langsung masuk ke daftar.

![Berhasil Menambah Menu](screenshots/berhasil-tambah-menu.png)

#### 4. Daftar Menu Setelah Menambah Data

Halaman daftar menu setelah penyimpanan. Menu **Es Teh Melon** (kategori Es Teh Spesial,
Rp 6.000, Tersedia) tampil bersama menu simulasi lainnya.

![Daftar Menu](screenshots/daftar-menu.png)

## Halaman Utama (Must)

| Halaman | File | Fungsi |
|---------|------|--------|
| Menu dan Resep | `lib/pages/menu_resep_page.dart` | Daftar menu, tombol Resep, tombol Tambah Menu |
| Penjualan | `lib/pages/penjualan_page.dart` | Pilih menu, atur jumlah & gula, total, Simpan |
| Stok Bahan | `lib/pages/stok_bahan_page.dart` | Daftar bahan, status stok, tombol Catat Pembelian |
| Laporan | `lib/pages/laporan_page.dart` | Periode, total penjualan, laba kotor, menu terlaris |

### Halaman Turunan

| Halaman | File | Cara Buka | Cara Kembali |
|---------|------|-----------|-------------|
| Resep Menu | `lib/pages/resep_page.dart` | `Navigator.push` dari Menu | `Navigator.pop` / tombol Kembali |
| Tambah Menu | `lib/pages/menu_form_page.dart` | `Navigator.push` dari Menu | `Navigator.pop` / tombol Batal |

## Form dan Validasi (Minggu 7)

Halaman **Tambah Menu** (`menu_form_page.dart`) mengimplementasikan:

- `Form` + `GlobalKey<FormState>` untuk validasi seluruh form
- 4 kolom input (3+ sesuai syarat):
  1. **Nama Menu** — `TextFormField` (validator: tidak kosong, min 3 karakter, tidak duplikat)
  2. **Kategori** — `DropdownButtonFormField` (validator: tidak boleh kosong)
  3. **Harga** — `TextFormField` dengan keyboard angka (validator: tidak kosong, angka valid, min Rp 1.000, maks Rp 1.000.000)
  4. **Ketersediaan** — `SwitchListTile` (tersedia/habis)
- `AutovalidateMode.onUserInteraction` — validasi muncul saat user mengetik
- `TextEditingController` dengan `dispose()` untuk mencegah memory leak
- Tombol **Simpan** memvalidasi form → SnackBar sukses (hijau) atau error (merah)
- Data valid disimpan ke `List<Menu> daftarMenu` di memori
- Daftar menu di-refresh via `await Navigator.push` + `setState()`

## Navigasi

- **Mobile (< 600px):** `NavigationBar` 4 item di bawah layar
- **Web (>= 600px):** `NavigationRail` di sisi kiri (sidebar)
- **Halaman turunan:** `Navigator.push` + `Navigator.pop`

## Firebase dan Login (Minggu 9)

Aplikasi terhubung ke project Firebase **es-teh-23010550012** (paket Spark, tanpa billing)
dengan penyedia **Email/Password**. Target platform: Chrome.

### Alur

```
main() → Firebase.initializeApp() → runApp
            ↓
     CekStatusLogin (authStateChanges + StreamBuilder)
       ├── menunggu      → indikator proses
       ├── belum masuk   → MasukPage (mode Masuk / Daftar)
       └── sudah masuk   → HalamanUtama (terlindungi, ada tombol Keluar)
```

- Satu halaman, dua mode: **Masuk** (email + password) dan **Daftar** (+ ulangi password).
- Validasi form: email wajib & format benar, password minimal 6 karakter, ulangi password harus sama.
- Tombol dinonaktifkan selama menunggu jawaban Firebase (`async/await` + `try/catch`).
- Setelah berhasil tidak ada `Navigator`: `CekStatusLogin` mengganti halaman otomatis.
- Sesi login disimpan Firebase sehingga **tetap masuk setelah refresh**, sampai menekan **Keluar**.
- Data penjualan/stok masih di memori (hilang saat refresh) — dipindah ke Firestore pada Minggu 10.

### Pesan Kesalahan

| Kode Firebase | Keadaan | Pesan |
|---|---|---|
| `invalid-credential` | Email tak terdaftar / password salah | Email atau password salah |
| `email-already-in-use` | Daftar dengan email terpakai | Email sudah terdaftar. Silakan masuk. |
| `weak-password` | Password terlalu pendek | Password terlalu lemah, minimal 6 karakter |
| `network-request-failed` | Koneksi gagal | Tidak dapat terhubung. Periksa koneksi internet. |
| `operation-not-allowed` | Penyedia belum aktif | Login email/password belum diaktifkan |

Email tak terdaftar dan password salah sengaja diberi pesan yang sama agar orang lain tidak dapat menebak email mana yang terdaftar.

### Tabel Uji Login

Diuji di Chrome dengan project Firebase asli memakai akun simulasi (bukan password asli).

| # | Kasus uji | Hasil yang diharapkan | Hasil nyata |
|---|---|---|---|
| 1 | Kolom kosong, tekan Masuk | Kedua kolom menampilkan pesan | Sesuai |
| 2 | Email tidak valid (`aisha@`) | Format email belum benar | Sesuai |
| 3 | Daftar akun baru `pemilik@esteh.id` | Langsung masuk ke Halaman Utama | Sesuai |
| 4 | Refresh (F5) setelah masuk | Tetap di Halaman Utama | Sesuai |
| 5 | Tekan Keluar | Kembali ke halaman Masuk | Sesuai |
| 6 | Password salah | Email atau password salah | Sesuai |
| 7 | Daftar dengan email terpakai | Email sudah terdaftar. Silakan masuk. | Sesuai |
| 8 | Login benar | Halaman Utama tampil | Sesuai |

### Bukti: Authentication > Users

![Firebase Console Authentication Users](screenshots/console-users.png)

## Cloud Firestore (Minggu 10)

Data aplikasi kini tersimpan permanen di **Cloud Firestore** (project `es-teh-23010550012`,
paket Spark, lokasi Jakarta) dan tampil real-time lewat `StreamBuilder`. Data tidak lagi
hilang saat browser di-refresh.

### Pemetaan ERD ke Collection

| Collection (Doc ID) | Field dan tipe data | Kegunaan |
|---|---|---|
| `users` (uid Auth) | `id_pengguna` String, `nama_lengkap` String, `email` String, `peran` String, `dibuat_pada` Timestamp | Profil pemilik usaha; dibuat saat daftar/masuk, dipakai untuk sapaan |
| `menu` (`menu1`… / auto-ID) | `id_menu` String, `nama` String, `kategori` String, `harga` int, `tersedia` bool, `resep` Array<Map>{`id_bahan`, `nama_bahan`, `jumlah_per_gelas`}, `dibuat_pada` Timestamp | Master menu + resep; diisi otomatis (auto-seed) bila kosong |
| `bahan` (`bahan1`…) | `id_bahan` String, `nama` String, `satuan` String, `stok` number, `stok_minimum` number, `harga_beli` int, `isi_kemasan` number | Master stok bahan baku; diisi otomatis bila kosong |
| `penjualan` (auto-ID) | `id_penjualan` String, `id_pengguna` String, `tanggal` Timestamp, `total` int, `biaya_bahan` int, `laba_kotor` int, `items` Array<Map>{`id_menu`, `nama_menu`, `jumlah`, `tingkat_gula`, `subtotal`, `biaya_bahan`} | Transaksi milik satu pengguna |

Relasi: `users` 1–N `penjualan` (lewat `id_pengguna`), `menu` N–N `bahan` (lewat `resep.id_bahan`).

**Denormalisasi terkontrol** (Firestore tidak punya JOIN):
- `resep` disimpan di dalam dokumen `menu` beserta `nama_bahan` → halaman Resep cukup satu kali baca.
- `nama_menu` disalin ke setiap baris `penjualan.items` → Laporan tidak perlu membaca collection `menu`.
- `biaya_bahan` dan `laba_kotor` disimpan saat transaksi → laba kotor tetap benar walau harga bahan berubah kemudian.

### Security Rules

Diterbitkan di Firebase Console (salinan di `firestore.rules`):

```
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /{document=**} {
      allow read, write: if request.auth != null;
    }
  }
}
```

### Alur Data

- `lib/services/layanan_es_teh.dart` — kontrak `LayananEsTeh` + `LayananScope` (InheritedWidget).
- `lib/services/layanan_firestore.dart` — implementasi Cloud Firestore asli.
- `lib/services/layanan_memori.dart` — implementasi di memori untuk widget test (tanpa internet).
- **Tambah data + aturan bisnis:** `simpanPenjualan` berjalan dalam `runTransaction`: stok dibaca ulang
  dari server, divalidasi (stok tidak cukup → ditolak, tidak ada dokumen berubah), lalu pengurangan
  stok dan dokumen `penjualan` ditulis bersamaan. Form Tambah Menu menolak nama duplikat.
- **Tampil data:** Menu, Penjualan, Stok, dan Laporan memakai `StreamBuilder` dengan tiga keadaan
  (memuat, gagal, data/kosong). Laporan hanya membaca `penjualan` milik pengguna yang login
  (`where('id_pengguna', isEqualTo: uid)`), diurutkan di sisi Dart agar tidak butuh composite index.
- **Auto-seed:** saat Halaman Utama dibuka pertama kali, `menu` dan `bahan` diisi data awal
  dengan `WriteBatch` bila masih kosong.

### Tabel Uji Cloud Firestore

| # | Kasus uji | Langkah | Hasil yang diharapkan | Hasil nyata |
|---|---|---|---|---|
| 1 | Daftar akun baru | Daftar dengan nama lengkap | Dokumen muncul di `users`, Menu menyapa "Halo, <nama>" | Sesuai |
| 2 | Tambah menu valid | Tambah "Es Teh Melon", Rp 6.000 | Dokumen baru di `menu`, tampil paling atas | Sesuai |
| 3 | Tambah penjualan valid | 2 × Es Teh Manis, Simpan | Dokumen baru di `penjualan`; gula di `bahan` turun 30 g; tampil di Laporan | Sesuai |
| 4 | Tolak stok tidak cukup | Pesan gelas melebihi stok gula | SnackBar "Stok bahan tidak cukup — Gula kurang …"; dokumen tidak bertambah | Sesuai |
| 5 | Bertahan saat refresh | Tekan F5 | Sapaan, menu baru, stok, dan laporan tetap tampil | Sesuai |
| 6 | Isolasi antar akun | Keluar, masuk dengan akun kedua | Laporan akun kedua kosong; penjualan akun pertama tidak tampil | Sesuai |
| 7 | Security Rules | Rules Playground: `get /menu/menu1` tanpa autentikasi | Ditolak (Denied) | Sesuai — *Simulated read denied* |

### Bukti: Rules Playground (tanpa login ditolak)

![Rules Playground denied](screenshots/firestore-rules-denied.png)

### Bukti: Isi Collection di Firebase Console

![Collection users](screenshots/firestore-users.png)
![Collection menu](screenshots/firestore-menu.png)
![Collection bahan](screenshots/firestore-bahan.png)
![Collection penjualan](screenshots/firestore-penjualan.png)

## CRUD Lengkap: Ubah & Hapus (Minggu 11)

Penjualan kini bisa **diubah** dan **dihapus** oleh pemiliknya sendiri, selama statusnya
masih **Tercatat**. Status **Dikunci** (penjualan yang sudah direkap/disetor) diisi manual
di Firebase Console dan membuat penjualan tidak bisa diubah lagi.

### Pemetaan CRUD

| Operasi | HTTP / REST | Firestore | Di aplikasi Es Teh |
|---|---|---|---|
| Create | `POST /penjualan` | `doc().set()` | Simpan Penjualan |
| Read | `GET /penjualan` | `where(...).snapshots()` | Laporan (real-time) |
| Update | `PATCH /penjualan/{id}` | `doc(id).update()` | Menu **Ubah** → halaman Penjualan mode ubah |
| Delete | `DELETE /penjualan/{id}` | `doc(id).delete()` | Menu **Hapus** → dialog konfirmasi |

### Aturan Bisnis

| Aturan | Di kode | Di Security Rules |
|---|---|---|
| Hanya pemilik | `alasanTidakBoleh()`: `id_pengguna == uid` | `resource.data.id_pengguna == request.auth.uid` |
| Hanya status Tercatat | menu aksi `enabled: p.bisaDiubah` | `data.get('status','Tercatat') == 'Tercatat'` |
| Hapus wajib konfirmasi | `showDialog<bool>` sebelum `hapusPenjualan()` | — (tanggung jawab UI) |
| Ubah: stok penjualan lama dikembalikan dulu | `susunUbahPenjualan()` | — (butuh hitungan lintas dokumen) |
| Field audit tetap | `update()` hanya `items`, `total`, `biaya_bahan`, `laba_kotor`, `diubah_pada` | `id_pengguna` tidak boleh berubah |

**Padanan "cek bentrok yang mengecualikan dokumen sendiri":** saat mengubah penjualan,
stok yang dipakai penjualan lama dikembalikan dulu sebelum keranjang baru diperiksa.
Tanpa langkah ini, mengubah 2 gelas menjadi 2 gelas pun bisa ditolak karena stoknya
dianggap terpakai dua kali.

Ubah dan hapus berjalan di dalam `runTransaction`, sehingga dokumen penjualan dan stok
bahan selalu berubah bersamaan. Hapus mengembalikan stok bahan sesuai resep.

### Security Rules Kepemilikan

```
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {

    function sudahMasuk() {
      return request.auth != null;
    }

    function pemilik(data) {
      return sudahMasuk() && data.id_pengguna == request.auth.uid;
    }

    // Dokumen Minggu 10 belum punya field status → dianggap Tercatat
    function masihTercatat(data) {
      return data.get('status', 'Tercatat') == 'Tercatat';
    }

    // Profil: hanya pemiliknya sendiri
    match /users/{uid} {
      allow read, write: if sudahMasuk() && request.auth.uid == uid;
    }

    // Data master usaha: semua pengguna yang login
    match /menu/{idMenu} {
      allow read, write: if sudahMasuk();
    }
    match /bahan/{idBahan} {
      allow read, write: if sudahMasuk();
    }

    // Penjualan: hanya pemilik, ubah/hapus hanya selama status Tercatat
    match /penjualan/{idPenjualan} {
      allow create: if pemilik(request.resource.data)
                    && request.resource.data.status == 'Tercatat';
      allow read: if pemilik(resource.data);
      allow update: if pemilik(resource.data)
                    && masihTercatat(resource.data)
                    && request.resource.data.id_pengguna == resource.data.id_pengguna
                    && masihTercatat(request.resource.data);
      allow delete: if pemilik(resource.data)
                    && masihTercatat(resource.data);
    }
  }
}
```

### Tabel Uji CRUD

| # | Kasus uji | Langkah | Hasil yang diharapkan | Hasil nyata |
|---|---|---|---|---|
| 1 | Ubah data valid | Laporan → ⋮ → Ubah, 2 → 3 gelas, Simpan Perubahan | Total & stok berubah; `tanggal`, `id_pengguna`, `status` tetap; `diubah_pada` terisi | Sesuai — total jadi Rp 15.000, `diubah_pada` terisi, `id_pengguna` tetap |
| 2 | Ubah tanpa menambah jumlah | Ubah penjualan, ganti tingkat gula saja | Tersimpan, tidak ditolak karena stok sendiri | Sesuai — tersimpan, tidak ditolak |
| 3 | Ubah melebihi stok | Ubah jumlah melebihi stok gula | Ditolak "Stok bahan tidak cukup…", data lama utuh | Sesuai — ditolak "Teh kurang 5 gram", data tetap Rp 15.000 |
| 4 | Hapus dengan konfirmasi | ⋮ → Hapus → Hapus | Dialog muncul; dokumen hilang; stok kembali; SnackBar berhasil | Sesuai — dokumen hilang, stok kembali (Teh +15, Gula +45, Gelas +3) |
| 5 | Hapus lalu Batal | ⋮ → Hapus → Batal | Dialog tertutup; data tetap ada | Sesuai — dialog tertutup, data tetap ada |
| 6 | Status Dikunci | Ubah `status` jadi `Dikunci` di Console | Ikon gembok, menu Ubah/Hapus nonaktif | Sesuai — ikon gembok, menu Ubah/Hapus nonaktif |
| 7 | Hapus milik akun lain | Rules Playground: `delete` dokumen penjualan dengan UID akun lain | Ditolak (*Simulated delete denied*) | Sesuai — *Simulated write denied* |

### Bukti

Dokumen setelah diubah (`diubah_pada` terisi, pemilik tetap):

![Dokumen setelah diubah](screenshots/crud-diubah.png)

Dialog konfirmasi hapus:

![Dialog konfirmasi hapus](screenshots/crud-dialog-hapus.png)

Status Dikunci — menu aksi terkunci:

![Status Dikunci](screenshots/crud-dikunci.png)

Rules kepemilikan ter-publish; hapus oleh akun lain ditolak di Rules Playground:

![Penghapusan milik akun lain ditolak](screenshots/crud-akun-lain-ditolak.png)

## Alur Bisnis Inti (Minggu 12)

Minggu ini tidak menambah fitur baru, tetapi **menyambungkan halaman** menjadi satu alur yang
selesai dari awal sampai akhir, konsisten di ponsel dan web dari satu basis kode.

### Peta Alur

| # | Layar | Aksi pengguna | Data | Umpan balik |
|---|---|---|---|---|
| 1 | Menu (beranda) | Baca panduan langkah, tekan **Mulai Catat Penjualan** | `menu` (stream) | Pindah ke tab Penjualan |
| 2 | Penjualan | Atur jumlah (+/−), tingkat gula, dan cara bayar (Tunai/QRIS) | `menu`, `bahan` (stream) | Total, biaya bahan, dan laba kotor langsung terhitung |
| 3 | Penjualan | Tekan **Simpan Penjualan** | `penjualan` dibuat, `bahan.stok` berkurang (transaction) | Berhasil: SnackBar hijau. Gagal (stok kurang): SnackBar merah, **tetap di Penjualan** |
| 4 | Laporan (riwayat) | — (otomatis dibuka setelah simpan berhasil) | `penjualan` milik pengguna (stream) | Penjualan baru langsung tampil di Rincian |
| 5 | Laporan → Ubah/Hapus | ⋮ → Ubah (halaman Penjualan mode ubah) atau Hapus (dialog) | `update()` / `delete()` | Daftar dan stok terbarui tanpa refresh |

### Menyambung Halaman

- **Satu pemilik keadaan tab:** hanya `HalamanUtama` yang mengubah tab (`_pindahKe`).
- **Halaman anak melapor, bukan memaksa:** `MenuResepPage(onMulaiPenjualan:)` dan
  `PenjualanPage(onPenjualanTersimpan:)` hanya memanggil callback; `HalamanUtama` yang memindahkan tab.
- **Periksa hasil dulu:** `onPenjualanTersimpan` dipanggil hanya bila `hasil.berhasil == true`,
  sehingga jalur gagal tidak berpindah tab.
- **Satu sumber kebenaran:** Menu, Penjualan, Stok, dan Laporan membaca stream dari layanan yang
  sama (`LayananScope`); tidak ada salinan daftar di halaman.
- **Konsisten mobile & web:** breakpoint 600 px (NavigationBar ↔ NavigationRail) dan widget
  `LebarKonten` (maks. 900 px) dipakai di HalamanUtama, Penjualan (mode ubah), Resep, dan Tambah Menu.

### Tabel Uji Alur

| # | Kasus uji alur | Hasil yang diharapkan | Hasil nyata |
|---|---|---|---|
| 1 | Alur penuh: Menu → Mulai → 2 × Es Teh Manis → Simpan | Otomatis ke Laporan, penjualan baru tampil | Berhasil — setelah Simpan langsung pindah ke Laporan; Rp 10.000, 2 gelas (dicoba di versi online) |
| 2 | Layar lebar (≥ 600 px) | NavigationRail aktif, isi ≤ 900 px, alur tetap berhasil | Berhasil — di Chrome lebar menu tampil di kiri dan isi di tengah (dicoba di versi online) |
| 3 | Jalur gagal: stok tidak cukup | Pesan merah, tetap di Penjualan, tab tidak berpindah | Berhasil — pesan "Stok bahan tidak cukup", tetap di Penjualan (tes otomatis Alur 3) |
| 4 | Ubah lalu hapus dari Laporan | Daftar terbarui tanpa refresh | Berhasil — daftar terbarui setelah ubah dan hapus (tes otomatis Alur 4) |
| 5 | Dua ukuran layar bergantian | Isi, tab aktif, dan angka stok sama | Berhasil — jendela dipersempit: menu pindah ke bawah, data tetap sama (online + tes Alur 5) |

Kelima kasus juga diuji otomatis di `test/alur_inti_test.dart`.

### Bukti: Ponsel dan Web

Diambil dari versi online **https://es-teh-23010550012.web.app**.

#### Ukuran web (≥ 600 px)

Menu di samping kiri (NavigationRail), panduan alur di beranda, isi dibatasi maks. 900 px.

![Alur di ukuran web](screenshots/alur-web.png)

#### Ukuran ponsel (< 600 px)

Beranda Menu dengan panduan alur; menu pindah ke bawah (NavigationBar).

![Beranda di ukuran ponsel](screenshots/alur-ponsel-menu.png)

Setelah **Simpan Penjualan** (2 × Es Teh Manis), aplikasi otomatis membuka Laporan.

![Laporan setelah simpan di ukuran ponsel](screenshots/alur-ponsel.png)

## Pencarian, Filter Status & Tampilan Responsif (Minggu 13)

Diterapkan di halaman **Stok Bahan**: data bahan akan bertambah banyak (target 36 menu Teh Desa
dengan banyak bahan), dan pemilik perlu cepat menemukan bahan yang **Menipis** atau **Habis**.

### Di mana menyaring: Dart, bukan query Firestore

- Bahan satu usaha kecil hanya puluhan dokumen dan sudah dilanggan lewat **satu stream**.
- Pencarian "mengandung kata" tanpa beda huruf tidak didukung query Firestore biasa.
- Status Aman/Menipis/Habis tidak tersimpan sebagai field; dihitung dari stok vs stok minimum.

Fungsi murni di `lib/utils/filter_bahan.dart`:

| Fungsi | Kegunaan |
|---|---|
| `saringBahan(daftar, kataKunci:, status:)` | Cari di **nama** atau **satuan** (huruf kecil, spasi dirapikan) + filter status; keduanya harus cocok |
| `hitungStatusStok(daftar)` | Jumlah Aman / Menipis / Habis + total, dari **data lengkap** (angka chip tidak berubah saat mencari) |
| `filterAktif(...)` | Membedakan pesan "belum ada bahan" dan "tidak ada yang cocok" |

### Yang tampil di halaman Stok

1. **Ringkasan**: kotak Aman / Menipis / Habis / Total.
2. **Kotak cari** nama bahan atau satuan (mis. `gula`, `ml`).
3. **Chip status berjumlah**: Semua (4) · Aman (3) · Menipis (1) · Habis (0), bisa digabung dengan pencarian; tombol Reset.
4. **Daftar**: satu kolom bila isi < 860 px, **grid dua kolom** bila ≥ 860 px; tinggi kartu dipatok (`mainAxisExtent`) supaya tidak meluber.

Ketiganya dibangun dari **satu `StreamBuilder`** stream bahan.

### Tabel Uji Pencarian, Filter, dan Tata Letak

| # | Kasus uji | Hasil yang diharapkan | Hasil nyata |
|---|---|---|---|
| 1 | Cari `gula` (huruf kecil) / `GULA` | Hanya kartu Gula yang tampil | Berhasil — ketik `gula`: hanya Gula tampil, angka chip tetap (Semua 4) |
| 2 | Cari satuan `ml` | Hanya Susu yang tampil | Berhasil — hanya Susu tampil (tes otomatis) |
| 3 | Chip **Menipis** | Hanya bahan menipis; angka chip sesuai | Berhasil — Menipis (1) menampilkan 1 bahan; jumlah chip sesuai ringkasan |
| 4 | Kata kunci `gram` + chip **Aman** | Harus cocok keduanya (Teh) | Berhasil — hanya yang cocok kata kunci dan status (tes otomatis) |
| 5 | Cari `kopi` (tidak ada) | Pesan "Tidak ada bahan yang cocok", bukan "Belum ada bahan" | Berhasil — ketik `kopi`: "Tidak ada bahan yang cocok. Ubah kata kunci atau filter." |
| 6 | Lebar 1440 px dan 390 px | Grid 2 kolom ↔ 1 kolom; tidak meluber | Berhasil — layar laptop 2 kolom; HP (iPhone) 1 kolom + NavigationBar; tidak meluber |

Kasus di atas juga diuji otomatis di `test/pencarian_filter_test.dart` (10 tes).

### Bukti: Dua Ukuran Layar

Diambil dari versi online **https://es-teh-23010550012.web.app**.

| Layar lebar — 2 kolom | Ponsel (HP asli) — 1 kolom |
|---|---|
| ![Stok di layar lebar](screenshots/m13-stok-web.png) | ![Stok di ponsel](screenshots/m13-stok-ponsel.jpg) |

| Cari `gula` | Kata kunci tidak ada (`kopi`) |
|---|---|
| ![Cari gula](screenshots/m13-cari-gula.png) | ![Tidak cocok](screenshots/m13-tidak-cocok.png) |

## Pengujian & Bug Log (Minggu 14)

Pengujian tidak hanya jalur sukses, tetapi **empat kondisi**: input benar, input salah,
data kosong, dan koneksi gagal. Koneksi gagal diuji dua cara:

- **Manual** di Chrome: DevTools (Ctrl+Shift+I) → tab **Network** → **Offline**.
- **Otomatis** di `flutter test`: `LayananMemori(gagalMuat: true / gagalTulis: true)` dan
  `aturSimulasiGagal(...)` untuk mensimulasikan koneksi putus lalu pulih, sehingga hasilnya pasti.

### Tabel Test Case

| ID | Kondisi | Skenario | Hasil yang diharapkan | Hasil nyata |
|---|---|---|---|---|
| TC-01 | Input benar | Jual 1 Es Teh Manis | Tersimpan, pindah ke Laporan, stok teh −5 g, gula −15 g, gelas −1 | Berhasil — Lulus tes otomatis; dicoba manual: tersimpan & pindah ke Laporan |
| TC-02 | Input salah | Simpan Penjualan tanpa memilih menu | Ditolak: "Lengkapi data — pilih minimal 1 menu", tetap di Penjualan | Berhasil — Lulus tes otomatis |
| TC-03 | Input salah | Catat Pembelian dengan jumlah 0 dan harga kosong | Pesan merah di kedua kolom, stok tidak berubah | Berhasil — Lulus tes otomatis |
| TC-04 | Data kosong | Akun tanpa penjualan membuka Laporan | "Belum ada penjualan pada periode ini." | Berhasil — Lulus tes otomatis |
| TC-05 | Koneksi gagal | Stok gagal dimuat | "Data gagal dimuat…" + tombol **Coba Lagi** yang memulihkan | Berhasil — Lulus tes otomatis (gagal muat disimulasikan) |
| TC-06 | Koneksi gagal | Menu, Penjualan, Laporan gagal dimuat | Setiap layar punya **Coba Lagi** | Berhasil — Lulus tes otomatis (gagal muat disimulasikan) |
| TC-07 | Koneksi gagal | Offline saat **Simpan Penjualan** | Pesan galat, keranjang tidak hilang, tombol aktif lagi, tidak pindah tab | **Awalnya gagal** (tombol berputar terus → BUG-07). Setelah perbaikan, uji Wi-Fi mati: pesan merah "Tidak dapat terhubung ke server", keranjang tetap; Wi-Fi nyala → Simpan lagi → tersimpan **1 kali** |
| TC-08 | Koneksi gagal | Offline saat **Simpan Pembelian** | Pesan galat, tetap di form, stok tidak berubah | Berhasil — Lulus tes otomatis |
| TC-09 | Koneksi gagal | Halaman Resep saat data bahan gagal dimuat | Takaran tetap tampil + peringatan satuan gagal dimuat | Berhasil — Lulus tes otomatis |
| TC-10 | Koneksi gagal | Koneksi putus setelah data terkirim, lalu Simpan ditekan lagi | Penjualan & pengurangan stok hanya tercatat **sekali** | Berhasil — Lulus tes otomatis |

TC-01 s.d. TC-10 juga diuji otomatis di `test/pengujian_skenario_test.dart`.

### Bug Log

| ID | Prioritas | Berkas | Masalah | Perbaikan | Status |
|---|---|---|---|---|---|
| BUG-01 | P1 · Tinggi | `keadaan_stream.dart` + 5 halaman | Layar "Data gagal dimuat" tidak punya tombol pemulihan; pengguna harus memuat ulang browser | `GagalMemuat(onCobaLagi:)` membuka langganan stream baru (Menu, Penjualan, Stok, Laporan, Catat Pembelian) | Selesai (TC-05, TC-06) |
| BUG-02 | P1 · Tinggi | `layanan_firestore.dart` | Pengecekan data awal bisa membaca **cache lokal** yang kosong saat offline, sehingga data contoh berisiko menimpa stok asli (ditemukan lewat audit kode) | Cek memakai `GetOptions(source: Source.server)` | Selesai |
| BUG-07 | P0 · Kritis | `layanan_firestore.dart`, `penjualan_page.dart`, `catat_pembelian_page.dart` | **Ditemukan saat uji manual (Wi-Fi dimatikan):** tombol Simpan Penjualan berputar terus tanpa pesan, bahkan setelah 30 detik dan setelah Wi-Fi dinyalakan lagi. Setelah halaman di-refresh, penjualan itu **tidak tersimpan**, sehingga kasir harus mengulang tanpa pernah diberi tahu. Bila koneksi kembali di tengah proses, menekan Simpan lagi juga berisiko menggandakan penjualan & stok | (1) Batas waktu 15 detik lalu pesan jelas; (2) setiap isi keranjang memakai **id tetap**, server mengecek "sudah tersimpan?" sehingga simpan ulang tidak menggandakan (juga untuk Catat Pembelian); (3) Rules mengizinkan membaca dokumen yang belum ada. **Uji ulang:** tombol masih berputar (>1 menit, 49 error di Console) karena SDK web melempar jenis galat yang belum ditangkap → (4) semua jenis galat ditangkap di layanan, dan halaman selalu menghentikan loading | Selesai — diuji ulang dengan Wi-Fi mati (bukti di bawah) |
| BUG-03 | P2 · Sedang | `resep_page.dart` | Bila data bahan gagal dimuat, satuan hilang tanpa pemberitahuan | Peringatan "Satuan bahan gagal dimuat" | Selesai (TC-09) |
| BUG-04 | P2 · Sedang | `stok_bahan_page.dart` | Pesan "Tidak ada bahan yang cocok" tidak menyediakan aksi pemulihan | Tombol **Reset Filter** di pesan kosong | Selesai |
| BUG-05 | P1 · Tinggi | Hosting (cache browser) | Setelah deploy, browser biasa masih menampilkan versi lama (ditemukan saat uji Minggu 12–13); sementara memakai jendela Incognito | Diatur saat build & deploy produksi | Ditunda ke Minggu 15 |
| BUG-06 | P2 · Sedang | Data Firestore `penjualan` | 2 transaksi Es Teh Melon tersimpan saat menu belum punya resep → biaya bahan Rp 0, laba kotor terlalu besar | Aturan Tahap A3 mencegah kasus baru; dua transaksi lama dihapus lewat Laporan | Selesai — kedua transaksi sudah dihapus lewat Laporan |

Prioritas: **P0** aplikasi tidak bisa dipakai / data hilang · **P1** fitur utama terganggu · **P2** mengganggu tetapi ada jalan lain.

### Bukti Uji Offline (Wi-Fi dimatikan)

Sebelum perbaikan BUG-07: tombol **Simpan Penjualan** terus berputar tanpa pesan.

![Offline saat simpan — sebelum perbaikan](screenshots/m14-offline-simpan.png)

Sesudah perbaikan BUG-07 (versi online):

| Wi-Fi mati → Simpan | Wi-Fi nyala → Simpan lagi |
|---|---|
| ![Pesan galat saat offline](screenshots/m14-offline-sesudah.png) | ![Tersimpan sekali setelah online](screenshots/m14-online-simpan-ulang.png) |

Pesan merah muncul, keranjang tidak hilang, dan setelah koneksi kembali penjualan tersimpan
satu kali (Laporan: 1 gelas, Rp 5.000).

## Multi-Role, Dashboard Bisnis & Deploy (Minggu 15)

### Peran

| | Pemilik | Karyawan |
|---|---|---|
| Tab | Menu, Penjualan, Stok, Laporan, **Bisnis** | Penjualan, Stok, **Permintaan** |
| Catat penjualan | Ya | Ya |
| Catat pembelian (stok + harga rata-rata) | Ya | Tidak — mengajukan permintaan |
| Laporan | Semua kasir | — |
| Permintaan bahan | Memutuskan (setujui / tolak + alasan) | Mengajukan & melihat status |
| Ubah menu & resep | Ya | Tidak |

### Alur dua aktor: Permintaan Bahan

Karyawan melihat stok **Menipis** → **Ajukan Permintaan** (bahan, jumlah, catatan) → status **Menunggu**
→ Pemilik membuka **Bisnis → Perlu Keputusan** → **Setujui** (lalu dapat langsung *Catat Pembelian*) atau
**Tolak** dengan alasan ≥ 5 karakter → Karyawan melihat **Disetujui / Ditolak + alasan** di tab Permintaan.

Collection baru `permintaan`: `id_pengguna`, `nama_pengaju`, `id_bahan`, `nama_bahan`, `satuan`, `jumlah`,
`catatan`, `status` (Menunggu/Disetujui/Ditolak), `alasan`, `dibuat_pada`, `diputus_pada`, `id_pemutus`.

### RBAC tiga lapis

1. **Tampilan** — `HalamanUtama` membaca `users/{uid}.peran` dan hanya menampilkan tab milik peran itu
   (peran kosong/tidak dikenal = karyawan).
2. **Layanan** — aksi divalidasi di layanan (mis. menolak wajib beralasan, keputusan hanya sekali).
3. **Firestore Rules** — fungsi `adalahPemilikUsaha()` membaca peran dari `users/{uid}`:
   - `menu` & `pembelian` hanya pemilik; karyawan hanya boleh mengubah field `stok` di `bahan`;
   - penjualan semua kasir hanya dibaca pemilik;
   - `permintaan` dibuat atas nama sendiri berstatus Menunggu, diputus hanya oleh pemilik;
   - `peran` tidak bisa diubah dari aplikasi (anti *privilege escalation*).

### Dashboard Bisnis (`hitungMetrikBisnis`, fungsi murni)

| KPI | Rumus |
|---|---|
| Penjualan hari ini | Σ total penjualan hari ini (semua kasir) |
| Laba kotor hari ini | Σ (total − biaya bahan) hari ini |
| Transaksi hari ini | jumlah transaksi (dan gelas) hari ini |
| Bahan perlu dibeli | jumlah bahan berstatus Menipis/Habis |
| Permintaan menunggu | jumlah permintaan berstatus Menunggu |
| Tingkat persetujuan | Disetujui ÷ (Disetujui + Ditolak) × 100% |
| Menu terlaris (7 hari) | peringkat gelas per menu |
| Penjualan per kasir (7 hari) | peringkat rupiah per pengguna |

### Deploy

`firebase.json` memakai `public: build/web` dan *rewrite* semua alamat ke `/index.html` (refresh tidak 404).
Rules dan web diterbitkan bersama: `firebase deploy --only "hosting,firestore:rules"`.

### Bukti: alur Karyawan → Pemilik → Karyawan (versi online)

| 1. Karyawan: hanya 3 tab | 2. Karyawan mengajukan Teh 500 gram |
|---|---|
| ![Tab karyawan](screenshots/m15-karyawan-tab.png) | ![Ajukan](screenshots/m15-ajukan.png) |

| 3. Pemilik: Dashboard Bisnis (Perlu Keputusan 1) | 4. Pemilik menolak dengan alasan |
|---|---|
| ![Dashboard](screenshots/m15-dashboard.png) | ![Dialog alasan](screenshots/m15-tolak-alasan.png) |

| 5. Status Ditolak di sisi pemilik | 6. Karyawan melihat status & alasan |
|---|---|
| ![Persetujuan](screenshots/m15-persetujuan.png) | ![Permintaan karyawan](screenshots/m15-karyawan.png) |

## Pengembangan Skripsi — Tahap A (Iterasi 1)

Perbaikan kecil yang aturannya sudah pasti dari Bab I. Setiap poin diuji lalu di-push terpisah.

| Poin | Perubahan | Pengujian | Status |
|---|---|---|---|
| A1 | Takaran resep menampilkan satuan dari data bahan ("5 gram per gelas") | Tes otomatis + manual | Selesai |
| A2 | Pilihan bayar Tunai / QRIS disimpan di transaksi (`metode_bayar`); Laporan menampilkan total tunai dan total QRIS | Tes otomatis + manual | Selesai |
| A3 | Tulisan alur di beranda: "Atur jumlah & cara bayar"; menu tanpa resep berlabel "Resep belum diisi" dan tidak bisa dijual | Tes otomatis + manual | Selesai |
| A4 | Stok berkurang saat jual, menyesuaikan saat ubah, dan kembali saat hapus | Manual (fitur sudah ada sejak Minggu 11) | Sesuai, tanpa perubahan kode |

### A1 — Satuan di resep

| Sebelum | Sesudah |
|---|---|
| ![A1 sebelum](screenshots/a1-resep-sebelum.png) | ![A1 sesudah](screenshots/a1-resep-sesudah.png) |

### A2 — Metode bayar Tunai / QRIS

Penjualan lama yang belum punya field `metode_bayar` dibaca sebagai Tunai.

| | Sebelum | Sesudah |
|---|---|---|
| Penjualan | ![A2 penjualan sebelum](screenshots/a2-penjualan-sebelum.png) | ![A2 penjualan sesudah](screenshots/a2-penjualan-sesudah.png) |
| Laporan | ![A2 laporan sebelum](screenshots/a2-laporan-sebelum.png) | ![A2 laporan sesudah](screenshots/a2-laporan-sesudah.png) |

Hasil uji: transaksi Es Teh Manis Rp 5.000 dibayar QRIS → Laporan menampilkan Tunai Rp 29.000 + QRIS Rp 5.000 = Total Rp 34.000.

### A3 — Tulisan alur & menu tanpa resep

Menu yang resepnya kosong berlabel **Resep belum diisi** (bukan "Habis") dan tidak bisa dijual:
tombol + dimatikan, dan logika simpan tetap menolaknya. Dengan begitu setiap penjualan pasti
mengurangi stok sesuai resep.

| | Sebelum | Sesudah |
|---|---|---|
| Menu | ![A3 menu sebelum](screenshots/alur-web.png) | ![A3 menu sesudah](screenshots/a3-menu-sesudah.png) |
| Penjualan | ![A3 penjualan sebelum](screenshots/a2-penjualan-sebelum.png) | ![A3 penjualan sesudah](screenshots/a3-penjualan-sesudah.png) |

### A4 — Stok mengikuti jual, ubah, dan hapus penjualan

Fitur sudah ada sejak Minggu 11; di Tahap A diuji ulang secara manual pada versi online.
Resep Es Teh Manis per gelas: teh 5 gram, gula 15 gram, gelas 1 pcs.

**Uji 1 — jual → ubah → hapus**

| Langkah | Teh (gram) | Gula (gram) | Susu (ml) | Gelas (pcs) | Diharapkan | Sesuai? |
|---|---|---|---|---|---|---|
| S0 Stok awal | 95 | 2.000 | 470 | 192 | — | — |
| S1 Jual 1 Es Teh Manis | 90 | 1.985 | 470 | 191 | −5 / −15 / 0 / −1 dari S0 | Ya |
| S2 Ubah jadi 2 gelas | 85 | 1.970 | 470 | 190 | −5 / −15 / 0 / −1 lagi (hanya gelas tambahan) | Ya |
| S3 Hapus penjualan | 95 | 2.000 | 470 | 192 | Kembali sama dengan S0 | Ya |

| S0 | S1 | S2 | S3 |
|---|---|---|---|
| ![S0](screenshots/a4-s0-stok-awal.png) | ![S1](screenshots/a4-s1-setelah-jual.png) | ![S2](screenshots/a4-s2-setelah-ubah.png) | ![S3](screenshots/a4-s3-setelah-hapus.png) |

**Uji 2 — hapus transaksi QRIS (1 × Es Teh Manis)**

| Bahan | Sebelum hapus | Sesudah hapus | Selisih | Sesuai resep? |
|---|---|---|---|---|
| Teh | 90 gram | 95 gram | +5 gram | Ya |
| Gula | 1.985 gram | 2.000 gram | +15 gram | Ya |
| Susu | 470 ml | 470 ml | 0 | Ya (tidak dipakai) |
| Gelas | 191 pcs | 192 pcs | +1 pcs | Ya |

| Stok sebelum | Hapus penjualan | Stok sesudah |
|---|---|---|
| ![A4 sebelum](screenshots/a4-stok-sebelum-hapus.png) | ![A4 hapus](screenshots/a4-hapus-penjualan.png) | ![A4 sesudah](screenshots/a4-stok-sesudah-hapus.png) |

Kesimpulan: stok bahan selalu sesuai resep pada jual, ubah, dan hapus; tidak ada perubahan kode yang diperlukan.

## Pengembangan Skripsi — Tahap C (Iterasi 2): Catat Pembelian

Form **Catat Pembelian** (bahan masuk) di halaman Stok. Pengguna memilih bahan, jumlah beli
(satuan dasar atau per kemasan), dan harga total. Saat disimpan, dalam satu transaction:

- stok bahan bertambah,
- harga rata-rata tertimbang diperbarui (field `harga_rata` di `bahan`),
- riwayat dicatat di collection baru `pembelian` (stok & harga sebelum/sesudah ikut disimpan).

Rumus harga rata-rata tertimbang (Bab II), fungsi `hitungPembelian` di `lib/data/data_simulasi.dart`:

```
harga baru = (stok lama × harga lama + harga pembelian) ÷ (stok lama + jumlah beli)
```

Setelah ada pembelian, biaya bahan pada penjualan memakai harga rata-rata ini, sehingga laba kotor
mengikuti harga beli sebenarnya.

### Uji manual: hitungan kertas vs aplikasi

Gula: stok 2.000 gram @ Rp 15/gram. Beli 1 kemasan (1.000 gram) seharga Rp 14.000.

| Besaran | Hitungan kertas | Hasil aplikasi | Cocok? |
|---|---|---|---|
| Stok baru | 2.000 + 1.000 = 3.000 gram | 3.000 gram | Ya |
| Harga rata-rata baru | (2.000 × 15 + 14.000) ÷ 3.000 = 44.000 ÷ 3.000 = 14,67 | Rp 14,67/gram | Ya |

| Sebelum | Pratinjau di form | Sesudah |
|---|---|---|
| ![C sebelum](screenshots/c-pembelian-sebelum.png) | ![C pratinjau](screenshots/c-pembelian-pratinjau.png) | ![C sesudah](screenshots/c-stok-sesudah.png) |

## Pengembangan Skripsi — Tahap B (Iterasi 1): Hak Akses

| Poin | Perubahan | Status |
|---|---|---|
| B5 | Field `peran` (`pemilik` / `karyawan`) di `users`; akun baru selalu karyawan; peran tidak bisa diubah oleh pemilik akun sendiri (Security Rules) | Selesai |
| B6 | Menu per peran: karyawan hanya Penjualan, Stok, dan Permintaan; Rules RBAC | Selesai (bersama Minggu 15) |
| B7 | Tab Daftar dihapus, diganti Tambah Karyawan di akun pemilik | Belum |

### B5 — Field peran

Field `peran` sudah ada sejak Minggu 9, tetapi setiap akun baru otomatis menjadi pemilik.
Sekarang akun baru selalu `karyawan`, nilai kosong/tidak dikenal dibaca sebagai karyawan
(hak paling kecil), dan Rules menolak perubahan `peran` dari aplikasi:

```
allow update: if sudahMasuk() && request.auth.uid == uid
              && request.resource.data.get('peran', 'karyawan')
                 == resource.data.get('peran', 'karyawan');
```

| Data di Firestore | Sebelum | Sesudah |
|---|---|---|
| ![B5 console](screenshots/b5-console-peran-rina.png) | ![B5 sebelum](screenshots/b5-menu-sebelum.png) | ![B5 sesudah](screenshots/b5-menu-sesudah.png) |

## Struktur Folder

```
lib/
├── main.dart                      # Entry point: Firebase.initializeApp + MaterialApp
├── firebase_options.dart          # Konfigurasi project Firebase (web)
├── auth/
│   └── aturan_login.dart          # Validasi login + terjemahan kode error (Minggu 9)
├── data/
│   └── data_simulasi.dart         # Model + toMap/fromMap, data awal, logika B1–B3 (murni)
├── services/
│   ├── layanan_es_teh.dart        # Kontrak layanan data + LayananScope (Minggu 10)
│   ├── layanan_firestore.dart     # Implementasi Cloud Firestore (Minggu 10)
│   └── layanan_memori.dart        # Implementasi memori untuk test (Minggu 10)
├── theme/
│   ├── app_colors.dart            # Warna dari style guide Figma
│   └── app_theme.dart             # ThemeData (Material 3)
├── pages/
│   ├── cek_status_login.dart      # authStateChanges → Masuk / Halaman Utama (Minggu 9)
│   ├── masuk_page.dart            # Halaman Masuk & Daftar (Minggu 9)
│   ├── halaman_utama.dart         # Shell: NavigationBar / NavigationRail
│   ├── menu_resep_page.dart       # Halaman 1: Menu dan Resep (StatefulWidget)
│   ├── menu_form_page.dart        # Form Tambah Menu (Minggu 7)
│   ├── penjualan_page.dart        # Halaman 2: Penjualan
│   ├── stok_bahan_page.dart       # Halaman 3: Stok Bahan (+ cari, filter, grid — Minggu 13)
│   ├── catat_pembelian_page.dart  # Form Catat Pembelian (Tahap C)
│   ├── dashboard_page.dart        # Dashboard Bisnis pemilik (Minggu 15)
│   ├── persetujuan_page.dart      # Pemilik: setujui/tolak permintaan (Minggu 15)
│   ├── permintaan_page.dart       # Karyawan: riwayat permintaan (Minggu 15)
│   ├── ajukan_permintaan_page.dart # Karyawan: form ajukan bahan (Minggu 15)
│   ├── laporan_page.dart          # Halaman 4: Laporan
│   └── resep_page.dart            # Halaman turunan: Resep per menu
├── utils/
│   └── filter_bahan.dart          # Fungsi penyaring & hitung status stok (Minggu 13)
└── widgets/
    ├── keadaan_kosong.dart         # Widget keadaan kosong (ikon + pesan)
    ├── tombol_keluar.dart          # Tombol Keluar di AppBar (Minggu 9)
    ├── keadaan_stream.dart         # Tampilan memuat / gagal untuk StreamBuilder (Minggu 10)
    ├── lebar_konten.dart           # Batas lebar isi maks. 900 px (Minggu 12)
    └── panduan_alur.dart           # Panduan langkah alur di halaman Menu (Minggu 12)
    └── status_badge.dart           # Badge Aman/Menipis/Habis

screenshots/                        # Screenshot aplikasi yang berjalan
├── menu-dan-resep.png
├── penjualan.png
├── stok-bahan.png
├── laporan.png
├── resep-menu.png
├── keadaan-kosong-menu.png
├── keadaan-kosong-stok.png
├── form-tambah-menu.png
├── validasi-form.png
├── berhasil-tambah-menu.png
├── daftar-menu.png
├── console-users.png             # Bukti akun di Firebase Authentication
└── firestore-*.png               # Bukti isi collection Firestore (Minggu 10)

firestore.rules                     # Security Rules yang diterbitkan
```

## Pengujian

File: `test/widget_test.dart` — 11 kasus pengujian:

### Tes Form (Minggu 7)
1. Form kosong — semua validator menolak, SnackBar error tampil
2. Nama kurang dari 3 karakter — validasi menolak
3. Harga bukan angka — validasi menolak
4. Harga di bawah minimum (Rp 1.000) — validasi menolak
5. Harga di atas maksimum (Rp 1.000.000) — validasi menolak
6. Semua data valid — menu berhasil disimpan dan tampil di daftar
7. Nama duplikat — validasi menolak

### Tes Navigasi (Minggu 6)
8. Aplikasi menampilkan halaman Menu dan Resep
9. NavigationBar memiliki 4 tujuan utama
10. Tombol Tambah Menu tampil di halaman Menu
11. Klik menu membuka halaman Resep dengan tombol Kembali

Widget test memakai `EsTehApp(layanan: LayananMemori(), halamanAwal: HalamanUtama())`
agar tidak memanggil Firebase.

File: `test/logika_penjualan_test.dart` — 16 kasus (9 kasus Minggu 10 + 7 kasus ubah/hapus Minggu 11): biaya bahan dari resep, toMap/fromMap,
pengurangan stok, total & laba kotor, stok tidak cukup ditolak, keranjang kosong,
isolasi penjualan antar akun, status stok, dan profil pengguna.

### Tes Login (Minggu 9)
File: `test/login_test.dart` — 9 kasus (termasuk nama lengkap wajib saat Daftar):
1. Email kosong dan format salah ditolak
2. Password minimal 6 karakter
3. Ulangi password harus sama
4. Email tak terdaftar dan password salah diberi pesan yang sama
5. Kode error lain diterjemahkan ke pesan yang dipahami pengguna
6. Halaman Masuk: kolom kosong — kedua kolom menampilkan pesan
7. Halaman Masuk: email tidak valid dan password pendek ditolak
8. Mode Daftar: ulangi password harus sama

### Tes CRUD (Minggu 11)
- Unit: ubah valid (field audit tetap), ubah tanpa menambah jumlah tidak ditolak, ubah melebihi
  stok ditolak, ubah ke menu lain mengembalikan bahan, hapus mengembalikan stok, status Dikunci
  ditolak, penjualan akun lain ditolak.
- Widget: Hapus → Batal (data tetap), Hapus → konfirmasi (data hilang), Ubah membuka halaman
  yang sama dengan data lama, status Dikunci membuat menu nonaktif.

### Tes Alur (Minggu 12)
File: `test/alur_inti_test.dart` — 5 kasus: alur penuh di ukuran ponsel, alur di layar lebar
(NavigationRail, isi ≤ 900 px), jalur gagal stok kurang, ubah lalu hapus dari Laporan, dan dua
ukuran layar bergantian.

### Tes Pencarian & Filter (Minggu 13)
File: `test/pencarian_filter_test.dart` — 10 kasus: 6 unit test fungsi penyaring (nama, satuan,
status, gabungan, jumlah per status, pembeda pesan kosong) dan 4 widget test (chip berjumlah tetap
saat mencari, filter + kata kunci tidak cocok + Reset, tanpa data, grid 2 kolom ↔ 1 kolom).

### Tes Skenario 4 Kondisi (Minggu 14)
File: `test/pengujian_skenario_test.dart` — 10 kasus (TC-01 s.d. TC-10): input benar, input salah,
data kosong, serta koneksi gagal saat memuat (Coba Lagi) dan saat menyimpan.

### Tes Multi-Role (Minggu 15)
File: `test/multi_role_test.dart` — 7 kasus: KPI dashboard, tingkat persetujuan kosong, validasi
permintaan & alasan, aturan keputusan di layanan, tab karyawan, tab pemilik, dan alur
Karyawan → Pemilik → Karyawan (ajukan, tolak beralasan, karyawan melihat alasan).

Total: **90 tes** (`flutter test`), termasuk tes Tahap A1 (satuan resep), A2 (metode bayar), A3 (menu tanpa resep), C (catat pembelian & harga rata-rata), B5 (peran pengguna), Minggu 13 (pencarian & filter), Minggu 14 (empat kondisi uji), dan Minggu 15 (multi-role).

## Style Guide

| Unsur | Warna | Kode |
|-------|-------|------|
| Primer | Cokelat teh | `#6D4C41` |
| Latar | Netral | `#FAFAFA` |
| Aman | Hijau | `#2E7D32` |
| Menipis | Oranye | `#B45309` |
| Galat | Merah | `#C62828` |

Tipografi: 22px (judul), 16px (subjudul), 14px (isi), 12px (keterangan)

## Cara Menjalankan

```bash
# Install dependencies
flutter pub get

# Jalankan di Chrome
flutter run -d chrome

# Analisis kode
flutter analyze

# Pengujian
flutter test
```

## Teknologi

- Flutter 3.47.7 (Channel stable)
- Dart 3.13.5
- Material 3
- firebase_core 5.1.0, firebase_auth 7.0.1, cloud_firestore 7.1.0
- Firebase (paket Spark): Authentication Email/Password, Cloud Firestore

## Catatan

- Minggu 6: Widget, Layout, Halaman, dan Navigasi (data simulasi)
- Minggu 7: Form, Validasi Input, dan State Sederhana
  - Form Tambah Menu dengan `GlobalKey<FormState>`
  - 4 input: TextFormField, DropdownButtonFormField, Switch
  - Validator per kolom + `AutovalidateMode.onUserInteraction`
  - State data di memori (`List<Menu>` mutable)
  - Refresh daftar via `await Navigator.push` + `setState()`
- Minggu 9: Firebase dan Login
  - Project Firebase Spark + penyedia Email/Password
  - Halaman Masuk/Daftar, cek status login, tombol Keluar
  - Pesan kesalahan dari `FirebaseAuthException.code`
  - Sesi bertahan setelah refresh
- Minggu 10: Cloud Firestore
  - Collection users, menu (+resep), bahan, penjualan dengan Security Rules `request.auth != null`
  - Tambah menu & penjualan ke Firestore; penjualan ditolak bila stok tidak cukup (transaction)
  - StreamBuilder real-time, penjualan terpisah per pengguna, data bertahan setelah refresh
- Minggu 11: CRUD lengkap
  - Ubah penjualan (halaman yang sama, mode ubah) dan hapus lewat dialog konfirmasi
  - Hanya pemilik dan hanya status Tercatat; Rules kepemilikan ter-publish
  - Stok bahan disesuaikan saat ubah dan dikembalikan saat hapus (transaction)
- Minggu 12: Alur bisnis inti
  - Menu → Penjualan → Simpan → otomatis ke Laporan → Ubah/Hapus
  - HalamanUtama satu-satunya pemilik tab; halaman anak melapor lewat callback
  - Satu sumber data untuk semua layar; konsisten ponsel & web (600 px, maks. 900 px)
