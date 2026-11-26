# JB Manager

## Profil anonim
- Nama JB langsung tampil di kanan atas saat diketik sebagai pratinjau, lalu disimpan melalui tombol **Simpan profil**.
- Foto profil dapat dipilih dari galeri; aplikasi mengecilkan gambar sebelum menyimpannya.
- Sebelum Supabase dikonfigurasi, nama dan foto disimpan di browser/perangkat ini. Setelah cloud aktif, profil dan foto disinkronkan ke Supabase (bucket `jb-avatars`).
- Jika upload cloud gagal, foto lokal tetap ditampilkan dan aplikasi memberi pesan bahwa sinkronisasi belum berhasil.

## Deploy ke Vercel + Supabase
1. Buat proyek Supabase.
2. Authentication > Providers: aktifkan **Anonymous Sign-Ins**.
3. Jalankan seluruh `supabase-schema.sql` di SQL Editor.
4. Di Supabase Project Settings > API, salin **Project URL** dan **anon/public key** (atau publishable key yang didukung proyek).
5. Upload folder proyek ini ke repository GitHub, lalu import repository tersebut di Vercel.
6. Di Vercel Project > Settings > Environment Variables, tambahkan:
   - `SUPABASE_URL` = Project URL Supabase
   - `SUPABASE_ANON_KEY` = anon/public key Supabase
   Terapkan ke environment Production (tambahkan Preview/Development jika diperlukan), lalu redeploy.
7. Buka website. Aplikasi mengambil konfigurasi dari endpoint `/api/config` dan otomatis membuat sesi Supabase Anonymous Auth untuk pengunjung. User tidak perlu daftar atau memasukkan key.

## Penting tentang keamanan key
- Project URL dan anon/public key bukan secret. Browser memang harus menerima keduanya agar Supabase client dapat bekerja. Endpoint Vercel hanya memisahkan konfigurasi dari `index.html` dan memudahkan pengaturan melalui Environment Variables; siapa pun tetap dapat melihat anon/public key melalui Network/browser.
- **Jangan pernah** menaruh `service_role` key atau secret admin di frontend, `index.html`, atau endpoint `/api/config`. Service-role key melewati RLS dan tidak diperlukan oleh aplikasi browser ini.
- Keamanan data harus ditegakkan oleh RLS Supabase dan RPC admin yang memeriksa allowlist `jb_admins`.
- Password admin tidak disimpan di website; masukkan hanya di halaman admin saat login.

## Menyiapkan akun admin
1. Di Supabase Dashboard > Authentication > Users, buat user email/password khusus admin.
2. Salin UUID user admin tersebut.
3. Di SQL Editor jalankan: `insert into public.jb_admins (user_id) values ('UUID-ADMIN');`
4. Buka alamat aplikasi dengan hash `#admin`, misalnya `https://domainmu.com/#admin`.
5. Masukkan email dan password admin. URL dan anon/public key diambil otomatis dari endpoint Vercel.
6. Dashboard admin menampilkan total pengguna anonim, pengguna aktif 7 hari terakhir, jumlah transaksi, dan daftar User ID.

Tidak ada tombol/link admin di navigasi pengguna biasa. Mengetahui URL admin saja tidak concede akses; fungsi database memeriksa allowlist `jb_admins`.

## Catatan penggunaan
- RLS membatasi transaksi, aktivitas, dan profil ke pemilik User ID. Profil anonim mendukung nama JB dan foto profil; foto disimpan di bucket Supabase Storage `jb-avatars` dengan aturan folder per User ID.
- Dashboard admin menghitung pengguna yang berhasil membuat sesi anonim dan profil di Supabase, bukan pengunjung yang hanya membuka halaman tanpa koneksi.
- Sesi anonim terikat pada browser/perangkat. Jika data browser/sesi hilang atau ganti perangkat, pemulihan lintas perangkat memerlukan fitur recovery/linking tambahan. Simpan backup JSON.
- Profit MC dihitung dari Fee MC saja. Nominal MC adalah nilai transaksi, bukan keuntungan.
- Jika dibuka langsung sebagai file lokal, endpoint `/api/config` tidak tersedia; jalankan melalui Vercel untuk koneksi cloud.
