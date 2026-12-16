-- Perbaikan profil SkillMatch untuk akun Auth yang belum mempunyai baris
-- pada public.profiles. Aman dijalankan ulang (idempotent).
-- Jalankan melalui Supabase Dashboard > SQL Editor.

begin;

-- Pastikan RLS aktif dan pengguna dapat membaca serta membuat profil miliknya.
alter table public.profiles enable row level security;
grant select, insert, update on public.profiles to authenticated;

drop policy if exists profiles_read_self_recovery on public.profiles;
create policy profiles_read_self_recovery
  on public.profiles
  for select
  to authenticated
  using ((select auth.uid()) = id);

drop policy if exists profiles_insert_self_recovery on public.profiles;
create policy profiles_insert_self_recovery
  on public.profiles
  for insert
  to authenticated
  with check ((select auth.uid()) = id);

-- Trigger ini membuat profil otomatis untuk setiap akun yang baru mendaftar.
create or replace function public.skillmatch_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.profiles (id, nama_lengkap)
  values (
    new.id,
    left(
      coalesce(
        nullif(trim(new.raw_user_meta_data ->> 'nama_lengkap'), ''),
        nullif(split_part(coalesce(new.email, ''), '@', 1), ''),
        'Pengguna'
      ),
      100
    )
  )
  on conflict (id) do nothing;

  return new;
end;
$$;

revoke all on function public.skillmatch_new_user() from public, anon, authenticated;

drop trigger if exists skillmatch_on_signup on auth.users;
create trigger skillmatch_on_signup
  after insert on auth.users
  for each row
  execute function public.skillmatch_new_user();

-- Perbaiki akun yang sudah telanjur ada tetapi belum mempunyai profil.
insert into public.profiles (id, nama_lengkap)
select
  u.id,
  left(
    coalesce(
      nullif(trim(u.raw_user_meta_data ->> 'nama_lengkap'), ''),
      nullif(split_part(coalesce(u.email, ''), '@', 1), ''),
      'Pengguna'
    ),
    100
  )
from auth.users as u
left join public.profiles as p on p.id = u.id
where p.id is null
on conflict (id) do nothing;

commit;

-- Verifikasi: query ini harus mengembalikan 0 baris.
select u.id, u.email
from auth.users as u
left join public.profiles as p on p.id = u.id
where p.id is null;
