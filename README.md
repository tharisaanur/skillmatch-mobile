# SkillMatch

**Aplikasi Mobile untuk Mendukung Kolaborasi Mahasiswa dalam Pembentukan Tim Proyek**

## Deskripsi

SkillMatch merupakan aplikasi berbasis mobile yang dikembangkan untuk membantu mahasiswa menemukan rekan tim berdasarkan keahlian dan kebutuhan proyek. Aplikasi ini bertujuan mempermudah mahasiswa dalam membangun kolaborasi untuk mengerjakan proyek akademik maupun kegiatan lainnya.

Melalui SkillMatch, mahasiswa dapat melengkapi profil dan keahlian, menjelajahi proyek, serta menemukan peluang untuk bergabung dengan tim yang sesuai.

## Tujuan

- Mempermudah mahasiswa menemukan rekan tim proyek.
- Membantu mahasiswa menampilkan keahlian yang dimiliki.
- Memudahkan pencarian proyek sesuai minat dan kemampuan.
- Mendukung proses kolaborasi antarmahasiswa.

## Teknologi yang Digunakan

- **Flutter** – Pengembangan aplikasi mobile.
- **Dart** – Bahasa pemrograman.
- **Supabase** – Backend dan pengelolaan basis data.
- **PostgreSQL** – Sistem basis data.

## Fitur Aplikasi

- Registrasi dan login pengguna.
- Pengelolaan profil mahasiswa.
- Pengisian dan pengelolaan keahlian.
- Penjelajahan proyek.
- Melihat detail proyek.
- Fitur kolaborasi dan pembentukan tim.

*Catatan: Sesuaikan daftar fitur dengan fitur yang sudah benar-benar berjalan pada aplikasi.*

## Struktur Folder

```text
skillmatch/
├── android/
├── assets/
│   └── images/
├── ios/
├── lib/
├── linux/
├── macos/
├── supabase/
├── test/
├── web/
├── windows/
├── pubspec.yaml
└── README.md
```

## Cara Menjalankan Aplikasi

1. Pastikan Flutter dan Dart sudah terpasang.
2. Clone repository:

```bash
git clone https://github.com/tharisaanur/skillmatch-mobile.git
```

3. Masuk ke folder project:

```bash
cd skillmatch-mobile
```

4. Instal dependensi:

```bash
flutter pub get
```

5. Konfigurasikan koneksi Supabase sesuai pengaturan project.

6. Jalankan aplikasi:

```bash
flutter run
```

## Pengembang

Proyek ini dikembangkan sebagai bagian dari pemenuhan tugas mata kuliah **Mobile Programming II**.

**Nama Aplikasi:** SkillMatch  
**Platform:** Mobile  
**Framework:** Flutter  
**Backend:** Supabase
