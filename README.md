# SkillMatch — skillmatch1

Project ini adalah hasil penambahan kode SkillMatch ke project Flutter `skillmatch1.zip` yang diberikan pengguna. Nama package `skillmatch1`, struktur standar Flutter, Android Gradle, iOS, web, Windows, macOS dan Linux dipertahankan. File cache dan konfigurasi SDK absolut dari komputer asal tidak disertakan; Flutter membuat ulang sesuai komputer yang digunakan. Karena itu, `android/local.properties` sengaja tidak disertakan dalam paket bersih ini.

## 1. Membuka dan menjalankan

1. Ekstrak ZIP, buka folder `skillmatch1` (yang berisi pubspec.yaml) di VS Code.
2. Gunakan Flutter SDK dengan Dart yang memenuhi `^3.11.4` sesuai project asli. Pastikan ekstensi Flutter dan Android SDK terpasang. Jalankan `flutter doctor`.
3. Ikuti bagian Supabase di bawah, lalu jalankan `flutter pub get`.
4. Jalankan `flutter devices`, pilih emulator/HP, lalu `flutter run` atau tekan F5. Untuk browser, `flutter run -d chrome`.

Tidak perlu `flutter create` atau script pembuatan Android. Folder platform sudah ada. File `pubspec.lock` asal akan diperbarui oleh `flutter pub get` untuk dependency tambahan.

## 2. Supabase

1. Buka https://supabase.com/dashboard dan buat project baru bernama skillmatch.
2. Untuk database baru, jalankan `supabase/schema.sql`. Untuk database lama yang sudah memiliki tabel `profiles`, `skills`, dan `user_skills`, jalankan `supabase/upgrade_profile_storage.sql` bila kolom universitas/foto dan bucket foto belum tersedia. Setelah struktur profil tersedia, jalankan `supabase/upgrade_project_collaboration.sql` untuk membuat tabel proyek, anggota, permintaan bergabung, fungsi statistik, kebijakan RLS, dan Realtime. Jangan jalankan `schema.sql` pada database lama yang sudah memiliki tabel tersebut.
3. Buka Connect / Settings > API Keys. Salin Project URL dan Publishable key (bukan secret key atau service_role).
4. Isi `const url` dan `const key` pada lib/main.dart. Pastikan keduanya berasal dari project Supabase yang sama dengan daftar pengguna di Authentication > Users. Akun Laravel/website lain tidak otomatis menjadi akun Supabase.
5. Authentication > Providers/Sign In > Email: pastikan email/password aktif. Jika Confirm email aktif, setelah daftar pengguna tetap memilih minimal 3 skill lebih dahulu; pilihan disimpan sementara di perangkat dan dipindahkan ke akun setelah pengguna mengonfirmasi email lalu login dengan alamat yang sama. Jika Confirm email dinonaktifkan, skill langsung tersimpan ke akun dan aplikasi kembali ke halaman login. Sesuaikan password minimum 8 karakter pada pengaturan Auth.

## 3. Android dan pengujian

Izin INTERNET sudah ditambahkan ke AndroidManifest.xml. Konfigurasi Gradle bawaan project dipertahankan. Flutter akan membuat `android/local.properties` sesuai lokasi SDK pada komputer kamu. Jalankan:

```powershell
flutter pub get
flutter analyze
flutter test
flutter run
```

Tes otomatis mencakup model profil, form login dan registrasi, serta keputusan Terima, Tolak, dan Kembali dari layar Permintaan Gabung. Jalankan dengan `flutter test`. Tes ini tidak memerlukan koneksi Supabase. Alur dengan Supabase tetap perlu diuji memakai akun uji.

## 4. Alur dan file

- `main.dart`: koneksi Supabase dan tema.
- `models/profil.dart`: model dan fromJson.
- `services/auth_service.dart`: daftar, masuk, keluar, penjelasan error autentikasi, dan penyimpanan sementara keahlian sebelum verifikasi email.
- `services/profil_service.dart`: SELECT, simpan pilihan skill via RPC, UPDATE profil, unggah foto ke Supabase Storage, dan simpan universitas.
- `pages/auth_gate.dart`: mengatur alur registrasi → isi skill → login, menerapkan skill tertunda setelah login, dan menentukan halaman berdasarkan sesi.
- `pages/login_page.dart`: form login, tampil/sembunyikan password, ingat sesi.
- `pages/register_page.dart`: form daftar dan validasi.
- `pages/skill_page.dart`: pilih/tambah/hapus pilihan keahlian, minimal tiga.
- `pages/home_page.dart`: beranda, statistik langsung dari Supabase, badge notifikasi, dan navigasi bawah.
- `widgets/ui.dart`: komponen form, tema dan tombol reusable.

Tabel profil: `profiles`, `skills`, `user_skills`. Tabel kolaborasi ditambahkan oleh `upgrade_project_collaboration.sql`: `projects`, `project_members`, dan `project_join_requests`. `auth.users` dikelola Supabase; password tidak disimpan di `public.profiles`. Statistik Beranda berasal dari fungsi `statistik_dashboard`: total akun pada `auth.users`, jumlah nama program studi unik, dan total proyek di `projects`. Proyek dibuat melalui RPC `buat_projek`; pengajuan dikirim melalui `ajukan_gabung_projek`; keputusan pemilik diproses oleh `tinjau_permintaan_gabung`. Ketika diterima, fungsi tersebut memasukkan pemohon ke `project_members` dalam transaksi yang sama. Trigger menjaga `projects.member_count` tetap sesuai jumlah anggota. RLS membatasi perubahan melalui fungsi yang memeriksa pengguna aktif. Untuk menampilkan profil calon anggota dan pencocokan, profil dasar serta skill dapat dibaca pengguna yang sudah login. Notifikasi membaca permintaan berstatus `pending` untuk proyek milik pengguna. Realtime diaktifkan untuk tabel proyek, anggota, profil, dan permintaan.

## 5. Pengujian manual

1. Registrasi nama, email, password minimal 8 karakter huruf+angka, dan konfirmasi password. Centang persetujuan demo.
2. Setelah registrasi, halaman Isi Skill tampil sebelum halaman login. Pilih minimal tiga keahlian. Jika Confirm email aktif, keahlian disimpan sementara; konfirmasi email lalu login dengan email yang sama agar pilihan dipindahkan ke akun. Jika Confirm email nonaktif, keahlian langsung disimpan lalu aplikasi kembali ke halaman login.
3. Pastikan setelah login pengguna diarahkan ke Beranda dan nama profil berasal dari database.
4. Buka Profil > Edit Profil > Kelola Keahlian. Ubah pilihan, simpan perubahan profil, lalu cek di Table Editor > user_skills.
5. Ubah nama, program studi, semester, universitas, status pencarian tim, keahlian, atau foto dari Edit Profil. Data profil dan universitas tersimpan di tabel `profiles`, keahlian di `user_skills`, dan foto di bucket Storage `foto-profil`.
6. Keluar lalu login ulang. Akun lengkap langsung ke Beranda. Jika Ingat saya tidak dicentang, aplikasi menghapus sesi lokal saat cold start berikutnya (bukan saat sekadar masuk background).
7. Buat akun kedua dan pastikan skill/nama milik akun pertama tidak tampil.
8. Buat proyek dengan akun A melalui Projek Saya > Buat Projek. Proyek disimpan ke Supabase dan pemilik otomatis tercatat sebagai anggota pertama.
9. Buka SkillMatch di browser/perangkat lain dengan akun B. Masuk ke Jelajahi, pilih proyek akun A, lalu Ajukan Gabung.
10. Kembali ke akun A. Ikon lonceng menampilkan jumlah permintaan baru. Buka Notifikasi, pilih permintaan, lalu Terima atau Tolak.
11. Jika diterima, cek Kelola Projek pada akun A: nama akun B tampil pada daftar Anggota Tim dan jumlah anggota bertambah. Pada akun B, buka Projek Saya > Projek Diikuti; proyek tersebut akan tampil setelah status keanggotaan tersinkron.
12. Coba pengajuan kedua, pilih Tolak, dan pastikan pemohon tidak masuk ke Projek Diikuti.

## 6. Batasan versi

- Statistik menghitung total semua akun/proyek yang tercatat dan jumlah program studi unik yang terisi pada profil. Angka akan berubah setelah data Supabase berubah.
- Proyek, daftar anggota, dan permintaan bergabung tersinkron melalui Supabase. Permintaan yang belum ditinjau muncul pada Notifikasi pemilik proyek. Keputusan Terima/Tolak disimpan pada database.
- Proyek yang sebelumnya hanya tersimpan secara lokal pada versi aplikasi lama tidak otomatis dipindahkan ke Supabase. Buat ulang proyek tersebut melalui versi ini atau lakukan migrasi data terpisah.
- Lampiran proyek dan obrolan tim pada Kelola Projek masih berupa demo lokal; fitur tersebut belum disinkronkan ke Supabase.
- `upgrade_project_collaboration.sql` memberi izin baca profil dasar dan keahlian kepada pengguna terautentikasi untuk mendukung peninjauan calon anggota dan pencocokan. Jangan menyimpan data sensitif di kolom profil yang bisa dibaca pengguna lain.
- Pengujian otomatis tidak menjalankan migrasi atau menguji akun Supabase sungguhan. Jalankan pengujian manual dengan minimal dua akun setelah migrasi.

Referensi: Modul Mobile Programming UBSI 2024 (hlm. 5, 15–20, 26–27, 42–47), Langkah Supabase CRUD (struktur models/pages/services dan RLS), dokumentasi https://supabase.com/docs/guides/getting-started/quickstarts/flutter dan https://supabase.com/docs/guides/auth/managing-user-data .
