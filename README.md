# FinTrack – Keuangan Mahasiswa

Produk A | Pemrograman Perangkat Bergerak | Politeknik Negeri Banyuwangi

Aplikasi Flutter untuk mencatat pemasukan dan pengeluaran mahasiswa. Data disimpan pada SQLite di perangkat; tidak menggunakan API, login daring, atau cloud. Ringkasan menampilkan pemasukan, pengeluaran, dan saldo (pemasukan dikurangi pengeluaran) pada bulan terpilih, bukan saldo kumulatif seluruh bulan. Nominal disimpan sebagai bilangan bulat rupiah. Filter pencarian dan jenis hanya memengaruhi daftar, bukan ringkasan.

## Menjalankan proyek (Windows / Android)

Prasyarat: Flutter dengan Dart minimal 3.7, Android SDK, emulator/HP Android, dan PATH Flutter. Buka terminal di folder ini.

```powershell
flutter doctor
powershell -ExecutionPolicy Bypass -File .\setup.ps1
flutter analyze
flutter test
flutter devices
flutter run
```

`setup.ps1` membuat folder `android/` memakai template Flutter SDK lokal tanpa mengganti kode aplikasi; konfigurasi Android belum disertakan dalam ZIP awal karena SDK tidak tersedia di lingkungan pembuatannya. Untuk OS lain, jalankan `flutter create --platforms=android --project-name fintrack --no-pub <folder-baru>` di folder sementara, salin folder `android` dan `.metadata` ke proyek ini, kemudian jalankan `flutter pub get`. Instalasi SDK, dependency, dan build pertama mungkin memerlukan internet. Setelah aplikasi terpasang, fitur produk tidak memerlukan internet. Sebelum pengumpulan, sertakan konfigurasi platform hasil setup, `pubspec.lock`, dan seluruh source; jangan sertakan `build/` atau `.dart_tool/`.

## Fitur
- CRUD transaksi dan kategori, kategori awal sebagai contoh.
- Ringkasan bulanan dan filter bulan, jenis, serta pencarian catatan/kategori/nominal.
- Validasi nominal positif di form, ViewModel, repository, serta CHECK constraint di SQLite.
- Konfirmasi hapus; kategori yang masih digunakan tidak boleh dihapus atau diubah jenisnya agar histori tidak berubah.
- Loading, empty state, error, retry, serta snackbar keberhasilan/gagal.

## Arsitektur MVVM berlapis

```mermaid
flowchart TD
    A[View: tombol Simpan] --> B[FinanceViewModel: validasi dan loading]
    B --> C[FinanceRepository: simpan transaksi]
    C --> D[AppDatabase / SQLite]
    D --> C
    C --> B
    B --> E[Query ulang daftar dan kategori]
    E --> F[Hitung ringkasan dan notifyListeners]
    F --> G[Provider membangun ulang View]
```

- `lib/models/finance.dart`: model Category dan Entry serta validasi nominal.
- `lib/views/home.dart`: dashboard, kategori, form, dan interaksi UI.
- `lib/viewmodels/finance_viewmodel.dart`: state, filter, ringkasan, dan koordinasi tindakan.
- `lib/data/finance_repository.dart`: interface repository dan implementasi query SQLite.
- `lib/data/app_database.dart`: inisialisasi, skema, indeks, dan foreign key.
- `lib/main.dart`: konfigurasi Provider dan tema.

Alur tombol Simpan: View memvalidasi form dan meneruskan Entry ke ViewModel. ViewModel mengaktifkan loading, memvalidasi nominal dan memanggil Repository. Repository menjalankan insert/update ke SQLite. Jika sukses, ViewModel memuat daftar kategori dan transaksi dari bulan terkait, memanggil notifyListeners, dan Provider memperbarui UI. Jika gagal, pengguna melihat pesan kesalahan; state loading dikembalikan. Jika simpan berhasil tetapi reload gagal, layar menawarkan retry tanpa menyimpan ulang.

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

`categories`: nama tidak kosong; unik berdasarkan nama dan jenis; flow income atau expense. `entries`: amount integer > 0; tanggal YYYY-MM-DD; FK category_id mengacu ke categories.id dengan ON DELETE RESTRICT. Foreign key diaktifkan setiap koneksi database. Jenis transaksi mengikuti jenis kategori, sehingga tidak disimpan dua kali. Query bulan menggunakan tanggal awal inklusif hingga tanggal awal bulan berikutnya eksklusif.

## Pengujian otomatis

`flutter test` menjalankan tiga tes dalam `test/finance_test.dart`: aturan nominal positif, pembaruan state/ringkasan pada CRUD, dan pemisahan bulan serta efek filter. Tes memakai repository in-memory untuk mengisolasi ViewModel, bukan bukti persistensi SQLite pada Android. Status: belum dijalankan karena Flutter SDK tidak tersedia pada lingkungan pembuatan. Jalankan sendiri dan dokumentasikan output.

## Catatan hasil uji manual

Isi kolom aktual/status setelah menguji di emulator atau HP. Gunakan data fiktif. Jangan menandai lulus tanpa pengujian.

| ID | Langkah | Hasil yang diharapkan | Aktual / status |
|---|---|---|---|
| M01 | Tambah pemasukan Uang saku Rp1.500.000 | Pemasukan dan saldo Rp1.500.000 | Belum diuji |
| M02 | Tambah pengeluaran Makanan Rp250.000 | Saldo Rp1.250.000 | Belum diuji |
| M03 | Edit pengeluaran menjadi Rp300.000 | Saldo Rp1.200.000 | Belum diuji |
| M04 | Hapus pengeluaran, konfirmasi | Saldo Rp1.500.000 | Belum diuji |
| M05 | Masukkan nominal 0 | Form menolak nominal | Belum diuji |
| M06 | Buat, edit, hapus kategori yang tidak dipakai | Daftar berubah | Belum diuji |
| M07 | Hapus kategori Uang saku yang masih dipakai | Ditolak, transaksi tetap tersedia | Belum diuji |
| M08 | Pilih bulan lain dan gunakan pencarian/filter | Data bulan lain terpisah; filter tidak mengubah ringkasan | Belum diuji |
| M09 | Force stop melalui pengaturan Android, buka lagi | Data yang tersimpan tetap ada | Belum diuji |
| M10 | Aktifkan mode pesawat, buka aplikasi, tambah/lihat/edit/hapus | Semua fitur utama berfungsi | Belum diuji |

## Pengumpulan

1. Isi `docs/daftar_anggota.md` dengan data dan kontribusi nyata.
2. Rekam video 4–6 menit mengikuti `docs/panduan_video.md`, unggah dan cek akses dosen.
3. Setelah setup, tes, dan isi hasil manual, kumpulkan repositori Git atau ZIP proyek lengkap.
