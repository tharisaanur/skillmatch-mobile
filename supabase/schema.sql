-- Jalankan sekali pada project Supabase BARU.
begin;
create table public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  nama_lengkap text not null check (char_length(trim(nama_lengkap)) between 1 and 100),
  program_studi text,
  semester integer check (semester between 1 and 14),
  tersedia boolean not null default true,
  universitas text not null default '',
  foto_path text,
  created_at timestamptz not null default now()
);
create table public.skills (
  nama text primary key check (char_length(nama) between 1 and 50)
);
create table public.user_skills (
  user_id uuid not null references public.profiles(id) on delete cascade,
  nama text not null check (char_length(trim(nama)) between 1 and 50),
  catalog_name text references public.skills(nama),
  primary key (user_id, nama),
  check (catalog_name is null or catalog_name = nama)
);
create unique index user_skill_case_unique on public.user_skills(user_id, lower(nama));
insert into public.skills(nama) values ('UI/UX'), ('Figma'), ('Flutter'), ('Laravel'), ('Firebase'), ('Python'), ('React'), ('SQL');

alter table public.profiles enable row level security;
alter table public.skills enable row level security;
alter table public.user_skills enable row level security;
revoke all on public.profiles, public.skills, public.user_skills from anon, authenticated;
grant select, update on public.profiles to authenticated;
grant select on public.skills to anon, authenticated;
grant select, insert, delete on public.user_skills to authenticated;
create policy profile_read on public.profiles for select to authenticated using ((select auth.uid()) = id);
create policy profile_update on public.profiles for update to authenticated using ((select auth.uid()) = id) with check ((select auth.uid()) = id);
create policy skills_read on public.skills for select to anon, authenticated using (true);
create policy user_skills_read on public.user_skills for select to authenticated using ((select auth.uid()) = user_id);
create policy user_skills_insert on public.user_skills for insert to authenticated with check ((select auth.uid()) = user_id);
create policy user_skills_delete on public.user_skills for delete to authenticated using ((select auth.uid()) = user_id);

-- CREATE profil otomatis saat registrasi, termasuk bila konfirmasi email aktif.
create function public.skillmatch_new_user() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  insert into public.profiles(id, nama_lengkap)
  values (new.id, left(coalesce(nullif(trim(new.raw_user_meta_data->>'nama_lengkap'), ''), 'Pengguna'), 100));
  return new;
end;
$$;
revoke all on function public.skillmatch_new_user() from public, anon, authenticated;
create trigger skillmatch_on_signup after insert on auth.users
for each row execute function public.skillmatch_new_user();

-- Simpan penggantian daftar skill dalam satu transaksi, dengan RLS aktif.
create function public.simpan_skill(p_skills text[]) returns void
language plpgsql security invoker set search_path = '' as $$
declare
  uid uuid := auth.uid();
  jumlah integer;
begin
  if uid is null then raise exception 'Silakan login dahulu'; end if;
  if p_skills is null or cardinality(p_skills) > 30 or exists (
    select 1 from unnest(p_skills) as t(nama)
    where nama is null or char_length(trim(nama)) not between 1 and 50
  ) then raise exception 'Skill tidak valid (maksimal 30 skill, 50 karakter)'; end if;
  select count(distinct lower(trim(nama))) into jumlah from unnest(p_skills) as t(nama);
  if jumlah < 3 then raise exception 'Pilih minimal 3 skill'; end if;
  -- Kunci profil agar dua permintaan simpan dari akun yang sama tidak bertabrakan.
  perform 1 from public.profiles where id = uid for update;
  if not found then raise exception 'Profil tidak ditemukan'; end if;
  delete from public.user_skills where user_id = uid;
  insert into public.user_skills(user_id, nama, catalog_name)
  select uid, coalesce(s.nama, t.nama), s.nama
  from (select min(trim(nama)) as nama from unnest(p_skills) as x(nama) group by lower(trim(nama))) t
  left join public.skills s on lower(s.nama) = lower(t.nama);
end;
$$;
revoke all on function public.simpan_skill(text[]) from public, anon, authenticated;
grant execute on function public.simpan_skill(text[]) to authenticated;

-- Foto profil disimpan pada Supabase Storage dan dapat dibaca melalui URL publik.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('foto-profil', 'foto-profil', true, 2097152, array['image/jpeg', 'image/png'])
on conflict (id) do update set
  public = excluded.public,
  file_size_limit = excluded.file_size_limit,
  allowed_mime_types = excluded.allowed_mime_types;
create policy "Avatar SkillMatch dapat dibaca" on storage.objects
for select to anon, authenticated using (bucket_id = 'foto-profil');
create policy "Pengguna mengunggah avatarnya sendiri" on storage.objects
for insert to authenticated with check (
  bucket_id = 'foto-profil' and (storage.foldername(name))[1] = (select auth.uid())::text
);
create policy "Pengguna memperbarui avatarnya sendiri" on storage.objects
for update to authenticated using (
  bucket_id = 'foto-profil' and (storage.foldername(name))[1] = (select auth.uid())::text
) with check (
  bucket_id = 'foto-profil' and (storage.foldername(name))[1] = (select auth.uid())::text
);
create policy "Pengguna menghapus avatarnya sendiri" on storage.objects
for delete to authenticated using (
  bucket_id = 'foto-profil' and (storage.foldername(name))[1] = (select auth.uid())::text
);
commit;
