-- ============================================================
-- 30 query lanjutan db_fp (alur walk-in)
-- Per anggota: 2 JOIN, 2 agregasi/GROUP BY, 2 subquery
-- Jalankan setelah 01_DDL, 02_seed, 03_programmability
-- ============================================================
USE db_fp;

-- ============================================================
-- Danadyaksa Fathi Kenoji (Pelanggan & transaksi)
-- ============================================================

-- Q01 [JOIN] Riwayat transaksi beserta nama pelanggan dan meja
SELECT s.id_sewa, p.nama_pelanggan, m.nomor_meja, s.waktu_check_in, s.total_harga
FROM record_sewa s
JOIN pelanggan p ON p.id_pelanggan = s.id_pelanggan
JOIN meja m ON m.id_meja = s.id_meja
ORDER BY s.waktu_check_in DESC;

-- Q02 [JOIN] Semua pelanggan dan transaksinya, termasuk yang belum pernah
SELECT p.id_pelanggan, p.nama_pelanggan, s.id_sewa, s.status_sewa
FROM pelanggan p
LEFT JOIN record_sewa s ON s.id_pelanggan = p.id_pelanggan
ORDER BY p.id_pelanggan, s.id_sewa;

-- Q03 [AGREGASI] Jumlah kunjungan dan total belanja tiap pelanggan
SELECT p.nama_pelanggan, COUNT(s.id_sewa) AS kunjungan, SUM(s.total_harga) AS total_belanja
FROM pelanggan p
JOIN record_sewa s ON s.id_pelanggan = p.id_pelanggan
GROUP BY p.id_pelanggan, p.nama_pelanggan
ORDER BY total_belanja DESC;

-- Q04 [AGREGASI] Pelanggan yang datang lebih dari sekali
SELECT p.nama_pelanggan, COUNT(*) AS kunjungan
FROM pelanggan p
JOIN record_sewa s ON s.id_pelanggan = p.id_pelanggan
GROUP BY p.id_pelanggan, p.nama_pelanggan
HAVING COUNT(*) > 1;

-- Q05 [SUBQUERY] Transaksi dengan total di atas rata-rata
SELECT id_sewa, id_pelanggan, total_harga
FROM record_sewa
WHERE total_harga > (SELECT AVG(total_harga) FROM record_sewa)
ORDER BY total_harga DESC;

-- Q06 [SUBQUERY] Pelanggan yang pernah memakai ruang VIP
SELECT nama_pelanggan, no_telp_pelanggan
FROM pelanggan
WHERE id_pelanggan IN (
    SELECT id_pelanggan FROM record_sewa
    WHERE id_meja IN (SELECT id_meja FROM meja WHERE tipe_meja = 'VIP'));

-- ============================================================
-- Farrel Ifsal Kusumasyaputra (Meja & tarif)
-- ============================================================

-- Q07 [JOIN] Tarif Quickplay yang dipakai tiap transaksi
SELECT s.id_sewa, m.nomor_meja, m.tipe_meja, t.jenis_hari, t.harga AS harga_quickplay
FROM record_sewa s
JOIN meja m ON m.id_meja = s.id_meja
JOIN tarif t ON t.id_tarif = s.id_tarif
ORDER BY s.id_sewa;

-- Q08 [JOIN] Daftar harga yang berlaku untuk tiap meja
SELECT m.nomor_meja, m.kapasitas, t.jenis_hari, t.jenis_tarif, t.harga
FROM meja m
JOIN tarif t ON t.tipe_tarif = m.tipe_meja
ORDER BY m.id_meja, t.jenis_hari, t.jenis_tarif;

-- Q09 [AGREGASI] Jumlah meja dan total kapasitas tiap tipe
SELECT tipe_meja, COUNT(*) AS jumlah_meja, SUM(kapasitas) AS total_kapasitas
FROM meja
GROUP BY tipe_meja;

-- Q10 [AGREGASI] Pemakaian dan pendapatan tiap tipe meja
SELECT m.tipe_meja, COUNT(*) AS jumlah_sewa, SUM(s.jumlah_extend) AS jam_extend,
       SUM(s.total_harga) AS total_nilai
FROM record_sewa s
JOIN meja m ON m.id_meja = s.id_meja
GROUP BY m.tipe_meja;

-- Q11 [SUBQUERY] Meja yang belum pernah dipakai
SELECT m.nomor_meja, m.tipe_meja
FROM meja m
WHERE NOT EXISTS (SELECT 1 FROM record_sewa s WHERE s.id_meja = m.id_meja);

-- Q12 [SUBQUERY] Tarif yang lebih mahal dari rata-rata jenis tarifnya
SELECT t.tipe_tarif, t.jenis_hari, t.jenis_tarif, t.harga
FROM tarif t
WHERE t.harga > (SELECT AVG(x.harga) FROM tarif x WHERE x.jenis_tarif = t.jenis_tarif);

-- ============================================================
-- Muhammad Yasin Thalib Santoso (Board game)
-- ============================================================

-- Q13 [JOIN] Game yang dimainkan pada tiap transaksi
SELECT d.id_sewa, b.judul, d.id_eksemplar
FROM detail_pakai d
JOIN eksemplar_board_games e ON e.id_eksemplar = d.id_eksemplar
JOIN board_games b ON b.id_board_game = e.id_board_game
ORDER BY d.id_sewa;

-- Q14 [JOIN] Eksemplar yang tidak bisa dipakai
SELECT e.id_eksemplar, b.judul, e.kondisi, e.status_eksemplar
FROM eksemplar_board_games e
JOIN board_games b ON b.id_board_game = e.id_board_game
WHERE e.status_eksemplar = 'Tidak Tersedia';

-- Q15 [AGREGASI] Jumlah eksemplar total dan yang tersedia tiap judul
SELECT b.judul, COUNT(e.id_eksemplar) AS total,
       SUM(e.status_eksemplar = 'Tersedia') AS tersedia
FROM board_games b
LEFT JOIN eksemplar_board_games e ON e.id_board_game = b.id_board_game
GROUP BY b.id_board_game, b.judul;

-- Q16 [AGREGASI] Kategori game yang paling sering dimainkan
SELECT b.kategori, COUNT(*) AS kali_dimainkan
FROM detail_pakai d
JOIN eksemplar_board_games e ON e.id_eksemplar = d.id_eksemplar
JOIN board_games b ON b.id_board_game = e.id_board_game
GROUP BY b.kategori
ORDER BY kali_dimainkan DESC;

-- Q17 [SUBQUERY] Eksemplar yang belum pernah dimainkan
SELECT e.id_eksemplar, e.id_board_game, e.status_eksemplar
FROM eksemplar_board_games e
WHERE e.id_eksemplar NOT IN (SELECT id_eksemplar FROM detail_pakai);

-- Q18 [SUBQUERY] Game dengan pemain maksimal di atas rata-rata
SELECT judul, min_pemain, max_pemain
FROM board_games
WHERE max_pemain > (SELECT AVG(max_pemain) FROM board_games)
ORDER BY max_pemain DESC;

-- ============================================================
-- Nairo Tammuz Yehuda Purba (Petugas)
-- ============================================================

-- Q19 [JOIN] Kasir dan Game Master pada tiap transaksi
SELECT s.id_sewa, k.nama_petugas AS kasir, g.nama_petugas AS game_master
FROM record_sewa s
JOIN petugas k ON k.id_petugas = s.id_kasir
LEFT JOIN petugas g ON g.id_petugas = s.id_game_master
ORDER BY s.id_sewa;

-- Q20 [JOIN] Laporan kendala beserta nama pelapor
SELECT l.id_laporan, p.nama_petugas, p.jabatan, l.jenis_kendala, l.tanggal_lapor
FROM laporan_kendala l
JOIN petugas p ON p.id_petugas = l.id_petugas
ORDER BY l.tanggal_lapor;

-- Q21 [AGREGASI] Jumlah karyawan tiap jabatan
SELECT jabatan, COUNT(*) AS jumlah
FROM petugas
GROUP BY jabatan;

-- Q22 [AGREGASI] Jumlah sesi yang didampingi tiap Game Master
SELECT p.nama_petugas, COUNT(s.id_sewa) AS jumlah_sesi
FROM petugas p
LEFT JOIN record_sewa s ON s.id_game_master = p.id_petugas
WHERE p.jabatan = 'Game Master'
GROUP BY p.id_petugas, p.nama_petugas
ORDER BY jumlah_sesi DESC;

-- Q23 [SUBQUERY] Game Master yang belum pernah mendampingi
SELECT nama_petugas
FROM petugas
WHERE jabatan = 'Game Master'
  AND id_petugas NOT IN (
    SELECT id_game_master FROM record_sewa WHERE id_game_master IS NOT NULL);

-- Q24 [SUBQUERY] Game Master dengan sesi di atas rata-rata
SELECT p.nama_petugas, x.jumlah
FROM petugas p
JOIN (SELECT id_game_master, COUNT(*) AS jumlah FROM record_sewa
      WHERE id_game_master IS NOT NULL GROUP BY id_game_master) x
  ON x.id_game_master = p.id_petugas
WHERE x.jumlah > (
    SELECT COUNT(*) / COUNT(DISTINCT id_game_master) FROM record_sewa
    WHERE id_game_master IS NOT NULL);

-- ============================================================
-- Rayy Ahsan Muhammad (Pembayaran & kendala)
-- ============================================================

-- Q25 [JOIN] Tagihan yang belum dibayar
SELECT s.id_sewa, p.nama_pelanggan, p.no_telp_pelanggan, s.total_harga
FROM record_sewa s
JOIN pelanggan p ON p.id_pelanggan = s.id_pelanggan
WHERE s.status_sewa = 'Selesai' AND s.waktu_bayar IS NULL;

-- Q26 [JOIN] Kendala beserta pelanggan dan judul game terkait
SELECT l.id_laporan, l.jenis_kendala, p.nama_pelanggan, b.judul, l.keterangan
FROM laporan_kendala l
LEFT JOIN record_sewa s ON s.id_sewa = l.id_sewa
LEFT JOIN pelanggan p ON p.id_pelanggan = s.id_pelanggan
LEFT JOIN eksemplar_board_games e ON e.id_eksemplar = l.id_eksemplar
LEFT JOIN board_games b ON b.id_board_game = e.id_board_game;

-- Q27 [AGREGASI] Pendapatan per metode pembayaran
SELECT metode_pembayaran, COUNT(*) AS jumlah, SUM(total_harga) AS total
FROM record_sewa
WHERE waktu_bayar IS NOT NULL
GROUP BY metode_pembayaran
ORDER BY total DESC;

-- Q28 [AGREGASI] Pendapatan per bulan
SELECT DATE_FORMAT(waktu_bayar, '%Y-%m') AS bulan, COUNT(*) AS transaksi,
       SUM(total_harga) AS pendapatan
FROM record_sewa
WHERE waktu_bayar IS NOT NULL
GROUP BY bulan
ORDER BY bulan;

-- Q29 [SUBQUERY] Transaksi yang memiliki laporan kendala
SELECT s.id_sewa, s.id_meja, s.total_harga
FROM record_sewa s
WHERE EXISTS (SELECT 1 FROM laporan_kendala l WHERE l.id_sewa = s.id_sewa);

-- Q30 [SUBQUERY] Pembayaran lunas dengan nilai tertinggi
SELECT id_sewa, metode_pembayaran, total_harga, waktu_bayar
FROM record_sewa
WHERE total_harga = (
    SELECT MAX(total_harga) FROM record_sewa WHERE waktu_bayar IS NOT NULL)
  AND waktu_bayar IS NOT NULL;
