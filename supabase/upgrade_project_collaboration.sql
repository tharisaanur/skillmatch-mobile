-- SkillMatch: statistik dashboard, proyek bersama, permintaan bergabung, dan keanggotaan.
-- Jalankan SATU KALI melalui Supabase Dashboard > SQL Editor pada project yang
-- sudah memiliki public.profiles, public.skills, dan public.user_skills.
-- Skrip ini tidak menghapus data pengguna/profil/keahlian yang sudah ada.

begin;

-- -----------------------------------------------------------------------------
-- 1. Tabel proyek, anggota proyek, dan pengajuan bergabung
-- -----------------------------------------------------------------------------
create table if not exists public.projects (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null,
  nama text not null check (char_length(trim(nama)) between 1 and 100),
  deskripsi text not null check (char_length(trim(deskripsi)) between 1 and 2000),
  deadline date not null,
  kapasitas integer not null default 2 check (kapasitas between 2 and 100),
  member_count integer not null default 0 check (member_count >= 0),
  skills text[] not null default '{}',
  roles text[] not null default '{}',
  kategori text,
  status text not null default 'aktif' check (status in ('aktif', 'selesai', 'ditutup')),
  created_at timestamptz not null default now(),
  constraint projects_owner_id_fkey
    foreign key (owner_id) references public.profiles(id) on delete cascade
);

create table if not exists public.project_members (
  id uuid primary key default gen_random_uuid(),
  project_id uuid not null,
  user_id uuid not null,
  jenis_anggota text not null default 'anggota'
    check (jenis_anggota in ('pemilik', 'anggota')),
  joined_at timestamptz not null default now(),
  constraint project_members_project_id_fkey
    foreign key (project_id) references public.projects(id) on delete cascade,
  constraint project_members_user_id_fkey
    foreign key (user_id) references public.profiles(id) on delete cascade,
  constraint project_members_project_user_unique unique (project_id, user_id)
);

create table if not exists public.project_join_requests (
  id uuid primary key default gen_random_uuid(),
  project_id uuid not null,
  applicant_id uuid not null,
  status text not null default 'pending'
    check (status in ('pending', 'accepted', 'rejected')),
  created_at timestamptz not null default now(),
  reviewed_at timestamptz,
  constraint project_join_requests_project_id_fkey
    foreign key (project_id) references public.projects(id) on delete cascade,
  constraint project_join_requests_applicant_id_fkey
    foreign key (applicant_id) references public.profiles(id) on delete cascade
);

create index if not exists projects_owner_created_idx
  on public.projects(owner_id, created_at desc);
create index if not exists projects_status_created_idx
  on public.projects(status, created_at desc);
create index if not exists project_members_user_idx
  on public.project_members(user_id, joined_at desc);
create index if not exists project_join_requests_project_status_idx
  on public.project_join_requests(project_id, status, created_at desc);
create index if not exists project_join_requests_applicant_idx
  on public.project_join_requests(applicant_id, created_at desc);
create unique index if not exists project_join_requests_one_pending_per_user
  on public.project_join_requests(project_id, applicant_id)
  where status = 'pending';

-- -----------------------------------------------------------------------------
-- 2. RLS dan izin baca yang diperlukan untuk kolaborasi antar mahasiswa
-- -----------------------------------------------------------------------------
alter table public.projects enable row level security;
alter table public.project_members enable row level security;
alter table public.project_join_requests enable row level security;

-- Profil dasar (nama, prodi, semester, universitas, foto) dapat dilihat oleh
-- pengguna yang sudah masuk agar pemilik proyek dapat meninjau calon anggota.
grant select on public.profiles to authenticated;
drop policy if exists profiles_collaboration_read on public.profiles;
create policy profiles_collaboration_read
  on public.profiles for select to authenticated using (true);

-- Keahlian pengguna dibaca oleh pengguna terautentikasi untuk proses pencocokan.
grant select on public.user_skills to authenticated;
drop policy if exists user_skills_collaboration_read on public.user_skills;
create policy user_skills_collaboration_read
  on public.user_skills for select to authenticated using (true);

grant select on public.projects to authenticated;
drop policy if exists projects_authenticated_read on public.projects;
create policy projects_authenticated_read
  on public.projects for select to authenticated using (true);

grant select on public.project_members to authenticated;
drop policy if exists project_members_authenticated_read on public.project_members;
create policy project_members_authenticated_read
  on public.project_members for select to authenticated using (true);

grant select on public.project_join_requests to authenticated;
drop policy if exists project_join_requests_participant_read on public.project_join_requests;
create policy project_join_requests_participant_read
  on public.project_join_requests for select to authenticated
  using (
    applicant_id = (select auth.uid())
    or exists (
      select 1
      from public.projects p
      where p.id = project_join_requests.project_id
        and p.owner_id = (select auth.uid())
    )
  );

-- Mutasi tabel projects, project_members, dan project_join_requests dilakukan
-- melalui RPC yang memeriksa auth.uid() dan mengunci baris terkait.
revoke insert, update, delete on public.projects from anon, authenticated;
revoke insert, update, delete on public.project_members from anon, authenticated;
revoke insert, update, delete on public.project_join_requests from anon, authenticated;

-- -----------------------------------------------------------------------------
-- 3. Menjaga jumlah anggota proyek tetap sama dengan isi project_members
-- -----------------------------------------------------------------------------
create or replace function public.skillmatch_sync_project_member_count()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_project_id uuid;
begin
  if tg_op = 'DELETE' then
    v_project_id := old.project_id;
  else
    v_project_id := new.project_id;
  end if;

  update public.projects p
  set member_count = (
    select count(*)::integer
    from public.project_members pm
    where pm.project_id = v_project_id
  )
  where p.id = v_project_id;

  if tg_op = 'DELETE' then
    return old;
  end if;
  return new;
end;
$$;
revoke all on function public.skillmatch_sync_project_member_count() from public, anon, authenticated;

drop trigger if exists skillmatch_project_member_count on public.project_members;
create trigger skillmatch_project_member_count
after insert or delete on public.project_members
for each row execute function public.skillmatch_sync_project_member_count();

-- Pastikan pemilik proyek lama juga tercatat sebagai anggota pertama.
insert into public.project_members(project_id, user_id, jenis_anggota)
select p.id, p.owner_id, 'pemilik'
from public.projects p
on conflict (project_id, user_id) do nothing;

-- Sinkronkan penghitung bila tabel ini pernah berisi data sebelum migrasi.
update public.projects p
set member_count = (
  select count(*)::integer
  from public.project_members pm
  where pm.project_id = p.id
);

-- -----------------------------------------------------------------------------
-- 4. Statistik agregat dashboard (total akun Auth, tanpa membuka baris pengguna)
-- -----------------------------------------------------------------------------
create or replace function public.statistik_dashboard()
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  if auth.uid() is null then
    raise exception 'Silakan login dahulu';
  end if;

  return jsonb_build_object(
    'jumlah_pengguna', (select count(*) from auth.users),
    'jumlah_program_studi', (
      select count(distinct lower(trim(program_studi)))
      from public.profiles
      where nullif(trim(program_studi), '') is not null
    ),
    'jumlah_projek', (select count(*) from public.projects)
  );
end;
$$;
revoke all on function public.statistik_dashboard() from public, anon;
grant execute on function public.statistik_dashboard() to authenticated;

-- -----------------------------------------------------------------------------
-- 5. Membuat proyek + otomatis memasukkan pemilik sebagai anggota pertama
-- -----------------------------------------------------------------------------
create or replace function public.buat_projek(
  p_nama text,
  p_deskripsi text,
  p_deadline date,
  p_kapasitas integer,
  p_skills text[],
  p_roles text[]
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
  v_project_id uuid;
  v_kapasitas integer := greatest(coalesce(p_kapasitas, 2), 2);
begin
  if v_uid is null then raise exception 'Silakan login dahulu'; end if;
  if p_nama is null or char_length(trim(p_nama)) not between 1 and 100 then
    raise exception 'Nama proyek wajib diisi (maksimal 100 karakter)';
  end if;
  if p_deskripsi is null or char_length(trim(p_deskripsi)) not between 1 and 2000 then
    raise exception 'Deskripsi proyek wajib diisi (maksimal 2.000 karakter)';
  end if;
  if p_deadline is null or p_deadline < current_date then
    raise exception 'Tenggat proyek tidak boleh di masa lalu';
  end if;
  if v_kapasitas > 100 then raise exception 'Kapasitas maksimal 100 anggota'; end if;
  if coalesce(cardinality(p_skills), 0) > 30 or coalesce(cardinality(p_roles), 0) > 30 then
    raise exception 'Jumlah keahlian atau role terlalu banyak';
  end if;

  insert into public.projects(owner_id, nama, deskripsi, deadline, kapasitas, skills, roles)
  values (
    v_uid,
    trim(p_nama),
    trim(p_deskripsi),
    p_deadline,
    v_kapasitas,
    coalesce(p_skills, '{}'::text[]),
    coalesce(p_roles, '{}'::text[])
  )
  returning id into v_project_id;

  insert into public.project_members(project_id, user_id, jenis_anggota)
  values (v_project_id, v_uid, 'pemilik');

  return v_project_id;
end;
$$;
revoke all on function public.buat_projek(text, text, date, integer, text[], text[]) from public, anon;
grant execute on function public.buat_projek(text, text, date, integer, text[], text[]) to authenticated;

-- -----------------------------------------------------------------------------
-- 6. Mahasiswa mengajukan permintaan bergabung
-- -----------------------------------------------------------------------------
create or replace function public.ajukan_gabung_projek(p_project_id uuid)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
  v_project public.projects%rowtype;
  v_request_id uuid;
begin
  if v_uid is null then raise exception 'Silakan login dahulu'; end if;

  select * into v_project
  from public.projects
  where id = p_project_id
  for update;
  if not found then raise exception 'Proyek tidak ditemukan'; end if;
  if v_project.status <> 'aktif' then raise exception 'Proyek sudah tidak menerima anggota'; end if;
  if v_project.owner_id = v_uid then raise exception 'Pemilik proyek tidak dapat mengajukan diri'; end if;
  if exists (
    select 1 from public.project_members
    where project_id = p_project_id and user_id = v_uid
  ) then
    raise exception 'Kamu sudah menjadi anggota proyek ini';
  end if;
  if v_project.member_count >= v_project.kapasitas then
    raise exception 'Kapasitas anggota proyek sudah penuh';
  end if;

  select id into v_request_id
  from public.project_join_requests
  where project_id = p_project_id
    and applicant_id = v_uid
    and status = 'pending'
  limit 1;
  if v_request_id is not null then return v_request_id; end if;

  insert into public.project_join_requests(project_id, applicant_id, status)
  values (p_project_id, v_uid, 'pending')
  returning id into v_request_id;

  return v_request_id;
end;
$$;
revoke all on function public.ajukan_gabung_projek(uuid) from public, anon;
grant execute on function public.ajukan_gabung_projek(uuid) to authenticated;

-- -----------------------------------------------------------------------------
-- 7. Pemilik menerima/menolak. Penerimaan menambahkan anggota secara atomik.
-- -----------------------------------------------------------------------------
create or replace function public.tinjau_permintaan_gabung(
  p_permintaan_id uuid,
  p_keputusan text
)
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
  v_project_id uuid;
  v_owner_id uuid;
  v_kapasitas integer;
  v_applicant_id uuid;
  v_status text;
  v_member_count integer;
begin
  if v_uid is null then raise exception 'Silakan login dahulu'; end if;
  if p_keputusan not in ('terima', 'tolak') then
    raise exception 'Keputusan tidak valid';
  end if;

  select project_id into v_project_id
  from public.project_join_requests
  where id = p_permintaan_id;
  if v_project_id is null then raise exception 'Permintaan tidak ditemukan'; end if;

  -- Mengunci proyek mencegah dua pemilik menerima anggota terakhir bersamaan.
  select owner_id, kapasitas into v_owner_id, v_kapasitas
  from public.projects
  where id = v_project_id
  for update;
  if v_owner_id is null then raise exception 'Proyek tidak ditemukan'; end if;
  if v_owner_id <> v_uid then raise exception 'Kamu bukan pemilik proyek ini'; end if;

  select applicant_id, status into v_applicant_id, v_status
  from public.project_join_requests
  where id = p_permintaan_id and project_id = v_project_id
  for update;
  if v_status is distinct from 'pending' then
    raise exception 'Permintaan ini sudah ditinjau sebelumnya';
  end if;

  if p_keputusan = 'terima' then
    select count(*)::integer into v_member_count
    from public.project_members
    where project_id = v_project_id;
    if v_member_count >= v_kapasitas then
      raise exception 'Kapasitas proyek sudah penuh';
    end if;

    insert into public.project_members(project_id, user_id, jenis_anggota)
    values (v_project_id, v_applicant_id, 'anggota')
    on conflict (project_id, user_id) do nothing;

    update public.project_join_requests
    set status = 'accepted', reviewed_at = now()
    where id = p_permintaan_id;
    return 'accepted';
  end if;

  update public.project_join_requests
  set status = 'rejected', reviewed_at = now()
  where id = p_permintaan_id;
  return 'rejected';
end;
$$;
revoke all on function public.tinjau_permintaan_gabung(uuid, text) from public, anon;
grant execute on function public.tinjau_permintaan_gabung(uuid, text) to authenticated;

-- -----------------------------------------------------------------------------
-- 8. Aktifkan Realtime untuk angka dashboard dan notifikasi permintaan masuk
-- -----------------------------------------------------------------------------
do $$
begin
  if exists (select 1 from pg_publication where pubname = 'supabase_realtime') then
    if not exists (
      select 1 from pg_publication_tables
      where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'projects'
    ) then
      execute 'alter publication supabase_realtime add table public.projects';
    end if;
    if not exists (
      select 1 from pg_publication_tables
      where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'project_join_requests'
    ) then
      execute 'alter publication supabase_realtime add table public.project_join_requests';
    end if;
    if not exists (
      select 1 from pg_publication_tables
      where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'project_members'
    ) then
      execute 'alter publication supabase_realtime add table public.project_members';
    end if;
    if not exists (
      select 1 from pg_publication_tables
      where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'profiles'
    ) then
      execute 'alter publication supabase_realtime add table public.profiles';
    end if;
  end if;
end;
$$;

commit;
