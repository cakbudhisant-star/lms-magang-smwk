# LMS Magang — SMK Wahana Karya Surabaya

Aplikasi web satu halaman untuk magang siswa jurusan **Multimedia** dan
**Teknik Pemesinan**: materi, kuis pilihan ganda, jurnal harian + foto,
absensi GPS (masuk/pulang), laporan mingguan, penilaian guru, dan rekap
per kelas (ekspor CSV + cetak PDF).

Tema gelap industri hitam–abu–oranye/kuning hazard, responsif di HP.
Seluruh tampilan Bahasa Indonesia.

## Isi folder

| File | Fungsi |
|---|---|
| `index.html` | Aplikasi lengkap (semua CSS/JS inline) |
| `config.js` | Konfigurasi mode online (kosong = Mode Demo) |
| `supabase-schema.sql` | Skema database + keamanan RLS + bucket foto |
| `vercel.json` | Pengaturan deploy (cleanUrls + header dasar) |
| `README.md` | Panduan ini |

## Mode Demo (tanpa server)

Selama `config.js` kosong, aplikasi berjalan dalam **Mode Demo**:

- Pilihan masuk sebagai **Admin Contoh**, **Guru Contoh**, atau
  **Siswa Contoh 1** — semua data bertanda CONTOH, bukan nama asli.
- Data tersimpan di `localStorage` perangkat/browser itu saja.
  Menghapus data browser akan mengembalikan data contoh awal.
- Foto jurnal demo dikompres dan disimpan lokal sebagai dataURL kecil.
- Cocok untuk mencoba fitur dan presentasi, **bukan** untuk data asli.

Coba lokal: buka `index.html` lewat server sederhana, misalnya
`npx serve .` — absensi GPS butuh HTTPS atau `localhost`.

## Menjadikan online

### 1. Buat project database

1. Buat project baru di [supabase.com](https://supabase.com),
   pilih region **Singapore**.
2. Buka **SQL Editor → New query** (tab query baru, jangan menumpuk
   query lama), tempel seluruh isi `supabase-schema.sql`, klik **Run**.
   Ini membuat semua tabel, fungsi `is_admin()`/`my_role()`, policy
   Row Level Security, trigger profil otomatis, dan bucket privat
   `foto-jurnal`. Tabel kelas sengaja kosong — admin menambah kelas
   dari aplikasi.
3. **Authentication → Providers → Email**: pastikan aktif.
   Disarankan matikan *Allow new users to sign up* agar akun hanya
   dibuat admin.

### 2. Buat user admin pertama

1. **Authentication → Users → Invite user**: undang email admin.
2. Admin membuka tautan di email → aplikasi menampilkan form
   **Buat Password Baru** → simpan password → masuk.
   (Profil otomatis dibuat dengan role `siswa`.)
3. Di **SQL Editor** (tab baru), jadikan admin:

   ```sql
   update public.profiles set role = 'admin'
   where email = 'email-admin@sekolah.sch.id';
   ```

4. Masuk lagi sebagai admin. Menu **Admin** akan muncul.

> Catatan: tautan undangan/pemulihan harus mengarah ke alamat website
> LMS. Atur di **Authentication → URL Configuration**: Site URL = URL
> website LMS, dan tambahkan URL yang sama di Redirect URLs.

### 3. Isi config.js

Di dashboard project: **Settings → API**, salin **Project URL** dan
**publishable key (anon public)**, lalu isi `config.js`:

```js
window.LMS_CONFIG = {
  supabaseUrl: "https://xxxxxxxx.supabase.co",
  supabaseAnonKey: "sb_publishable_..." // publishable key saja
};
```

**Hanya publishable key.** Jangan pernah menaruh secret key /
`service_role` key di file ini — file ini bisa dibaca siapa saja.
Keamanan dijaga RLS di database.

### 4. Deploy ke GitHub + Vercel

1. Buat repository GitHub baru, unggah semua file folder ini
   (`index.html`, `config.js`, `vercel.json`, `README.md`,
   `supabase-schema.sql` boleh ikut sebagai dokumentasi).
2. Di [vercel.com](https://vercel.com): **Add New → Project**,
   import repository tersebut. Framework Preset: **Other**,
   tanpa build command, output directory kosong/root.
3. Deploy. Website harus **HTTPS** (Vercel otomatis) agar GPS dan
   kamera/foto berfungsi di HP siswa.
4. Setelah `config.js` diubah, commit + push ulang agar Vercel
   men-deploy versi terbaru.

### 5. Buat akun guru dan siswa

Pembuatan akun login dilakukan **admin** (tidak ada pendaftaran mandiri
di aplikasi):

1. **Authentication → Users → Invite user** untuk setiap email
   guru/siswa. Mereka membuka tautan email dan membuat password
   sendiri lewat form Buat Password Baru.
2. Masuk sebagai admin → menu **Admin → Kelola User**: atur
   **role** (guru/siswa), **kelas**, dan **jurusan** tiap user,
   lalu **Simpan**. Nama awal diambil dari bagian depan email;
   admin bisa memperbaikinya lewat Table Editor → `profiles`
   bila perlu.
3. Menu **Admin → Kelola Kelas**: tambahkan kelas, misalnya
   `XI Multimedia 1` dan `XI Teknik Pemesinan 1`.
4. Pastikan **guru punya kelas terisi** — guru hanya melihat siswa
   dan data (jurnal, absensi, laporan, hasil kuis) dari kelasnya.
   Siswa perlu kelas + jurusan agar materi/kuis yang tampil sesuai.

## Fitur per peran

**Siswa**

- Materi sesuai kelas/jurusan: baca isi, buka link PDF/video,
  tandai selesai.
- Jurnal harian magang: tanggal, kegiatan, kendala, foto kegiatan.
- Absensi GPS: ambil lokasi (lat/lng + akurasi), Absen Masuk/Pulang,
  riwayat dengan tautan peta.
- Laporan mingguan: minggu, ringkasan, capaian.
- Kuis pilihan ganda: nilai otomatis langsung tampil.

**Guru**

- Buat/edit/hapus materi (judul, isi, link PDF/video, kelas, jurusan).
- Buat kuis pilihan ganda (banyak soal, 4 pilihan, jawaban benar,
  materi terkait opsional), lihat hasil kuis siswa.
- Penilaian per siswa: nilai 0–100 + catatan.
- Lihat jurnal, absensi, laporan siswa kelasnya.
- Rekap per kelas: materi selesai, jurnal, absensi, nilai kuis,
  nilai guru — ekspor **CSV** dan **cetak/PDF** (`window.print`).

**Admin**

- Semua fitur guru, plus kelola user (role/kelas/jurusan) dan kelas.
- Pembuatan akun tetap di dashboard server / undangan email (di atas).

## Keamanan ringkas

- Semua tabel RLS aktif: siswa hanya data sendiri; guru data siswa
  kelasnya dan materi/kuis/penilaian buatannya; materi/kuis/soal
  terbaca user yang sudah login; admin semua.
- Foto jurnal di bucket **privat** `foto-jurnal`, path diawali uid
  siswa; guru kelasnya/admin bisa membaca lewat tautan bertanda tangan.
- Tombol **Keluar** selalu tampil di header saat sudah masuk.

## Placeholder & batasan jujur

- **Belum terhubung server** selama `config.js` kosong: Mode Demo
  lokal saja, data contoh tidak berpindah antarperangkat.
- Foto demo disimpan lokal (dataURL terkompres); foto online
  diunggah ke bucket privat. Menghapus jurnal online tidak otomatis
  menghapus file fotonya di storage.
- Absensi GPS butuh **izin lokasi** dari siswa dan **HTTPS**.
  Aplikasi mencatat koordinat + akurasi, tetapi tidak memvalidasi
  radius lokasi magang dan tidak bisa mencegah GPS palsu —
  guru tetap perlu memeriksa kewajaran lokasi di rekap/peta.
- Akun dibuat admin lewat undangan email; tidak ada form daftar
  mandiri dan tidak ada tombol lupa password di aplikasi
  (admin mengirim ulang undangan/pemulihan dari dashboard).
- Nilai kuis dihitung di browser siswa lalu disimpan; untuk ujian
  resmi berisiko tinggi, pertimbangkan penilaian ulang oleh guru.
- Nama kelas/jurusan dicocokkan sebagai teks persis: tulis konsisten
  antara profil siswa, profil guru, materi, dan kuis
  (misalnya selalu `XI Multimedia 1`).
- Belum ada notifikasi, chat, atau tanda tangan digital pembimbing.
