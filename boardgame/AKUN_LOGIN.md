# Akun Login Petugas (Board Game Lounge)

Login: `http://localhost/boardgame/login.php`, pilih nama petugas dari daftar, isi password.

**Password semua akun: `admin123`** (ubah di `koneksi.php`, konstanta `PASS_PETUGAS`).
Pelanggan tidak perlu login: reservasi, riwayat (pakai no. telepon), dan review dilakukan dari halaman publik.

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
1. `sql/DDL_xampp.sql` (MariaDB/XAMPP) atau `sql/DDL.sql` (MySQL 8)
2. `sql/seed.sql` (data uji)
3. `sql/programmability.sql` (view, function, procedure, trigger; wajib, dipasang SETELAH seed)

File lain: `sql/sql_lanjutan.sql` (30 query JOIN/agregasi/subquery) dan `sql/uji_pengujian.sql` (skenario uji untuk Bab 5).
