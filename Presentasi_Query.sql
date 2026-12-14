
##BUAT PRESENTASI##

#NAIRO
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


#RAYY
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

#IFSAL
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

-- S6
(SELECT 1 FROM petugas WHERE id_petugas = NEW.id_kasir AND jabatan = 'Kasir') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'id_kasir harus petugas berjabatan Kasir'

-- S11
(SELECT 1 FROM eksemplar_board_games
                 WHERE id_eksemplar = NEW.id_eksemplar AND kondisi = 'Baik' AND status_eksemplar = 'Tersedia') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Eksemplar tidak tersedia (sedang dipakai / rusak / hilang)';

#YASIN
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

-- S7
(SELECT 1 FROM petugas WHERE id_petugas = NEW.id_game_master AND jabatan = 'Game Master') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'id_game_master harus petugas berjabatan Game Master'

-- S9
(SELECT 1 FROM tarif
                 WHERE id_tarif = NEW.id_tarif AND tipe_tarif = v_tipe AND jenis_tarif = 'Quickplay'
                   AND jenis_hari = IF(DAYOFWEEK(NEW.waktu_check_in) IN (1,7), 'Weekend', 'Weekday')) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Tarif tidak sesuai tipe meja / jenis hari / bukan Quickplay'

-- S10
SELECT status_sewa FROM record_sewa WHERE id_sewa = NEW.id_sewa) <> 'Berlangsung' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Board game hanya dapat dicatat pada sesi yang sedang berlangsung'


#KENOJI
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

-- A7. Nomor ID sewa berikutnya (agregasi MAX)
-- LOKASI: koneksi.php baris 52
SELECT IFNULL(MAX(CAST(SUBSTRING(id_sewa, 3) AS UNSIGNED)), 0) + 1 AS n
FROM record_sewa WHERE id_sewa LIKE 'SW%';
-- Di balik layar: membuat nomor ID otomatis untuk transaksi sewa baru, supaya ID tidak kembar.

-- A8. Jumlah petugas berjabatan Kasir (agregasi COUNT)
-- LOKASI: admin_master.php, sekitar baris 76-86 (cek di file)
SELECT COUNT(*) AS c FROM petugas WHERE jabatan = 'Kasir';
-- Di balik layar: saat Admin mengubah/menghapus karyawan, menjaga agar minimal ada 1 Kasir.

-- S15. Eksemplar yang pernah dilaporkan hilang atau rusak (subquery dengan IN)
-- LOKASI: query analisis tambahan, tidak dipasang di web
SELECT id_eksemplar, id_board_game, kondisi, status_eksemplar
FROM eksemplar_board_games
WHERE id_eksemplar IN (SELECT id_eksemplar
                       FROM laporan_kendala
                       WHERE id_eksemplar IS NOT NULL)
ORDER BY id_eksemplar;
-- Kegunaan: daftar eksemplar yang perlu diperbaiki atau diganti.

-- S16. Pelanggan yang pernah menyewa meja VIP (subquery bertingkat)
-- LOKASI: query analisis tambahan, tidak dipasang di web
SELECT nama_pelanggan, no_telp_pelanggan
FROM pelanggan
WHERE id_pelanggan IN (SELECT id_pelanggan
                       FROM record_sewa
                       WHERE id_meja IN (SELECT id_meja FROM meja WHERE tipe_meja = 'VIP'))
ORDER BY nama_pelanggan;
-- Kegunaan: sasaran promo khusus pelanggan VIP.