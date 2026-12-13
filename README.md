# MySaku — Pencatat Keuangan Mahasiswa

> Uang teratur, masa depan lebih baik.

![Flutter](https://img.shields.io/badge/Flutter-Android-02569B?logo=flutter&logoColor=white) ![Dart](https://img.shields.io/badge/Dart-3.7%2B-0175C2?logo=dart&logoColor=white) ![SQLite](https://img.shields.io/badge/Database-SQLite-003B57?logo=sqlite&logoColor=white) ![Architecture](https://img.shields.io/badge/Architecture-MVVM-087F72) ![Provider](https://img.shields.io/badge/State-Provider-087F72)

**Tugas Kelompok Proyek Aplikasi Flutter Offline**  
Mata kuliah Pemrograman Perangkat Bergerak · Politeknik Negeri Banyuwangi  
Pilihan A — Pencatat Keuangan Pribadi

## Tentang MySaku

MySaku membantu mahasiswa mencatat pemasukan dan pengeluaran serta memantau kondisi keuangan bulanan. Seluruh data utama disimpan secara lokal menggunakan SQLite sehingga aplikasi dapat digunakan tanpa koneksi internet, termasuk dalam mode pesawat. Aplikasi tidak menggunakan backend, API jarak jauh, login daring, atau sinkronisasi cloud.

Saldo bulanan adalah total pemasukan dikurangi total pengeluaran pada bulan terpilih, bukan saldo kumulatif sepanjang waktu.

## Fitur

- Dashboard ringkasan saldo, pemasukan, dan pengeluaran berdasarkan bulan.
- Tambah, lihat, ubah, dan hapus (CRUD) transaksi serta kategori.
- Pencarian berdasarkan catatan, nama kategori, atau nominal transaksi.
- Filter jenis transaksi dan rentang tanggal dalam bulan terpilih.
- Pengurutan berdasarkan tanggal terbaru, tanggal terlama, nominal terbesar, atau nominal terkecil.
- Validasi nominal positif, konfirmasi penghapusan, serta penanganan loading, data kosong, dan kesalahan.
- Perlindungan integritas relasi kategori dan transaksi serta migrasi SQLite dari versi 1 ke versi 2.
- Layanan ekspor transaksi bulanan ke CSV secara lokal (lapisan data).

**Catatan:** filter daftar dan pengurutan tidak mengubah ringkasan seluruh bulan terpilih. Integrasi tombol ekspor CSV pada antarmuka belum dikonfirmasi; layanan pada lapisan data telah dikembangkan. Dark mode dan ikon launcher khusus tidak dicantumkan sebagai fitur selesai.

## Teknologi

| Teknologi | Kegunaan |
| --- | --- |
| Flutter & Dart | Pengembangan aplikasi Android |
| Material Design | Antarmuka dan komponen UI |
| Provider & ChangeNotifier | Pengelolaan state dan pembaruan tampilan |
| SQLite (sqflite) | Penyimpanan data lokal |
| path | Pengelolaan lokasi file database dan ekspor |
| flutter_test | Pengujian otomatis |
| Git & GitHub | Kolaborasi, branch, commit, dan integrasi kode |

## Anggota dan pembagian kontribusi

| No. | Nama | Branch | Tanggung jawab |
| --- | --- | --- | --- |
| 1 | Taufan Alvariezi | `Alvariezi` | Inisialisasi proyek, antarmuka, integrasi, dan koordinasi repository |
| 2 | Novita Widiasari | `Novita` | Pengembangan SQLite, Repository, integritas data, dan layanan CSV |
| 3 | Meyza Gesang Pratama | `Eza` | Pengembangan ViewModel, filter tanggal, pengurutan transaksi, dan pengujian |

Branch `main` merupakan versi integrasi. Kontribusi Novita dan Gesang telah digabungkan melalui Pull Request #1 dan #2. Rincian NIM, kelas, dan kontribusi akhir dicatat pada `docs/daftar_anggota.md` berdasarkan pekerjaan aktual anggota.

- [Pull Request #1 — SQLite dan ekspor CSV](https://github.com/alvariezi/MySaku-App/pull/1)
- [Pull Request #2 — Filter tanggal dan pengurutan](https://github.com/alvariezi/MySaku-App/pull/2)
- [Riwayat Contributors](https://github.com/alvariezi/MySaku-App/graphs/contributors)

## Struktur proyek

```text
MySaku-App/
├── android/                         # Konfigurasi platform Android
├── docs/                            # Daftar anggota dan panduan video
├── lib/
│   ├── main.dart                    # Konfigurasi aplikasi dan Provider
│   ├── models/
│   │   └── finance.dart             # Model Category dan Entry
│   ├── data/
│   │   ├── app_database.dart        # Skema dan migrasi SQLite
│   │   ├── finance_repository.dart # CRUD, validasi, query
│   │   └── csv_export_service.dart  # Serialisasi dan penulisan CSV
│   ├── viewmodels/
│   │   └── finance_viewmodel.dart   # State, filter, sorting, ringkasan
│   └── views/
│       ├── home.dart                # Dashboard, transaksi, kategori
│       └── widgets/
│           └── transaction_filters.dart
├── test/
│   ├── finance_test.dart
│   ├── csv_export_test.dart
│   └── transaction_filters_test.dart
├── pubspec.yaml
├── pubspec.lock
├── setup.ps1
└── README.md
```

Struktur di atas merujuk pada kode awal dan paket pengembangan yang disiapkan. Sesuaikan bila ada perubahan nama atau lokasi file pada repository final. Apabila pembaruan splash screen telah diterapkan, `lib/views/splash_screen.dart` juga menjadi bagian lapisan View.

## Arsitektur MVVM

```mermaid
flowchart TD
    V[View: Dashboard dan Form] -->|Aksi pengguna| VM[FinanceViewModel]
    VM -->|Validasi dan permintaan data| R[FinanceRepository]
    R -->|Query dan CRUD| DB[(SQLite)]
    DB -->|Hasil operasi| R
    R -->|Data| VM
    VM -->|notifyListeners melalui Provider| V
    R -->|Data ekspor bulanan| CSV[CSV Export Service]
    CSV --> F[File CSV lokal]
```

| Lapisan | Tanggung jawab |
| --- | --- |
| Model | Mendefinisikan struktur kategori dan transaksi |
| View | Menampilkan state dan menerima aksi pengguna |
| ViewModel | Mengelola state, filter, sorting, validasi, dan ringkasan |
| Repository | Menyediakan akses data dan operasi CRUD |
| Database | Menangani penyimpanan, relasi, indeks, dan migrasi SQLite |

### Alur penyimpanan transaksi

1. Pengguna mengisi formulir dan menekan Simpan.
2. View memvalidasi input dan meneruskan data transaksi ke ViewModel.
3. ViewModel memanggil Repository untuk menyimpan transaksi.
4. Repository memvalidasi data dan menjalankan operasi SQLite.
5. ViewModel memuat ulang data, menghitung ringkasan, dan memanggil `notifyListeners()`.
6. Provider memperbarui tampilan. Jika terjadi kesalahan, aplikasi menampilkan pesan yang sesuai.

## Skema database

```mermaid
erDiagram
    CATEGORIES ||--o{ ENTRIES : memiliki
    CATEGORIES {
        INTEGER id PK
        TEXT name
        TEXT flow
    }
    ENTRIES {
        INTEGER id PK
        INTEGER category_id FK
        INTEGER amount
        TEXT entry_date
        TEXT note
    }
```

Satu kategori dapat memiliki banyak transaksi. `entries.category_id` mengacu pada `categories.id` dengan aturan `ON DELETE RESTRICT`. Nominal transaksi disimpan sebagai bilangan bulat rupiah dan harus lebih besar dari nol. Jenis transaksi (`income` atau `expense`) mengikuti kategori. Tanggal menggunakan format `YYYY-MM-DD`.

Migrasi database versi 2 menambahkan perlindungan agar jenis kategori yang sudah digunakan tidak dapat diubah. Migrasi tersebut dirancang mempertahankan data lama; verifikasi pada perangkat diperlukan. Query bulanan menggunakan rentang tanggal dari awal bulan (inklusif) sampai awal bulan berikutnya (eksklusif).

## Cara menjalankan aplikasi

### Prasyarat

- Git, Flutter SDK dengan Dart minimal 3.7, dan Android SDK.
- VS Code atau Android Studio.
- HP Android dengan USB debugging aktif atau emulator Android.

### Instalasi

```powershell
git clone https://github.com/alvariezi/MySaku-App.git
cd MySaku-App
flutter doctor
flutter pub get
flutter analyze
flutter test
flutter devices
flutter run
```

Jika beberapa perangkat tersedia, jalankan `flutter run -d ID_PERANGKAT` dengan ID Android yang ditampilkan oleh `flutter devices`.

Jika folder `android/` belum tersedia, pada Windows jalankan `powershell -ExecutionPolicy Bypass -File .\setup.ps1` sebelum `flutter pub get`. Jangan menjalankan ulang setup apabila konfigurasi platform yang dibutuhkan sudah tersedia. Nama package Dart dapat tetap `fintrack` meskipun nama produk adalah MySaku.

Koneksi internet mungkin dibutuhkan untuk mengunduh SDK dan dependency serta build pertama. Setelah terpasang, fitur utama aplikasi dirancang untuk berjalan offline.

## Pengujian otomatis

```powershell
flutter analyze
flutter test
```

| File tes | Cakupan | Jumlah yang direncanakan |
| --- | --- | ---: |
| `finance_test.dart` | Validasi nominal, CRUD/state, dan ringkasan bulanan | 3 |
| `csv_export_test.dart` | Format CSV, escaping, perlindungan formula, dan penulisan file | 4 |
| `transaction_filters_test.dart` | Filter, sorting, notifikasi state, dan saldo | 7 |
| **Total target** | | **14** |

**Hasil aktual versi awal:** `flutter analyze` tanpa masalah dan 3 tes lulus.  
**Hasil aktual setelah seluruh merge:** isi berdasarkan output terbaru `flutter analyze` dan `flutter test` sebelum dikumpulkan.

Tes ViewModel menggunakan repository in-memory dan tidak menggantikan pengujian persistensi SQLite pada HP Android.

## Hasil pengujian manual

Perangkat target: Redmi 13 5G / Android. Gunakan data contoh fiktif dan kondisi awal yang sesuai. Isi hasil aktual setelah pengujian; jangan menyatakan lulus sebelum diuji.

| ID | Skenario | Hasil yang diharapkan | Hasil aktual / status |
| --- | --- | --- | --- |
| M01 | Tambah pemasukan Rp1.500.000 | Saldo Rp1.500.000 pada bulan kosong | Belum dicatat |
| M02 | Tambah pengeluaran Rp250.000 | Saldo menjadi Rp1.250.000 | Belum dicatat |
| M03 | Edit pengeluaran menjadi Rp300.000 | Saldo menjadi Rp1.200.000 | Belum dicatat |
| M04 | Hapus pengeluaran dan konfirmasi | Saldo kembali Rp1.500.000 | Belum dicatat |
| M05 | Simpan nominal nol | Transaksi ditolak | Belum dicatat |
| M06 | Tambah, edit, dan hapus kategori yang tidak digunakan | Daftar kategori diperbarui | Belum dicatat |
| M07 | Hapus atau ubah jenis kategori yang digunakan | Operasi ditolak dan data tetap utuh | Belum dicatat |
| M08 | Ganti bulan dan gunakan filter pencarian/jenis | Daftar sesuai kriteria dan ringkasan tetap bulanan | Belum dicatat |
| M09 | Pilih rentang tanggal dan ubah urutan | Daftar sesuai rentang dan urutan | Belum dicatat |
| M10 | Force stop aplikasi, lalu buka kembali | Data tetap tersedia | Belum dicatat |
| M11 | Mode pesawat, buka aplikasi dan lakukan CRUD | Seluruh fitur utama berjalan tanpa internet | Belum dicatat |
| M12 | Upgrade database v1 ke v2 tanpa uninstall | Data lama tetap tersedia | Belum dicatat |
| M13 | Ekspor transaksi melalui layanan CSV | CSV berisi transaksi bulan terpilih | Belum dicatat |

## Dokumentasi tampilan dan video

Tambahkan screenshot asli aplikasi setelah build dan pengujian di perangkat, misalnya dashboard, tambah transaksi, kategori, filter tanggal, dan demo mode pesawat. Simpan di `docs/screenshots/` dan gunakan data fiktif. Jangan unggah informasi finansial pribadi.

**Video demonstrasi (4–6 menit):** tambahkan tautan video setelah diunggah dan pastikan dosen dapat membukanya. Video mencakup masalah pengguna, demo CRUD dan aturan bisnis, mode pesawat, persistensi setelah force stop, diagram arsitektur, dan penjelasan perubahan state.

## Repository

[github.com/alvariezi/MySaku-App](https://github.com/alvariezi/MySaku-App)

Dikembangkan sebagai proyek kelompok mata kuliah Pemrograman Perangkat Bergerak, Politeknik Negeri Banyuwangi.
