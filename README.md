# Muslim Habbit

Aplikasi pendamping ibadah dan pembentukan kebiasaan Islami berbasis
Android yang dikembangkan menggunakan Flutter dan Dart.

## Daftar Isi

-   [Fitur Utama](#fitur-utama)
-   [Teknologi](#teknologi)
-   [Arsitektur Sistem](#arsitektur-sistem)
-   [Struktur Folder](#struktur-folder)
-   [API dan Layanan](#api-dan-layanan)
-   [Penyimpanan Data](#penyimpanan-data)
-   [Persiapan dan Menjalankan
    Project](#persiapan-dan-menjalankan-project)
-   [Build APK](#build-apk)
-   [Keamanan](#keamanan)

## Fitur Utama

Berdasarkan dokumentasi sistem, Muslim Habbit menyediakan: - **Home**
--- ringkasan aktivitas dan informasi harian. - **Habit Ibadah** ---
pencatatan kebiasaan ibadah dan pemantauan progres. - **Al-Qur'an** ---
daftar surah, ayat, terjemahan, tafsir, bookmark, dan sesi membaca. -
**Dzikir dan Doa** --- bacaan dzikir dan doa. - **Jadwal Salat dan
Azan** --- jadwal salat, pengingat, dan audio azan. - **Arah Kiblat**
--- bantuan penentuan arah kiblat melalui lokasi/sensor perangkat. -
**Puasa** --- informasi kalender dan jadwal puasa serta target puasa. -
**AI Companion** --- chatbot pendamping berbasis Google Gemini. -
**Komunitas**, **Profil**, dan **Maskot** --- fitur interaksi,
pengaturan pengguna, dan pendamping visual.

Ketersediaan dan perilaku setiap fitur mengikuti implementasi source
code project.

## Teknologi

  -----------------------------------------------------------------------
  Teknologi                           Fungsi
  ----------------------------------- -----------------------------------
  Flutter 3.27.x                      Framework antarmuka aplikasi.

  Dart 3.7.x                          Bahasa utama untuk UI, logika,
                                      Provider, dan service.

  Kotlin                              Kode native Android, termasuk
                                      komponen/widget Android tertentu.

  XML                                 Resource, konfigurasi, atau layout
                                      komponen native Android.

  JSON                                Format pertukaran data API dan
                                      serialisasi data.

  Provider 6.1.5                      State management untuk
                                      menghubungkan data dan UI.

  SharedPreferences                   Penyimpanan lokal key-value pada
                                      perangkat.

  Firebase Core / Authentication      Inisialisasi Firebase dan
                                      autentikasi pengguna.

  Cloud Firestore                     Database cloud untuk
                                      penyimpanan/sinkronisasi data.

  http                                Mengirim request HTTP ke API.

  just_audio                          Pemutaran audio sesuai
                                      implementasi.

  geolocator / flutter_compass        Akses lokasi dan sensor kompas.

  flutter_local_notifications /       Notifikasi lokal dan penjadwalan.
  timezone                            

  home_widget / workmanager           Integrasi widget Android dan
                                      pekerjaan latar belakang.

  speech_to_text                      Pengenalan ucapan menjadi teks;
                                      dokumentasi mencatatnya untuk
                                      latihan hafalan.

  google_fonts / intl /               Font, format tanggal/bahasa, dan
  flutter_animate                     animasi.

  flutter_dotenv                      Membaca konfigurasi lingkungan
                                      seperti `.env`.
  -----------------------------------------------------------------------

## Arsitektur Sistem

Alur umum aplikasi:

``` text
Pengguna
   |
   v
Screen / Presentation
   |
   v
Provider
   |
   v
Service
   |
   +------> API eksternal
   +------> SharedPreferences
   +------> Firebase / Cloud Firestore
   |
   v
Model / Data
   |
   v
Provider memperbarui tampilan
```

-   **Presentation** menampilkan halaman dan menerima interaksi
    pengguna.
-   **Provider** mengelola state/data yang dipakai UI.
-   **Service** menjalankan proses, pemanggilan API, penyimpanan, audio,
    dan notifikasi.
-   **Model** membentuk struktur data agar konsisten.
-   **API/Storage** menjadi sumber atau tujuan data.

### Contoh alur fitur Al-Qur'an

``` text
quran_screen.dart / surah_detail_screen.dart
                 |
                 v
           QuranProvider
                 |
                 v
       quran_service.dart
                 |
                 v
              Equran.id
                 |
                 v
    SurahItem / SurahDetail / AyahItem
                 |
                 v
       Provider memperbarui UI
```

### Contoh alur jadwal salat dan widget

``` text
sholat_screen.dart / home_screen.dart
                 |
                 v
        PrayerTimeProvider
                 |
                 v
     prayer_time_service.dart
                 |
                 v
             MyQuran v3
                 |
                 v
          PrayerSchedule
                 |
                 v
 adzan_service.dart / smart_notification_service.dart
                 |
                 v
 widget_update_service.dart / PrayerWidgetProvider.kt
```

### Contoh alur fitur puasa

``` text
puasa_screen.dart / tambah_puasa_screen.dart
                 |
                 v
          FastingProvider
                 |
                 v
        fasting_api_service.dart
                 |
                 v
           AhmadSanusi API
                 |
                 v
 FastingPlan / JadwalPuasaDayItem
                 |
                 v
           StorageService
```

## Struktur Folder

``` text
MUSLIMHABIT/
├── android/          # Kode dan konfigurasi native Android (Kotlin, XML, Manifest)
├── assets/           # Gambar, ikon, ilustrasi, dan audio
├── lib/
│   ├── core/         # Tema, warna, utilitas, dan fungsi umum
│   ├── models/       # Struktur/model data
│   ├── providers/    # Pengelolaan state dan data
│   ├── services/     # API, storage, audio, notifikasi, dan proses teknis
│   ├── presentation/ # Halaman dan tampilan aplikasi
│   ├── features/     # Modul khusus seperti AI Companion dan maskot
│   └── main.dart     # Titik awal aplikasi
├── test/             # Pengujian otomatis jika tersedia
├── pubspec.yaml      # Dependency, aset, dan font Flutter
├── .env              # Konfigurasi lingkungan; jangan bagikan jika berisi rahasia
└── README.md         # Dokumentasi project
```

## API dan Layanan

API yang tercantum pada dokumentasi teknis:

  ----------------------------------------------------------------------------------------------------------------------------------------
  API / Layanan           Endpoint / akses                                                                         Kegunaan
  ----------------------- ---------------------------------------------------------------------------------------- -----------------------
  Equran.id v2            `GET https://equran.id/api/v2/surat`                                                     Daftar surah.

  Equran.id v2            `GET https://equran.id/api/v2/surat/{nomor}`                                             Detail surah dan ayat.

  Equran.id v2            `GET https://equran.id/api/v2/tafsir/{nomor}`                                            Tafsir surah.

  MyQuran v3              `GET https://api.myquran.com/v3/sholat/jadwal/{id}/today`                                Jadwal salat
                                                                                                                   berdasarkan ID wilayah.

  MyQuran v3              `GET https://api.myquran.com/v3/sholat/kabkota/cari/{query}`                             Pencarian ID
                                                                                                                   kabupaten/kota.

  MyQuran Hadis Arbain    `GET https://api.myquran.com/v2/hadits/arbain/acak`                                      Hadis Arbain acak.

  AhmadSanusi             `GET https://api.ahmadsanusi.com/v1/kalender/hari-ini`                                   Informasi kalender
                                                                                                                   Islam hari ini.

  AhmadSanusi             `GET https://api.ahmadsanusi.com/v1/kalender/puasa?bulan={m}&tahun={y}`                  Jadwal puasa
                                                                                                                   berdasarkan bulan dan
                                                                                                                   tahun.

  Google Gemini           `POST https://generativelanguage.googleapis.com/v1beta/models/{model}:generateContent`   Pemrosesan pertanyaan
                                                                                                                   AI Companion.

  Firebase Authentication Firebase SDK                                                                             Login email/password
                                                                                                                   dan Google Sign-In.

  Firebase Cloud          Firebase SDK                                                                             Penyimpanan dan
  Firestore                                                                                                        sinkronisasi data
                                                                                                                   cloud.
  ----------------------------------------------------------------------------------------------------------------------------------------

Firebase Authentication dan Cloud Firestore diakses melalui Firebase
SDK, bukan endpoint REST pada tabel di atas. Jangan menaruh API key,
token, atau password dalam README publik.

## Penyimpanan Data

### SharedPreferences (lokal)

Menyimpan data sederhana pada perangkat, seperti preferensi, progres,
cache, dan data tertentu yang digunakan aplikasi. Data lokal tidak
otomatis berpindah ke perangkat lain dan dapat hilang ketika data
aplikasi dihapus atau aplikasi di-uninstall, kecuali sudah dicadangkan
atau disinkronkan ke layanan lain.

### Cloud Firestore (cloud)

Menyimpan atau menyinkronkan data tertentu melalui akun pengguna sesuai
implementasi aplikasi. Akses data harus diatur dengan Firebase Security
Rules agar pengguna hanya dapat mengakses data miliknya.

## Persiapan dan Menjalankan Project

Pastikan Flutter SDK, Android SDK/toolchain, dan perangkat Android atau
emulator sudah tersedia.

Periksa instalasi:

``` bash
flutter --version
flutter doctor -v
```

Buka terminal pada folder utama project (folder yang berisi
`pubspec.yaml`). Contoh Windows:

``` powershell
cd D:\PROJECT\MUSLIMHABIT
```

Ambil dependency:

``` bash
flutter pub get
```

Lihat perangkat yang tersedia:

``` bash
flutter devices
```

Jalankan aplikasi:

``` bash
flutter run
```

Jika ada beberapa perangkat, pilih salah satunya:

``` bash
flutter run -d <device_id>
```

## Build APK

Jalankan dari folder utama project:

``` bash
flutter clean
flutter pub get
flutter build apk --release
```

Jika build berhasil, APK biasanya tersedia di:

``` text
build/app/outputs/flutter-apk/app-release.apk
```

Sebelum membagikan APK, uji aplikasi pada perangkat Android dan pastikan
konfigurasi release signing sudah benar dan aman.

## Keamanan

-   Jangan memasukkan API key, token, password, atau kredensial Firebase
    ke README.
-   Jangan membagikan `.env` jika berisi informasi rahasia.
-   Pastikan Firebase Security Rules membatasi akses berdasarkan UID
    pengguna.
-   Simpan konfigurasi release signing dengan aman.
-   Jangan mengunggah file rahasia ke repository publik.

## Catatan Dokumentasi

README ini dirangkum berdasarkan dokumen **Ringkasan Teknis Sistem
Aplikasi Muslim Habbit**, yang disusun dari dokumentasi sistem project.
Nama file, versi package, endpoint, dan implementasi fitur dapat berubah
mengikuti source code terbaru. Periksa kembali `pubspec.yaml`,
konfigurasi project, dan source code sebelum menggunakan README ini
sebagai acuan rilis.
