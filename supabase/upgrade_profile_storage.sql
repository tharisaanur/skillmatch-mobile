-- Jalankan di Supabase SQL Editor untuk project SkillMatch yang sudah memiliki
-- tabel profiles, skills, dan user_skills.
-- Aman dijalankan ulang karena kolom/bucket diperbarui dan policy dibuat ulang.

begin;

-- Simpan informasi tambahan profil pada server agar sinkron lintas perangkat.
alter table public.profiles
  add column if not exists universitas text not null default '',
  add column if not exists foto_path text;

-- Halaman Isi Skill dapat dibuka sebelum login ketika konfirmasi email aktif.
grant select on public.skills to anon, authenticated;
drop policy if exists skills_read on public.skills;
create policy skills_read
  on public.skills for select
  to anon, authenticated
  using (true);

-- Bucket publik hanya untuk membaca avatar. Upload, ubah, dan hapus dibatasi
-- pada folder dengan nama UUID pengguna yang sedang login.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'foto-profil',
  'foto-profil',
  true,
  2097152,
  array['image/jpeg', 'image/png']
)
on conflict (id) do update set
  public = excluded.public,
  file_size_limit = excluded.file_size_limit,
  allowed_mime_types = excluded.allowed_mime_types;

drop policy if exists "Avatar SkillMatch dapat dibaca" on storage.objects;
create policy "Avatar SkillMatch dapat dibaca"
  on storage.objects for select
  to anon, authenticated
  using (bucket_id = 'foto-profil');

drop policy if exists "Pengguna mengunggah avatarnya sendiri" on storage.objects;
create policy "Pengguna mengunggah avatarnya sendiri"
  on storage.objects for insert
  to authenticated
  with check (
    bucket_id = 'foto-profil'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );

drop policy if exists "Pengguna memperbarui avatarnya sendiri" on storage.objects;
create policy "Pengguna memperbarui avatarnya sendiri"
  on storage.objects for update
  to authenticated
  using (
    bucket_id = 'foto-profil'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  )
  with check (
    bucket_id = 'foto-profil'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );

drop policy if exists "Pengguna menghapus avatarnya sendiri" on storage.objects;
create policy "Pengguna menghapus avatarnya sendiri"
  on storage.objects for delete
  to authenticated
  using (
    bucket_id = 'foto-profil'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );

commit;
