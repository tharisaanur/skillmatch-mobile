SKILLMATCH — CATATAN FITUR KOLABORASI

- Statistik Beranda dibaca dari RPC `statistik_dashboard` di Supabase.
- Pembuatan proyek menggunakan RPC `buat_projek`. Pemilik langsung menjadi anggota pertama.
- Jelajahi membaca proyek aktif dari tabel `projects`. Pengajuan gabung menggunakan RPC `ajukan_gabung_projek`.
- Notifikasi menampilkan pengajuan berstatus `pending` pada proyek milik pengguna.
- Terima/Tolak menggunakan RPC `tinjau_permintaan_gabung`. Jika diterima, pemohon dimasukkan ke tabel `project_members`; jumlah anggota proyek diperbarui oleh trigger.
- Projek Saya membaca proyek yang dibuat dan proyek yang diikuti dari Supabase. Kelola Projek menampilkan anggota aktual.
- Sebelum fitur ini digunakan, jalankan `supabase/upgrade_project_collaboration.sql` pada project Supabase yang sudah mempunyai tabel `profiles`, `skills`, dan `user_skills`.
- Lampiran dan obrolan tim masih merupakan demo lokal, belum disinkronkan ke server.
