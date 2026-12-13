-- ============================================================
-- 04_query_pengambilan_data.sql
-- Kumpulan query pengambilan data (JOIN, Agregasi/GROUP BY, Subquery, Pencarian/Filter, View)
-- Database : db_fp (Board Game Lounge)
--
-- Setiap query diberi keterangan "LOKASI" = berkas dan baris asalnya di aplikasi.
-- Tanda tanya (?) pada kode PHP diganti nilai contoh agar bisa dijalankan langsung
-- di phpMyAdmin. Jalankan 01_DDL, 02_seed, dan 03_programmability lebih dulu.
-- Dengan data uji saja, J2, J4, J7, J8, S2 kosong dan S5 bernilai 0
-- (lakukan check-in, catat game, dan check-out lewat web dulu).
-- "Tampil" = hasilnya terlihat di halaman web. "Di balik layar" = dipakai sistem, tidak terlihat.
-- Filter tanggal pada laporan diganti rentang lebar (2000-2100).
-- ============================================================
USE db_fp;

-- ############################################################
-- BAGIAN 1. QUERY JOIN
-- ############################################################

-- J1. Nota pembayaran: gabungan 4 tabel
-- LOKASI: nota.php baris 4-6
SELECT s.*, m.tipe_meja, m.nomor_meja, p.nama_pelanggan, p.no_telp_pelanggan,
       k.nama_petugas AS kasir
FROM record_sewa s
JOIN meja      m ON m.id_meja      = s.id_meja
JOIN pelanggan p ON p.id_pelanggan = s.id_pelanggan
JOIN petugas   k ON k.id_petugas   = s.id_kasir
WHERE s.id_sewa = 'SW000001';
-- Tampil: halaman Nota. Data satu transaksi: pelanggan, meja, waktu check-in/out, kasir, total, dan pembayaran.

-- J2. Sesi berlangsung (halaman Kasir; halaman Admin memakai JOIN yang sama, lihat D3)
-- LOKASI: kasir.php baris 55-57
SELECT s.*, p.nama_pelanggan AS nama, p.no_telp_pelanggan AS telp, m.nomor_meja
FROM record_sewa s
JOIN pelanggan p ON p.id_pelanggan = s.id_pelanggan
JOIN meja      m ON m.id_meja      = s.id_meja
WHERE s.status_sewa = 'Berlangsung'
ORDER BY s.waktu_check_in;
-- Tampil: Kasir, tabel "Sesi berlangsung". Daftar sesi yang belum check-out.

-- J3. Tagihan yang belum dibayar (dasar query J2 + filter)
-- LOKASI: kasir.php baris 55-56 dan 58
SELECT s.*, p.nama_pelanggan AS nama, p.no_telp_pelanggan AS telp, m.nomor_meja
FROM record_sewa s
JOIN pelanggan p ON p.id_pelanggan = s.id_pelanggan
JOIN meja      m ON m.id_meja      = s.id_meja
WHERE s.status_sewa = 'Selesai' AND s.waktu_bayar IS NULL
ORDER BY s.waktu_check_out;
-- Tampil: Kasir, tabel "Pembayaran". Sesi yang sudah check-out tetapi belum dibayar.

-- J4. Sesi yang ditangani Game Master (contoh: G01)
-- LOKASI: gm.php baris 23-25
SELECT s.id_sewa, s.id_game_master, p.nama_pelanggan AS nama, m.nomor_meja,
       m.kapasitas, s.waktu_check_in
FROM record_sewa s
JOIN pelanggan p ON p.id_pelanggan = s.id_pelanggan
JOIN meja      m ON m.id_meja      = s.id_meja
WHERE s.status_sewa = 'Berlangsung'
  AND (s.id_game_master = 'G01' OR s.id_game_master IS NULL)
ORDER BY s.waktu_check_in;
-- Tampil: Game Master, kartu sesi aktif yang didampingi GM yang login atau belum punya GM.

-- J5. Board game yang tersedia dan berkondisi baik
-- LOKASI: gm.php baris 26-28
SELECT e.id_eksemplar, b.judul, b.min_pemain, b.max_pemain
FROM eksemplar_board_games e
JOIN board_games b ON b.id_board_game = e.id_board_game
WHERE e.status_eksemplar = 'Tersedia' AND e.kondisi = 'Baik'
ORDER BY b.judul, e.id_eksemplar;
-- Tampil: Game Master, pilihan di dropdown "+ pilih board game" (hanya eksemplar baik dan tersedia).

-- J6. Judul board game yang sedang dipakai tiap sesi
-- LOKASI: gm.php baris 30-31
SELECT d.id_sewa, b.judul
FROM detail_pakai d
JOIN eksemplar_board_games e ON e.id_eksemplar  = d.id_eksemplar
JOIN board_games           b ON b.id_board_game = e.id_board_game;
-- Tampil: Game Master, tulisan "Game dimainkan" di tiap kartu sesi.

-- J7. Eksemplar milik satu sesi yang belum selesai diperiksa penjaga
-- LOKASI: penjaga.php baris 14-15
SELECT e.id_eksemplar
FROM detail_pakai d
JOIN eksemplar_board_games e ON e.id_eksemplar = d.id_eksemplar
WHERE d.id_sewa = 'SW000001' AND e.status_eksemplar = 'Dipakai';
-- Di balik layar: saat Penjaga menyimpan hasil pemeriksaan, untuk mengambil eksemplar sesi itu yang masih Dipakai.

-- J8. Eksemplar yang masih berstatus Dipakai beserta judulnya
-- LOKASI: penjaga.php baris 48-49
SELECT d.id_sewa, e.id_eksemplar, b.judul
FROM detail_pakai d
JOIN eksemplar_board_games e ON e.id_eksemplar  = d.id_eksemplar
JOIN board_games           b ON b.id_board_game = e.id_board_game
WHERE e.status_eksemplar = 'Dipakai';
-- Tampil: Penjaga, daftar board game yang harus diperiksa pada tiap kartu meja.

-- J9. Pilihan sesi untuk form laporan kendala
-- LOKASI: penjaga.php baris 50
SELECT s.id_sewa, p.nama_pelanggan AS nama
FROM record_sewa s
JOIN pelanggan p ON p.id_pelanggan = s.id_pelanggan
ORDER BY s.waktu_check_in DESC
LIMIT 50;
-- Tampil: Penjaga, dropdown "Transaksi (opsional)" di form laporan (50 sesi terbaru).

-- J10. Daftar seluruh eksemplar dengan judul game
-- LOKASI: penjaga.php baris 51
SELECT e.id_eksemplar, b.judul, e.kondisi
FROM eksemplar_board_games e
JOIN board_games b ON b.id_board_game = e.id_board_game
ORDER BY b.judul, e.id_eksemplar;
-- Tampil: Penjaga, dropdown "Eksemplar board game (opsional)" di form laporan.

-- J11. Riwayat laporan kendala beserta nama pelapor
-- LOKASI: penjaga.php baris 52
SELECT l.*, pt.nama_petugas AS pelapor
FROM laporan_kendala l
JOIN petugas pt ON pt.id_petugas = l.id_petugas
ORDER BY l.tanggal_lapor DESC
LIMIT 10;
-- Tampil: Penjaga, tabel "Laporan terbaru" (10 laporan terakhir beserta nama pelapor).

-- J12. Pelanggan beserta jumlah kunjungan (LEFT JOIN: pelanggan tanpa transaksi tetap tampil)
-- LOKASI: admin_master.php baris 230-233
SELECT p.id_pelanggan, p.nama_pelanggan AS nama, p.no_telp_pelanggan AS no_telp,
       COUNT(s.id_sewa) AS jml
FROM pelanggan p
LEFT JOIN record_sewa s ON s.id_pelanggan = p.id_pelanggan
WHERE p.nama_pelanggan LIKE '%a%' OR p.no_telp_pelanggan LIKE '%a%'
GROUP BY p.id_pelanggan, p.nama_pelanggan, p.no_telp_pelanggan
ORDER BY p.id_pelanggan;
-- Tampil: Admin > Data Master > Pelanggan. Daftar/pencarian pelanggan dan jumlah sewanya.

-- J13. Rincian tarif sebuah sesi (tipe meja + tarif Quickplay)
-- LOKASI: 03_programmability.sql baris 45-53 (di dalam fungsi fn_total_sewa)
SELECT m.tipe_meja,
       IF(DAYOFWEEK(s.waktu_check_in) IN (1,7), 'Weekend', 'Weekday') AS jenis_hari,
       s.jumlah_extend, t.harga AS tarif_quickplay
FROM record_sewa s
JOIN meja  m ON m.id_meja  = s.id_meja
JOIN tarif t ON t.id_tarif = s.id_tarif
WHERE s.id_sewa = 'SW000001';
-- Di balik layar: di dalam fn_total_sewa, untuk menghitung total tagihan saat check-out.


-- ############################################################
-- BAGIAN 2. QUERY AGREGASI / GROUP BY
-- ############################################################

-- A1. Ringkasan transaksi lunas: jumlah, total, rata-rata
-- LOKASI: admin_laporan.php baris 12 (memakai view v_transaksi_lunas)
SELECT COUNT(*) AS n, IFNULL(SUM(total_harga),0) AS total, IFNULL(AVG(total_harga),0) AS rata
FROM v_transaksi_lunas
WHERE waktu_bayar >= '2000-01-01' AND waktu_bayar < '2100-01-01';
-- Tampil: Admin > Laporan, kartu Total Pendapatan, Transaksi Lunas, dan Rata-rata / Transaksi.

-- A2. Pendapatan per hari
-- LOKASI: admin_laporan.php baris 13
SELECT DATE(waktu_bayar) AS hari, COUNT(*) AS n, SUM(total_harga) AS total
FROM v_transaksi_lunas
WHERE waktu_bayar >= '2000-01-01' AND waktu_bayar < '2100-01-01'
GROUP BY DATE(waktu_bayar)
ORDER BY hari;
-- Tampil: Admin > Laporan, grafik batang "Pendapatan per Hari".

-- A3. Pendapatan per tipe meja (Umum / VIP)
-- LOKASI: admin_laporan.php baris 14
SELECT tipe_meja, COUNT(*) AS n, SUM(total_harga) AS total
FROM v_transaksi_lunas
WHERE waktu_bayar >= '2000-01-01' AND waktu_bayar < '2100-01-01'
GROUP BY tipe_meja
ORDER BY total DESC;
-- Tampil: Admin > Laporan, tabel "Per Tipe Meja".

-- A4. Pendapatan per metode pembayaran
-- LOKASI: admin_laporan.php baris 15
SELECT metode_pembayaran AS metode, COUNT(*) AS n, SUM(total_harga) AS total
FROM v_transaksi_lunas
WHERE waktu_bayar >= '2000-01-01' AND waktu_bayar < '2100-01-01'
GROUP BY metode_pembayaran
ORDER BY total DESC;
-- Tampil: Admin > Laporan, tabel "Per Metode Bayar".

-- A5. Lima board game terpopuler (JOIN 4 tabel + GROUP BY)
-- LOKASI: admin_laporan.php baris 18-22
SELECT b.judul, COUNT(*) AS n
FROM detail_pakai d
JOIN record_sewa           s ON s.id_sewa       = d.id_sewa
JOIN eksemplar_board_games e ON e.id_eksemplar  = d.id_eksemplar
JOIN board_games           b ON b.id_board_game = e.id_board_game
WHERE s.waktu_check_in >= '2000-01-01' AND s.waktu_check_in < '2100-01-01'
GROUP BY b.id_board_game, b.judul
ORDER BY n DESC, b.judul
LIMIT 5;
-- Tampil: Admin > Laporan, tabel "Board Game Terpopuler" (5 teratas).

-- A6. Ketersediaan stok tiap board game (isi view v_ketersediaan_game)
-- LOKASI: 03_programmability.sql baris 9-15; dipakai index.php baris 10
--         dan boardgames.php baris 7
SELECT b.id_board_game, b.judul, b.kategori, b.min_pemain, b.max_pemain,
       COUNT(e.id_eksemplar) AS total,
       COALESCE(SUM(e.kondisi = 'Baik' AND e.status_eksemplar = 'Tersedia'), 0) AS tersedia
FROM board_games b
LEFT JOIN eksemplar_board_games e ON e.id_board_game = b.id_board_game
GROUP BY b.id_board_game, b.judul, b.kategori, b.min_pemain, b.max_pemain;
-- Tampil: dasar data Home dan Katalog: jumlah total dan jumlah tersedia eksemplar tiap game.


-- ############################################################
-- BAGIAN 3. QUERY SUBQUERY
-- ############################################################

-- S1. Transaksi di atas rata-rata (subquery di WHERE)
-- LOKASI: admin_laporan.php baris 16-17
SELECT id_sewa, nomor_meja, total_harga
FROM v_transaksi_lunas
WHERE waktu_bayar >= '2000-01-01' AND waktu_bayar < '2100-01-01'
  AND total_harga > (SELECT AVG(total_harga)
                     FROM v_transaksi_lunas
                     WHERE waktu_bayar >= '2000-01-01' AND waktu_bayar < '2100-01-01')
ORDER BY total_harga DESC;
-- Tampil: Admin > Laporan, tabel "Transaksi di Atas Rata-rata".

-- S2. Sesi terakhir tiap meja yang perlu dirapikan (correlated subquery)
-- LOKASI: penjaga.php baris 42-46
SELECT s.id_sewa, m.nomor_meja, p.nama_pelanggan AS nama, s.waktu_check_out
FROM record_sewa s
JOIN meja      m ON m.id_meja      = s.id_meja
JOIN pelanggan p ON p.id_pelanggan = s.id_pelanggan
WHERE s.status_sewa = 'Selesai'
  AND m.status_meja = 'Perlu Dirapikan'
  AND s.waktu_check_out = (SELECT MAX(x.waktu_check_out)
                           FROM record_sewa x
                           WHERE x.id_meja = s.id_meja AND x.status_sewa = 'Selesai')
ORDER BY s.waktu_check_out;
-- Tampil: Penjaga, daftar meja yang menunggu pemeriksaan setelah sesi.

-- S3. Jumlah eksemplar tiap game (subquery di SELECT)
-- LOKASI: admin_master.php baris 263
SELECT b.*,
       (SELECT COUNT(*) FROM eksemplar_board_games e
        WHERE e.id_board_game = b.id_board_game) AS jml
FROM board_games b
ORDER BY b.id_board_game;
-- Tampil: Admin > Data Master > Board Game, daftar game. Kolom jml (jumlah eksemplar) dihitung
--             tetapi angkanya tidak ditampilkan di halaman.

-- S4. Harga Quickplay Weekday dan Weekend tiap tipe meja (2 subquery di SELECT)
-- LOKASI: index.php baris 5-8
SELECT m.tipe_meja AS nama_tipe, COUNT(*) AS jml, MAX(m.kapasitas) AS kap,
       (SELECT harga FROM tarif x
        WHERE x.tipe_tarif = m.tipe_meja AND x.jenis_hari = 'Weekday' AND x.jenis_tarif = 'Quickplay') AS hd,
       (SELECT harga FROM tarif x
        WHERE x.tipe_tarif = m.tipe_meja AND x.jenis_hari = 'Weekend' AND x.jenis_tarif = 'Quickplay') AS he
FROM meja m
GROUP BY m.tipe_meja
ORDER BY m.tipe_meja;
-- Tampil: Home, "Pilih Fasilitasmu": jumlah meja, kapasitas, dan harga weekday/weekend per tipe.

-- S5. Cek apakah masih ada game belum diperiksa pada sesi terakhir sebuah meja
-- LOKASI: admin.php baris 11-12
SELECT COUNT(*) AS c
FROM detail_pakai d
JOIN eksemplar_board_games e ON e.id_eksemplar = d.id_eksemplar
WHERE e.status_eksemplar = 'Dipakai'
  AND d.id_sewa = (SELECT id_sewa
                   FROM record_sewa
                   WHERE id_meja = 'M01' AND status_sewa = 'Selesai'
                   ORDER BY waktu_check_out DESC
                   LIMIT 1);
-- Di balik layar: saat Admin klik "Set tersedia", untuk memastikan Penjaga sudah selesai memeriksa.

-- S6-S11. Subquery di dalam trigger (di balik layar, menolak input yang salah)
-- LOKASI: 03_programmability.sql
--   baris 99  : kasir pada transaksi harus berjabatan Kasir
--   baris 103 : Game Master pada transaksi harus berjabatan Game Master
--   baris 109 : meja tidak boleh punya sesi lain yang masih berlangsung
--   baris 112 : tarif harus cocok dengan tipe meja dan jenis hari
--   baris 148 : board game hanya dicatat pada sesi yang berlangsung
--   baris 151 : eksemplar harus baik dan tersedia


-- ############################################################
-- BAGIAN 4. SELECT, WHERE, ORDER BY (PENCARIAN, FILTER, DAFTAR)
-- ############################################################

-- D1. Katalog board game: pencarian judul + filter kategori
-- LOKASI: boardgames.php baris 7-10
SELECT * FROM v_ketersediaan_game
WHERE judul LIKE '%catan%' AND kategori = 'Strategi'
ORDER BY judul;
-- Tampil: Katalog Board Game, hasil pencarian judul dan filter kategori.

-- D2. Pilihan kategori pada katalog
-- LOKASI: boardgames.php baris 11
SELECT DISTINCT kategori FROM board_games ORDER BY kategori;
-- Tampil: Katalog Board Game, pilihan di dropdown kategori.

-- D3. Admin: daftar transaksi dengan filter status + pencarian
-- LOKASI: admin.php baris 31-38
SELECT s.*, p.nama_pelanggan AS nama, p.no_telp_pelanggan AS telp, m.nomor_meja
FROM record_sewa s
JOIN pelanggan p ON p.id_pelanggan = s.id_pelanggan
JOIN meja      m ON m.id_meja      = s.id_meja
WHERE s.status_sewa = 'Selesai'
  AND (p.nama_pelanggan LIKE '%SW%' OR s.id_sewa LIKE '%SW%' OR p.no_telp_pelanggan LIKE '%SW%')
ORDER BY s.waktu_check_in DESC
LIMIT 100;
-- Tampil: Admin > Transaksi & Meja, tabel transaksi dengan filter status dan kotak cari.

-- D4. Fasilitas & Tarif: tipe dan daftar tarif
-- LOKASI: fasilitas.php baris 5-6
SELECT DISTINCT tipe_tarif AS nama_tipe FROM tarif ORDER BY tipe_tarif;
-- Tampil: Fasilitas & Tarif, menentukan kartu yang dibuat (Umum dan VIP).
SELECT * FROM tarif ORDER BY tipe_tarif, jenis_hari DESC, jenis_tarif;
-- Tampil: Fasilitas & Tarif, tabel harga Quickplay dan Extend (weekday/weekend).

-- D5. Status meja saat ini
-- LOKASI: fasilitas.php baris 9, admin.php baris 29
SELECT * FROM meja ORDER BY id_meja;
-- Tampil: Fasilitas & Tarif "Status Meja Saat Ini", juga deretan status meja di halaman Admin.

-- D6. Home: board game terbaru
-- LOKASI: index.php baris 10
SELECT * FROM v_ketersediaan_game ORDER BY id_board_game DESC LIMIT 4;
-- Tampil: Home, "Board Game Terbaru" (4 game dengan ID terbesar).

-- D7. Kasir: pilihan Game Master dan meja yang tersedia
-- LOKASI: kasir.php baris 60-61
SELECT id_petugas, nama_petugas AS nama FROM petugas
WHERE jabatan = 'Game Master' ORDER BY nama_petugas;
-- Tampil: Kasir, dropdown Game Master pada form check-in.
SELECT * FROM meja WHERE status_meja = 'Tersedia' ORDER BY id_meja;
-- Tampil: Kasir, dropdown "Meja tersedia" pada form check-in.

-- D8. Kasir: nota terakhir
-- LOKASI: kasir.php baris 55-56 dan 59
SELECT s.*, p.nama_pelanggan AS nama, p.no_telp_pelanggan AS telp, m.nomor_meja
FROM record_sewa s
JOIN pelanggan p ON p.id_pelanggan = s.id_pelanggan
JOIN meja      m ON m.id_meja      = s.id_meja
WHERE s.waktu_bayar IS NOT NULL
ORDER BY s.waktu_bayar DESC
LIMIT 8;
-- Tampil: Kasir, daftar link "Nota terakhir" (8 pembayaran terbaru).

-- D9. Login petugas
-- LOKASI: login.php baris 15 (daftar) dan 7 (cek akun)
SELECT id_petugas, nama_petugas, jabatan FROM petugas
ORDER BY FIELD(jabatan,'Admin','Kasir','Penjaga','Game Master'), nama_petugas;
-- Tampil: halaman Login, dropdown nama petugas.
SELECT id_petugas, nama_petugas, jabatan FROM petugas WHERE id_petugas = 'P02';
-- Di balik layar: saat tombol Masuk diklik, untuk mengecek akun (password dicek di PHP).

-- D10. Admin: daftar data master
-- LOKASI: admin_master.php baris 143, 171, 198, 265
SELECT * FROM tarif ORDER BY tipe_tarif, jenis_hari DESC, jenis_tarif;
-- Tampil: Admin > Data Master > Tarif, daftar tarif.
SELECT * FROM meja ORDER BY id_meja;
-- Tampil: Admin > Data Master > Meja, daftar meja.
SELECT id_petugas, nama_petugas AS nama, jabatan, no_telp_petugas AS no_telp FROM petugas
ORDER BY FIELD(jabatan,'Admin','Kasir','Penjaga','Game Master'), id_petugas;
-- Tampil: Admin > Data Master > Karyawan, daftar petugas.
SELECT * FROM eksemplar_board_games ORDER BY id_eksemplar;
-- Tampil: Admin > Data Master > Board Game, kotak tiap eksemplar (status dan kondisi).

-- D11. Nota: harga Quickplay dan Extend
-- LOKASI: koneksi.php baris 78 dan 57-58
SELECT harga FROM tarif WHERE id_tarif = 'T03';
-- Tampil: halaman Nota, harga baris "Quickplay (2 jam)".
SELECT * FROM tarif WHERE tipe_tarif = 'Umum' AND jenis_hari = 'Weekend' AND jenis_tarif = 'Extend';
-- Tampil: halaman Nota, harga baris "Extend".

-- D12. Query pengecekan sebelum menyimpan data
-- LOKASI: koneksi.php baris 61 (pelanggan lama/baru) dan 52 (nomor ID berikutnya)
SELECT id_pelanggan FROM pelanggan WHERE no_telp_pelanggan = '081300000001';
-- Di balik layar: saat check-in, untuk mengecek apakah nomor telepon pelanggan sudah terdaftar.
SELECT IFNULL(MAX(CAST(SUBSTRING(id_sewa, 3) AS UNSIGNED)), 0) + 1 AS n
FROM record_sewa WHERE id_sewa LIKE 'SW%';
-- Di balik layar: menentukan nomor ID berikutnya (contoh untuk ID sewa).
-- LOKASI: kasir.php baris 10, 14, 39
SELECT s.*, m.tipe_meja FROM record_sewa s JOIN meja m ON m.id_meja = s.id_meja WHERE s.id_sewa = 'SW000001';
-- Di balik layar: saat tombol Extend, Check-out, atau Bayar diklik, untuk mengambil data sesinya.
SELECT * FROM meja WHERE id_meja = 'M01';
-- Di balik layar: saat check-in, untuk memastikan meja masih tersedia.
SELECT total_harga FROM record_sewa WHERE id_sewa = 'SW000001';
-- Tampil: Kasir, angka total pada pesan sukses setelah Check-out.
-- LOKASI: gm.php baris 9-10
SELECT * FROM record_sewa WHERE id_sewa = 'SW000001';
-- Di balik layar: saat Game Master klik "Catat", untuk mengecek sesinya masih berlangsung.
SELECT * FROM eksemplar_board_games WHERE id_eksemplar = 'BG01-01';
-- Di balik layar: saat Game Master klik "Catat", untuk mengecek eksemplar masih baik dan tersedia.
-- LOKASI: admin_master.php baris 49-50, 76-77, 85-86
SELECT IFNULL(MAX(CAST(SUBSTRING(id_eksemplar, LENGTH(id_board_game)+2) AS UNSIGNED)), 0) + 1 AS n
FROM eksemplar_board_games WHERE id_board_game = 'BG01';
-- Di balik layar: saat Admin klik "+ eksemplar", untuk menentukan nomor eksemplar berikutnya.
SELECT jabatan FROM petugas WHERE id_petugas = 'P03';
-- Di balik layar: saat Admin mengubah/menghapus karyawan, untuk mengecek jabatan lamanya.
SELECT COUNT(*) AS c FROM petugas WHERE jabatan = 'Kasir';
-- Di balik layar: menjaga agar minimal ada 1 Kasir.


-- ############################################################
-- BAGIAN 5. ISI VIEW LAIN (isi v_ketersediaan_game ada di A6)
-- ############################################################

-- V1. v_transaksi_lunas: dipakai laporan (A1-A4, S1)
-- LOKASI: 03_programmability.sql baris 25-29
SELECT s.id_sewa, s.id_pelanggan, m.tipe_meja, m.nomor_meja, s.metode_pembayaran,
       s.total_harga, s.waktu_bayar
FROM record_sewa s JOIN meja m ON m.id_meja = s.id_meja
WHERE s.waktu_bayar IS NOT NULL;
-- Di balik layar: dasar data laporan: hanya transaksi yang sudah dibayar (dipakai A1-A4 dan S1).
