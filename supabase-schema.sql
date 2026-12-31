-- =====================================================================
-- LMS Magang SMK Wahana Karya Surabaya — skema database (Supabase)
-- =====================================================================
-- CARA PAKAI
--   1. Buat project baru di https://supabase.com (region Singapore).
--   2. Buka menu SQL Editor -> New query (tab baru, jangan menimpa
--      query lama), tempel SELURUH isi file ini, klik Run.
--   3. Authentication -> Providers -> Email: aktifkan.
--      Matikan "Allow new users to sign up" bila akun hanya dibuat
--      admin lewat undangan (disarankan).
--   4. Authentication -> Users -> Invite user: undang email admin.
--      Admin membuka tautan email, membuat password, lalu masuk.
--   5. Jadikan user pertama itu admin (SQL Editor, tab baru):
--        update public.profiles set role = 'admin'
--        where email = 'email-admin@sekolah.sch.id';
--   6. Isi config.js dengan Project URL + publishable key (anon),
--      lalu deploy ulang. JANGAN memakai secret/service_role key.
--
-- KEAMANAN
--   - Semua tabel memakai Row Level Security (RLS). Publishable key
--     aman ditaruh di config.js karena akses data dibatasi policy.
--   - Siswa hanya bisa membaca/menulis data miliknya sendiri.
--   - Guru membaca data siswa di kelasnya (profiles.kelas sama dengan
--     kelas guru) dan mengelola materi/kuis/penilaian buatannya.
--   - Materi, kuis, dan soal bisa dibaca semua user yang sudah login
--     (penyaringan kelas/jurusan dilakukan tampilan aplikasi).
--   - Admin bisa mengakses semuanya.
--   - Foto jurnal disimpan di bucket PRIVAT "foto-jurnal"; siswa hanya
--     bisa mengunggah/membaca folder miliknya (path diawali uid),
--     guru kelasnya dan admin bisa membaca.
--   - Kelas TIDAK diisi contoh: tabel kelas kosong, admin menambah
--     kelas dari menu Admin di aplikasi.
--
-- LANGKAH UJI SETELAH RUN
--   1. Undang 1 admin, 1 guru, 1 siswa; buat password dari email.
--   2. Jadikan admin (langkah 5 di atas), masuk sebagai admin,
--      tambahkan kelas, atur role/kelas/jurusan guru dan siswa.
--   3. Masuk sebagai guru: buat materi + kuis, beri penilaian.
--   4. Masuk sebagai siswa: tandai materi selesai, isi jurnal + foto,
--      absensi GPS, laporan mingguan, kerjakan kuis.
--   5. Cek rekap guru terisi, ekspor CSV, dan cetak PDF.
--   6. Uji negatif: siswa tidak bisa melihat jurnal siswa lain
--      (policy RLS menolaknya di level database).
-- =====================================================================

create extension if not exists pgcrypto;

-- ---------------------------------------------------------------------
-- Tabel
-- ---------------------------------------------------------------------
create table if not exists public.profiles (
  id         uuid primary key references auth.users (id) on delete cascade,
  email      text not null default '',
  nama       text not null default '',
  role       text not null default 'siswa' check (role in ('admin', 'guru', 'siswa')),
  kelas      text not null default '',
  jurusan    text not null default '',
  created_at timestamptz not null default now()
);

create table if not exists public.kelas (
  id         uuid primary key default gen_random_uuid(),
  nama       text not null unique,
  jurusan    text not null default '',
  created_at timestamptz not null default now()
);

create table if not exists public.materi (
  id         uuid primary key default gen_random_uuid(),
  judul      text not null,
  isi        text not null default '',
  link       text not null default '',
  kelas      text not null default '',
  jurusan    text not null default '',
  guru_id    uuid references public.profiles (id) on delete set null,
  created_at timestamptz not null default now()
);

create table if not exists public.materi_selesai (
  siswa_id   uuid not null references public.profiles (id) on delete cascade,
  materi_id  uuid not null references public.materi (id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (siswa_id, materi_id)
);

create table if not exists public.jurnal (
  id         uuid primary key default gen_random_uuid(),
  siswa_id   uuid not null references public.profiles (id) on delete cascade,
  tanggal    date not null default current_date,
  kegiatan   text not null,
  kendala    text not null default '',
  foto_path  text not null default '',
  created_at timestamptz not null default now()
);

create table if not exists public.absensi (
  id         uuid primary key default gen_random_uuid(),
  siswa_id   uuid not null references public.profiles (id) on delete cascade,
  tanggal    date not null default current_date,
  jam_masuk  time,
  jam_pulang time,
  lat        double precision,
  lng        double precision,
  akurasi    double precision,
  created_at timestamptz not null default now(),
  unique (siswa_id, tanggal)
);

create table if not exists public.laporan_mingguan (
  id         uuid primary key default gen_random_uuid(),
  siswa_id   uuid not null references public.profiles (id) on delete cascade,
  minggu     text not null,
  ringkasan  text not null,
  capaian    text not null default '',
  created_at timestamptz not null default now()
);

create table if not exists public.kuis (
  id         uuid primary key default gen_random_uuid(),
  judul      text not null,
  kelas      text not null default '',
  jurusan    text not null default '',
  materi_id  uuid references public.materi (id) on delete set null,
  guru_id    uuid references public.profiles (id) on delete set null,
  created_at timestamptz not null default now()
);

create table if not exists public.soal (
  id         uuid primary key default gen_random_uuid(),
  kuis_id    uuid not null references public.kuis (id) on delete cascade,
  pertanyaan text not null,
  pilihan    jsonb not null default '[]'::jsonb,
  jawaban    int not null check (jawaban between 0 and 3),
  created_at timestamptz not null default now()
);

create table if not exists public.hasil_kuis (
  id         uuid primary key default gen_random_uuid(),
  siswa_id   uuid not null references public.profiles (id) on delete cascade,
  kuis_id    uuid not null references public.kuis (id) on delete cascade,
  nilai      int not null check (nilai between 0 and 100),
  jawaban    jsonb not null default '[]'::jsonb,
  created_at timestamptz not null default now()
);

create table if not exists public.penilaian (
  id         uuid primary key default gen_random_uuid(),
  siswa_id   uuid not null references public.profiles (id) on delete cascade,
  guru_id    uuid references public.profiles (id) on delete set null,
  nilai      int not null check (nilai between 0 and 100),
  catatan    text not null default '',
  created_at timestamptz not null default now()
);

create index if not exists idx_jurnal_siswa    on public.jurnal (siswa_id, tanggal desc);
create index if not exists idx_absensi_siswa   on public.absensi (siswa_id, tanggal desc);
create index if not exists idx_laporan_siswa   on public.laporan_mingguan (siswa_id);
create index if not exists idx_soal_kuis       on public.soal (kuis_id);
create index if not exists idx_hasil_siswa     on public.hasil_kuis (siswa_id);
create index if not exists idx_penilaian_siswa on public.penilaian (siswa_id);
create index if not exists idx_profiles_kelas  on public.profiles (kelas, role);

-- ---------------------------------------------------------------------
-- Fungsi bantu (security definer agar tidak rekursif dengan RLS)
-- ---------------------------------------------------------------------
create or replace function public.my_role()
returns text
language sql stable security definer set search_path = public
as $$ select role from public.profiles where id = auth.uid() $$;

create or replace function public.my_kelas()
returns text
language sql stable security definer set search_path = public
as $$ select kelas from public.profiles where id = auth.uid() $$;

create or replace function public.is_admin()
returns boolean
language sql stable security definer set search_path = public
as $$ select coalesce((select role = 'admin' from public.profiles where id = auth.uid()), false) $$;

-- Guru boleh melihat data siswa yang kelasnya sama dengan kelas guru.
create or replace function public.guru_bisa_lihat_siswa(p_siswa uuid)
returns boolean
language sql stable security definer set search_path = public
as $$
  select exists (
    select 1 from public.profiles s
    where s.id = p_siswa and s.role = 'siswa'
      and public.my_role() = 'guru'
      and coalesce(public.my_kelas(), '') <> ''
      and s.kelas = public.my_kelas()
  )
$$;

-- Profil otomatis saat akun Auth dibuat/diundang.
create or replace function public.handle_new_user()
returns trigger
language plpgsql security definer set search_path = public
as $$
begin
  insert into public.profiles (id, email, nama, role)
  values (
    new.id,
    coalesce(new.email, ''),
    coalesce(new.raw_user_meta_data ->> 'nama', split_part(coalesce(new.email, ''), '@', 1)),
    'siswa'
  )
  on conflict (id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- ---------------------------------------------------------------------
-- Row Level Security
-- ---------------------------------------------------------------------
alter table public.profiles         enable row level security;
alter table public.kelas            enable row level security;
alter table public.materi           enable row level security;
alter table public.materi_selesai   enable row level security;
alter table public.jurnal           enable row level security;
alter table public.absensi          enable row level security;
alter table public.laporan_mingguan enable row level security;
alter table public.kuis             enable row level security;
alter table public.soal             enable row level security;
alter table public.hasil_kuis       enable row level security;
alter table public.penilaian        enable row level security;

-- profiles: diri sendiri, admin, guru melihat siswa kelasnya,
-- dan nama guru/admin boleh dibaca user login (untuk label pembuat).
drop policy if exists profiles_select on public.profiles;
create policy profiles_select on public.profiles for select to authenticated
  using (id = auth.uid() or public.is_admin() or role in ('guru', 'admin')
         or public.guru_bisa_lihat_siswa(id));
drop policy if exists profiles_insert on public.profiles;
create policy profiles_insert on public.profiles for insert to authenticated
  with check (id = auth.uid() or public.is_admin());
drop policy if exists profiles_update on public.profiles;
create policy profiles_update on public.profiles for update to authenticated
  using (public.is_admin()) with check (public.is_admin());
drop policy if exists profiles_delete on public.profiles;
create policy profiles_delete on public.profiles for delete to authenticated
  using (public.is_admin());

-- kelas: semua user login membaca, admin mengelola.
drop policy if exists kelas_select on public.kelas;
create policy kelas_select on public.kelas for select to authenticated using (true);
drop policy if exists kelas_write on public.kelas;
create policy kelas_write on public.kelas for all to authenticated
  using (public.is_admin()) with check (public.is_admin());

-- materi: semua user login membaca; guru mengelola miliknya, admin semua.
drop policy if exists materi_select on public.materi;
create policy materi_select on public.materi for select to authenticated using (true);
drop policy if exists materi_insert on public.materi;
create policy materi_insert on public.materi for insert to authenticated
  with check (public.is_admin() or (public.my_role() = 'guru' and guru_id = auth.uid()));
drop policy if exists materi_update on public.materi;
create policy materi_update on public.materi for update to authenticated
  using (public.is_admin() or guru_id = auth.uid())
  with check (public.is_admin() or guru_id = auth.uid());
drop policy if exists materi_delete on public.materi;
create policy materi_delete on public.materi for delete to authenticated
  using (public.is_admin() or guru_id = auth.uid());

-- materi_selesai: siswa miliknya; guru kelasnya dan admin membaca.
drop policy if exists selesai_select on public.materi_selesai;
create policy selesai_select on public.materi_selesai for select to authenticated
  using (siswa_id = auth.uid() or public.is_admin() or public.guru_bisa_lihat_siswa(siswa_id));
drop policy if exists selesai_insert on public.materi_selesai;
create policy selesai_insert on public.materi_selesai for insert to authenticated
  with check (siswa_id = auth.uid());
drop policy if exists selesai_delete on public.materi_selesai;
create policy selesai_delete on public.materi_selesai for delete to authenticated
  using (siswa_id = auth.uid() or public.is_admin());

-- jurnal / absensi / laporan: pola yang sama.
drop policy if exists jurnal_select on public.jurnal;
create policy jurnal_select on public.jurnal for select to authenticated
  using (siswa_id = auth.uid() or public.is_admin() or public.guru_bisa_lihat_siswa(siswa_id));
drop policy if exists jurnal_insert on public.jurnal;
create policy jurnal_insert on public.jurnal for insert to authenticated
  with check (siswa_id = auth.uid());
drop policy if exists jurnal_update on public.jurnal;
create policy jurnal_update on public.jurnal for update to authenticated
  using (siswa_id = auth.uid() or public.is_admin())
  with check (siswa_id = auth.uid() or public.is_admin());
drop policy if exists jurnal_delete on public.jurnal;
create policy jurnal_delete on public.jurnal for delete to authenticated
  using (siswa_id = auth.uid() or public.is_admin());

drop policy if exists absensi_select on public.absensi;
create policy absensi_select on public.absensi for select to authenticated
  using (siswa_id = auth.uid() or public.is_admin() or public.guru_bisa_lihat_siswa(siswa_id));
drop policy if exists absensi_insert on public.absensi;
create policy absensi_insert on public.absensi for insert to authenticated
  with check (siswa_id = auth.uid());
drop policy if exists absensi_update on public.absensi;
create policy absensi_update on public.absensi for update to authenticated
  using (siswa_id = auth.uid() or public.is_admin())
  with check (siswa_id = auth.uid() or public.is_admin());
drop policy if exists absensi_delete on public.absensi;
create policy absensi_delete on public.absensi for delete to authenticated
  using (siswa_id = auth.uid() or public.is_admin());

drop policy if exists laporan_select on public.laporan_mingguan;
create policy laporan_select on public.laporan_mingguan for select to authenticated
  using (siswa_id = auth.uid() or public.is_admin() or public.guru_bisa_lihat_siswa(siswa_id));
drop policy if exists laporan_insert on public.laporan_mingguan;
create policy laporan_insert on public.laporan_mingguan for insert to authenticated
  with check (siswa_id = auth.uid());
drop policy if exists laporan_update on public.laporan_mingguan;
create policy laporan_update on public.laporan_mingguan for update to authenticated
  using (siswa_id = auth.uid() or public.is_admin())
  with check (siswa_id = auth.uid() or public.is_admin());
drop policy if exists laporan_delete on public.laporan_mingguan;
create policy laporan_delete on public.laporan_mingguan for delete to authenticated
  using (siswa_id = auth.uid() or public.is_admin());

-- kuis & soal: semua user login membaca; guru mengelola miliknya.
drop policy if exists kuis_select on public.kuis;
create policy kuis_select on public.kuis for select to authenticated using (true);
drop policy if exists kuis_insert on public.kuis;
create policy kuis_insert on public.kuis for insert to authenticated
  with check (public.is_admin() or (public.my_role() = 'guru' and guru_id = auth.uid()));
drop policy if exists kuis_update on public.kuis;
create policy kuis_update on public.kuis for update to authenticated
  using (public.is_admin() or guru_id = auth.uid())
  with check (public.is_admin() or guru_id = auth.uid());
drop policy if exists kuis_delete on public.kuis;
create policy kuis_delete on public.kuis for delete to authenticated
  using (public.is_admin() or guru_id = auth.uid());

drop policy if exists soal_select on public.soal;
create policy soal_select on public.soal for select to authenticated using (true);
drop policy if exists soal_write on public.soal;
create policy soal_write on public.soal for all to authenticated
  using (public.is_admin() or exists (
           select 1 from public.kuis k where k.id = soal.kuis_id and k.guru_id = auth.uid()))
  with check (public.is_admin() or exists (
           select 1 from public.kuis k where k.id = soal.kuis_id and k.guru_id = auth.uid()));

-- hasil_kuis: siswa menulis/membaca miliknya; guru kelasnya membaca.
drop policy if exists hasil_select on public.hasil_kuis;
create policy hasil_select on public.hasil_kuis for select to authenticated
  using (siswa_id = auth.uid() or public.is_admin() or public.guru_bisa_lihat_siswa(siswa_id));
drop policy if exists hasil_insert on public.hasil_kuis;
create policy hasil_insert on public.hasil_kuis for insert to authenticated
  with check (siswa_id = auth.uid());
drop policy if exists hasil_delete on public.hasil_kuis;
create policy hasil_delete on public.hasil_kuis for delete to authenticated
  using (public.is_admin());

-- penilaian: guru menulis untuk siswa kelasnya (atau admin);
-- siswa membaca penilaiannya sendiri.
drop policy if exists penilaian_select on public.penilaian;
create policy penilaian_select on public.penilaian for select to authenticated
  using (siswa_id = auth.uid() or guru_id = auth.uid() or public.is_admin()
         or public.guru_bisa_lihat_siswa(siswa_id));
drop policy if exists penilaian_insert on public.penilaian;
create policy penilaian_insert on public.penilaian for insert to authenticated
  with check (public.is_admin()
              or (public.my_role() = 'guru' and guru_id = auth.uid()
                  and public.guru_bisa_lihat_siswa(siswa_id)));
drop policy if exists penilaian_update on public.penilaian;
create policy penilaian_update on public.penilaian for update to authenticated
  using (public.is_admin() or guru_id = auth.uid())
  with check (public.is_admin() or guru_id = auth.uid());
drop policy if exists penilaian_delete on public.penilaian;
create policy penilaian_delete on public.penilaian for delete to authenticated
  using (public.is_admin() or guru_id = auth.uid());

-- ---------------------------------------------------------------------
-- Bucket privat foto jurnal
-- Path foto: <uid-siswa>/<timestamp>.jpg
-- ---------------------------------------------------------------------
insert into storage.buckets (id, name, public)
values ('foto-jurnal', 'foto-jurnal', false)
on conflict (id) do update set public = false;

drop policy if exists foto_jurnal_insert on storage.objects;
create policy foto_jurnal_insert on storage.objects for insert to authenticated
  with check (bucket_id = 'foto-jurnal'
              and (storage.foldername(name))[1] = auth.uid()::text);

drop policy if exists foto_jurnal_select on storage.objects;
create policy foto_jurnal_select on storage.objects for select to authenticated
  using (bucket_id = 'foto-jurnal'
         and ((storage.foldername(name))[1] = auth.uid()::text
              or public.is_admin()
              or public.guru_bisa_lihat_siswa(((storage.foldername(name))[1])::uuid)));

drop policy if exists foto_jurnal_update on storage.objects;
create policy foto_jurnal_update on storage.objects for update to authenticated
  using (bucket_id = 'foto-jurnal'
         and ((storage.foldername(name))[1] = auth.uid()::text or public.is_admin()))
  with check (bucket_id = 'foto-jurnal'
              and ((storage.foldername(name))[1] = auth.uid()::text or public.is_admin()));

drop policy if exists foto_jurnal_delete on storage.objects;
create policy foto_jurnal_delete on storage.objects for delete to authenticated
  using (bucket_id = 'foto-jurnal'
         and ((storage.foldername(name))[1] = auth.uid()::text or public.is_admin()));

-- Selesai. Lanjut: undang user pertama, jadikan admin (lihat kepala file).
