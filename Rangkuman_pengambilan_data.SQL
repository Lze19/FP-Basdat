-- ============================================================
-- 04_query_pengambilan_data.sql
-- Kumpulan query pengambilan data (JOIN, Agregasi/GROUP BY, Subquery)
-- Database : db_fp (Tempat Main Mas Rayy - Board Games Lounge)
--
-- Setiap query diberi keterangan "LOKASI" = berkas dan baris asalnya di aplikasi.
-- Tanda tanya (?) pada kode PHP diganti nilai contoh agar bisa dijalankan langsung
-- di phpMyAdmin. Filter tanggal pada laporan diganti rentang lebar (2000-2100).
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

-- J2. Sesi berlangsung (halaman Kasir; query yang sama dipakai halaman Admin)
-- LOKASI: kasir.php baris 55-57
--         admin.php baris 31-32 (versi dengan filter status)
SELECT s.*, p.nama_pelanggan AS nama, p.no_telp_pelanggan AS telp, m.nomor_meja
FROM record_sewa s
JOIN pelanggan p ON p.id_pelanggan = s.id_pelanggan
JOIN meja      m ON m.id_meja      = s.id_meja
WHERE s.status_sewa = 'Berlangsung'
ORDER BY s.waktu_check_in;

-- J3. Tagihan yang belum dibayar (dasar query J2 + filter)
-- LOKASI: kasir.php baris 55-56 dan 58
SELECT s.*, p.nama_pelanggan AS nama, p.no_telp_pelanggan AS telp, m.nomor_meja
FROM record_sewa s
JOIN pelanggan p ON p.id_pelanggan = s.id_pelanggan
JOIN meja      m ON m.id_meja      = s.id_meja
WHERE s.status_sewa = 'Selesai' AND s.waktu_bayar IS NULL
ORDER BY s.waktu_check_out;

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

-- J5. Board game yang tersedia dan berkondisi baik
-- LOKASI: gm.php baris 26-28
SELECT e.id_eksemplar, b.judul, b.min_pemain, b.max_pemain
FROM eksemplar_board_games e
JOIN board_games b ON b.id_board_game = e.id_board_game
WHERE e.status_eksemplar = 'Tersedia' AND e.kondisi = 'Baik'
ORDER BY b.judul, e.id_eksemplar;

-- J6. Judul board game yang sedang dipakai tiap sesi
-- LOKASI: gm.php baris 30-31
SELECT d.id_sewa, b.judul
FROM detail_pakai d
JOIN eksemplar_board_games e ON e.id_eksemplar  = d.id_eksemplar
JOIN board_games           b ON b.id_board_game = e.id_board_game;

-- J7. Eksemplar milik satu sesi yang belum selesai diperiksa penjaga
-- LOKASI: penjaga.php baris 14-15
SELECT e.id_eksemplar
FROM detail_pakai d
JOIN eksemplar_board_games e ON e.id_eksemplar = d.id_eksemplar
WHERE d.id_sewa = 'SW000001' AND e.status_eksemplar = 'Dipakai';

-- J8. Eksemplar yang masih berstatus Dipakai beserta judulnya
-- LOKASI: penjaga.php baris 48-49
SELECT d.id_sewa, e.id_eksemplar, b.judul
FROM detail_pakai d
JOIN eksemplar_board_games e ON e.id_eksemplar  = d.id_eksemplar
JOIN board_games           b ON b.id_board_game = e.id_board_game
WHERE e.status_eksemplar = 'Dipakai';

-- J9. Pilihan sesi untuk form laporan kendala
-- LOKASI: penjaga.php baris 50
SELECT s.id_sewa, p.nama_pelanggan AS nama
FROM record_sewa s
JOIN pelanggan p ON p.id_pelanggan = s.id_pelanggan
ORDER BY s.waktu_check_in DESC
LIMIT 50;

-- J10. Daftar seluruh eksemplar dengan judul game
-- LOKASI: penjaga.php baris 51
SELECT e.id_eksemplar, b.judul, e.kondisi
FROM eksemplar_board_games e
JOIN board_games b ON b.id_board_game = e.id_board_game
ORDER BY b.judul, e.id_eksemplar;

-- J11. Riwayat laporan kendala beserta nama pelapor
-- LOKASI: penjaga.php baris 52
SELECT l.*, pt.nama_petugas AS pelapor
FROM laporan_kendala l
JOIN petugas pt ON pt.id_petugas = l.id_petugas
ORDER BY l.tanggal_lapor DESC
LIMIT 10;

-- J12. Pelanggan beserta jumlah kunjungan (LEFT JOIN: pelanggan tanpa transaksi tetap tampil)
-- LOKASI: admin_master.php baris 230-233
SELECT p.id_pelanggan, p.nama_pelanggan AS nama, p.no_telp_pelanggan AS no_telp,
       COUNT(s.id_sewa) AS jml
FROM pelanggan p
LEFT JOIN record_sewa s ON s.id_pelanggan = p.id_pelanggan
WHERE p.nama_pelanggan LIKE '%a%' OR p.no_telp_pelanggan LIKE '%a%'
GROUP BY p.id_pelanggan, p.nama_pelanggan, p.no_telp_pelanggan
ORDER BY p.id_pelanggan;

-- J13. Rincian tarif sebuah sesi (tipe meja + tarif Quickplay)
-- LOKASI: 03_programmability.sql baris 45-53 (di dalam fungsi fn_total_sewa)
SELECT m.tipe_meja,
       IF(DAYOFWEEK(s.waktu_check_in) IN (1,7), 'Weekend', 'Weekday') AS jenis_hari,
       s.jumlah_extend, t.harga AS tarif_quickplay
FROM record_sewa s
JOIN meja  m ON m.id_meja  = s.id_meja
JOIN tarif t ON t.id_tarif = s.id_tarif
WHERE s.id_sewa = 'SW000001';


-- ############################################################
-- BAGIAN 2. QUERY AGREGASI / GROUP BY
-- ############################################################

-- A1. Ringkasan transaksi lunas: jumlah, total, rata-rata
-- LOKASI: admin_laporan.php baris 12 (memakai view v_transaksi_lunas)
SELECT COUNT(*) AS n, IFNULL(SUM(total_harga),0) AS total, IFNULL(AVG(total_harga),0) AS rata
FROM v_transaksi_lunas
WHERE waktu_bayar >= '2000-01-01' AND waktu_bayar < '2100-01-01';

-- A2. Pendapatan per hari
-- LOKASI: admin_laporan.php baris 13
SELECT DATE(waktu_bayar) AS hari, COUNT(*) AS n, SUM(total_harga) AS total
FROM v_transaksi_lunas
WHERE waktu_bayar >= '2000-01-01' AND waktu_bayar < '2100-01-01'
GROUP BY DATE(waktu_bayar)
ORDER BY hari;

-- A3. Pendapatan per tipe meja (Umum / VIP)
-- LOKASI: admin_laporan.php baris 14
SELECT tipe_meja, COUNT(*) AS n, SUM(total_harga) AS total
FROM v_transaksi_lunas
WHERE waktu_bayar >= '2000-01-01' AND waktu_bayar < '2100-01-01'
GROUP BY tipe_meja
ORDER BY total DESC;

-- A4. Pendapatan per metode pembayaran
-- LOKASI: admin_laporan.php baris 15
SELECT metode_pembayaran AS metode, COUNT(*) AS n, SUM(total_harga) AS total
FROM v_transaksi_lunas
WHERE waktu_bayar >= '2000-01-01' AND waktu_bayar < '2100-01-01'
GROUP BY metode_pembayaran
ORDER BY total DESC;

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

-- A6. Jumlah kunjungan per pelanggan
-- LOKASI: admin_master.php baris 230-233 (sama dengan J12)
SELECT p.id_pelanggan, p.nama_pelanggan, COUNT(s.id_sewa) AS jml_kunjungan
FROM pelanggan p
LEFT JOIN record_sewa s ON s.id_pelanggan = p.id_pelanggan
GROUP BY p.id_pelanggan, p.nama_pelanggan
ORDER BY jml_kunjungan DESC;

-- A7. Ringkasan tipe meja: jumlah meja dan kapasitas terbesar
-- LOKASI: index.php baris 5-8 (juga memuat 2 subquery tarif, lihat S4)
SELECT m.tipe_meja AS nama_tipe, COUNT(*) AS jml, MAX(m.kapasitas) AS kap
FROM meja m
GROUP BY m.tipe_meja
ORDER BY m.tipe_meja;

-- A8. Ketersediaan stok tiap board game (isi view v_ketersediaan_game)
-- LOKASI: 03_programmability.sql baris 9-15; dipakai index.php baris 10
--         dan boardgames.php baris 7
SELECT b.id_board_game, b.judul, b.kategori, b.min_pemain, b.max_pemain,
       COUNT(e.id_eksemplar) AS total,
       COALESCE(SUM(e.kondisi = 'Baik' AND e.status_eksemplar = 'Tersedia'), 0) AS tersedia
FROM board_games b
LEFT JOIN eksemplar_board_games e ON e.id_board_game = b.id_board_game
GROUP BY b.id_board_game, b.judul, b.kategori, b.min_pemain, b.max_pemain;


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

-- S3. Jumlah eksemplar tiap game (subquery di SELECT)
-- LOKASI: admin_master.php baris 263
SELECT b.*,
       (SELECT COUNT(*) FROM eksemplar_board_games e
        WHERE e.id_board_game = b.id_board_game) AS jml
FROM board_games b
ORDER BY b.id_board_game;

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

-- S6-S11. Subquery di dalam trigger (validasi data, bukan SELECT mandiri)
-- LOKASI: 03_programmability.sql
--   trg_sewa_bi          baris 99  : NOT EXISTS (SELECT 1 FROM petugas ... jabatan = 'Kasir')
--   trg_sewa_bi          baris 103 : NOT EXISTS (SELECT 1 FROM petugas ... jabatan = 'Game Master')
--   trg_sewa_bi          baris 109 : EXISTS (SELECT 1 FROM record_sewa ... 'Berlangsung')
--   trg_sewa_bi          baris 112 : NOT EXISTS (SELECT 1 FROM tarif ...)
--   trg_detail_pakai_bi  baris 148 : IF (SELECT status_sewa FROM record_sewa ...) <> 'Berlangsung'
--   trg_detail_pakai_bi  baris 151 : NOT EXISTS (SELECT 1 FROM eksemplar_board_games ...)
-- Contoh bentuknya (jalankan sebagai SELECT biasa):
SELECT p.id_petugas, p.nama_petugas
FROM petugas p
WHERE p.jabatan = 'Kasir'
  AND EXISTS (SELECT 1 FROM record_sewa s WHERE s.id_kasir = p.id_petugas);