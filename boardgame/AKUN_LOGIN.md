# Akun Login Petugas (Board Game Lounge)

Login: `http://localhost/boardgame/login.php`, pilih nama petugas dari daftar, isi password.

**Password semua akun: `admin123`** (ubah di `koneksi.php`, konstanta `PASS_PETUGAS`).
Pelanggan tidak perlu login: cukup melihat fasilitas, tarif, status meja, dan katalog di web, lalu datang langsung (walk-in).

| Peran | ID | Nama | Halaman setelah login |
|---|---|---|---|
| Admin | P02 | Siti Aminah | admin.php |
| Kasir | P03 | Budi Santoso | kasir.php |
| Penjaga | P01 | Rudi Hartono | penjaga.php |
| Game Master | G01 | Alya Putri | gm.php |
| Game Master | G02 | Bagas Pratama | gm.php |
| Game Master | G03 | Citra Lestari | gm.php |
| Game Master | G04 | Dimas Saputra | gm.php |
| Game Master | G05 | Eka Wulandari | gm.php |
| Game Master | G06 | Fajar Nugroho | gm.php |
| Game Master | G07 | Gita Ramadhani | gm.php |
| Game Master | G08 | Hendra Wijaya | gm.php |
| Game Master | G09 | Indah Permata | gm.php |
| Game Master | G10 | Joko Santoso | gm.php |
| Game Master | G11 | Kirana Dewi | gm.php |
| Game Master | G12 | Lukman Hakim | gm.php |
| Game Master | G13 | Mira Anjani | gm.php |

Database (XAMPP default): host `localhost`, user `root`, password kosong, database `db_fp`.

## Urutan instalasi database
1. `sql/01_DDL.sql`
2. `sql/02_seed.sql` (data uji)
3. `sql/03_programmability.sql` (view, function, procedure, trigger; wajib, dipasang SETELAH seed)

Jika database `db_fp` versi lama sudah ada, hapus dulu (`DROP DATABASE db_fp;`), lalu jalankan ketiga berkas di atas.
