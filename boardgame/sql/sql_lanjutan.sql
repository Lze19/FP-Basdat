-- ============================================================
-- SQL LANJUTAN db_fp: JOIN, agregasi/GROUP BY, subquery
-- Dibagi 5 topik x (2 JOIN + 2 agregasi + 2 subquery) = 1 topik per anggota kelompok.
-- Semua query memakai data seed (jalankan satu per satu / blok per blok).
-- ============================================================
USE db_fp;

-- ================= TOPIK 1: Reservasi & Pelanggan =================
-- [JOIN-1] Jadwal reservasi yang masih menunggu check-in
SELECT s.id_sewa, p.nama_pelanggan, p.no_telp_pelanggan, m.nomor_meja, s.waktu_mulai_rencana, s.dp_reservasi
FROM record_sewa s
JOIN pelanggan p ON p.id_pelanggan = s.id_pelanggan
JOIN meja m ON m.id_meja = s.id_meja
WHERE s.status_sewa = 'Dipesan'
ORDER BY s.waktu_mulai_rencana;

-- [JOIN-2] Riwayat sewa tiap pelanggan beserta tarif Quickplay yang dipakai
SELECT p.nama_pelanggan, s.id_sewa, s.jenis_sewa, t.tipe_tarif, t.jenis_hari, t.harga AS harga_quickplay,
       s.jumlah_extend, s.total_harga
FROM pelanggan p
JOIN record_sewa s ON s.id_pelanggan = p.id_pelanggan
JOIN tarif t ON t.id_tarif = s.id_tarif
ORDER BY p.nama_pelanggan, s.waktu_mulai_rencana;

-- [AGREGASI-1] Jumlah sewa selesai dan total belanja per pelanggan
SELECT p.id_pelanggan, p.nama_pelanggan, COUNT(*) AS jumlah_sewa, SUM(s.total_harga) AS total_belanja
FROM pelanggan p
JOIN record_sewa s ON s.id_pelanggan = p.id_pelanggan
WHERE s.status_sewa = 'Selesai'
GROUP BY p.id_pelanggan, p.nama_pelanggan
HAVING COUNT(*) >= 1
ORDER BY total_belanja DESC;

-- [AGREGASI-2] Sebaran transaksi per status dan jenis sewa
SELECT status_sewa, jenis_sewa, COUNT(*) AS jumlah
FROM record_sewa
GROUP BY status_sewa, jenis_sewa
ORDER BY status_sewa, jenis_sewa;

-- [SUBQUERY-1] Pelanggan yang pernah menyewa ruang VIP
SELECT nama_pelanggan
FROM pelanggan
WHERE id_pelanggan IN (SELECT s.id_pelanggan
                       FROM record_sewa s JOIN meja m ON m.id_meja = s.id_meja
                       WHERE m.tipe_meja = 'VIP');

-- [SUBQUERY-2] Pelanggan yang belum pernah memberi review
SELECT p.nama_pelanggan
FROM pelanggan p
WHERE NOT EXISTS (SELECT 1 FROM record_sewa s
                  JOIN penilaian_pelanggan n ON n.id_sewa = s.id_sewa
                  WHERE s.id_pelanggan = p.id_pelanggan);

-- ================= TOPIK 2: Meja & Tarif =================
-- [JOIN-3] Daftar meja beserta tarif Quickplay weekday/weekend sesuai tipenya
SELECT m.nomor_meja, m.tipe_meja, m.kapasitas, t.jenis_hari, t.harga
FROM meja m
JOIN tarif t ON t.tipe_tarif = m.tipe_meja
WHERE t.jenis_tarif = 'Quickplay'
ORDER BY m.id_meja, t.jenis_hari;

-- [JOIN-4] Status meja beserta reservasi/sesi aktifnya (LEFT JOIN: meja kosong tetap tampil)
SELECT m.nomor_meja, m.status_meja, s.id_sewa, s.status_sewa, s.waktu_mulai_rencana
FROM meja m
LEFT JOIN record_sewa s ON s.id_meja = m.id_meja AND s.status_sewa IN ('Dipesan', 'Berlangsung')
ORDER BY m.id_meja, s.waktu_mulai_rencana;

-- [AGREGASI-3] Rata-rata durasi sesi (menit) per tipe meja
SELECT m.tipe_meja, COUNT(*) AS jumlah_sesi,
       ROUND(AVG(TIMESTAMPDIFF(MINUTE, s.waktu_check_in, s.waktu_check_out))) AS rata_menit
FROM record_sewa s JOIN meja m ON m.id_meja = s.id_meja
WHERE s.status_sewa = 'Selesai'
GROUP BY m.tipe_meja;

-- [AGREGASI-4] Frekuensi pemakaian tiap meja
SELECT m.nomor_meja, COUNT(s.id_sewa) AS jumlah_pakai
FROM meja m
LEFT JOIN record_sewa s ON s.id_meja = m.id_meja AND s.status_sewa = 'Selesai'
GROUP BY m.id_meja, m.nomor_meja
ORDER BY jumlah_pakai DESC, m.id_meja;

-- [SUBQUERY-3] Meja yang belum pernah dipakai
SELECT nomor_meja
FROM meja
WHERE id_meja NOT IN (SELECT id_meja FROM record_sewa WHERE status_sewa = 'Selesai');

-- [SUBQUERY-4] Tarif Quickplay yang harganya di atas rata-rata
SELECT id_tarif, tipe_tarif, jenis_hari, harga
FROM tarif
WHERE jenis_tarif = 'Quickplay'
  AND harga > (SELECT AVG(harga) FROM tarif WHERE jenis_tarif = 'Quickplay');

-- ================= TOPIK 3: Board Game & Eksemplar =================
-- [JOIN-5] Inventaris eksemplar beserta judul dan kondisinya
SELECT e.id_eksemplar, b.judul, b.kategori, e.kondisi, e.status_eksemplar
FROM eksemplar_board_games e
JOIN board_games b ON b.id_board_game = e.id_board_game
ORDER BY b.judul, e.id_eksemplar;

-- [JOIN-6] Board game yang dimainkan pada tiap sesi (relasi M:N lewat detail_pakai)
SELECT s.id_sewa, m.nomor_meja, b.judul, e.id_eksemplar
FROM detail_pakai d
JOIN record_sewa s ON s.id_sewa = d.id_sewa
JOIN meja m ON m.id_meja = s.id_meja
JOIN eksemplar_board_games e ON e.id_eksemplar = d.id_eksemplar
JOIN board_games b ON b.id_board_game = e.id_board_game
ORDER BY s.id_sewa;

-- [AGREGASI-5] Jumlah eksemplar total vs tersedia per judul
SELECT b.judul, COUNT(e.id_eksemplar) AS total_eksemplar,
       SUM(e.kondisi = 'Baik' AND e.status_eksemplar = 'Tersedia') AS tersedia
FROM board_games b
LEFT JOIN eksemplar_board_games e ON e.id_board_game = b.id_board_game
GROUP BY b.id_board_game, b.judul;

-- [AGREGASI-6] Lima board game paling sering dimainkan
SELECT b.judul, COUNT(*) AS kali_dimainkan
FROM detail_pakai d
JOIN eksemplar_board_games e ON e.id_eksemplar = d.id_eksemplar
JOIN board_games b ON b.id_board_game = e.id_board_game
GROUP BY b.id_board_game, b.judul
ORDER BY kali_dimainkan DESC, b.judul
LIMIT 5;

-- [SUBQUERY-5] Judul yang punya eksemplar rusak/hilang
SELECT judul
FROM board_games b
WHERE EXISTS (SELECT 1 FROM eksemplar_board_games e
              WHERE e.id_board_game = b.id_board_game AND e.kondisi IN ('Rusak', 'Hilang'));

-- [SUBQUERY-6] Judul yang belum pernah dimainkan
SELECT judul
FROM board_games
WHERE id_board_game NOT IN (SELECT e.id_board_game
                            FROM detail_pakai d JOIN eksemplar_board_games e ON e.id_eksemplar = d.id_eksemplar);

-- ================= TOPIK 4: Petugas & Operasional =================
-- [JOIN-7] Transaksi yang dibuka tiap kasir
SELECT k.nama_petugas AS kasir, s.id_sewa, s.waktu_check_in, s.status_sewa
FROM record_sewa s
JOIN petugas k ON k.id_petugas = s.id_kasir
ORDER BY s.waktu_mulai_rencana DESC;

-- [JOIN-8] Sesi beserta pelanggan, meja, dan Game Master pendamping (LEFT JOIN: GM boleh kosong)
SELECT s.id_sewa, p.nama_pelanggan, m.nomor_meja, gm.nama_petugas AS game_master
FROM record_sewa s
JOIN pelanggan p ON p.id_pelanggan = s.id_pelanggan
JOIN meja m ON m.id_meja = s.id_meja
LEFT JOIN petugas gm ON gm.id_petugas = s.id_game_master
WHERE s.status_sewa IN ('Selesai', 'Berlangsung')
ORDER BY s.waktu_mulai_rencana DESC;

-- [AGREGASI-7] Jumlah transaksi dan nilai transaksi yang ditangani kasir
SELECT k.nama_petugas, COUNT(*) AS jumlah_transaksi, SUM(s.total_harga) AS total_ditangani
FROM petugas k
JOIN record_sewa s ON s.id_kasir = k.id_petugas
WHERE k.jabatan = 'Kasir'
GROUP BY k.id_petugas, k.nama_petugas;

-- [AGREGASI-8] Jumlah sesi yang didampingi tiap Game Master
SELECT gm.nama_petugas, COUNT(*) AS sesi_didampingi
FROM petugas gm
JOIN record_sewa s ON s.id_game_master = gm.id_petugas
GROUP BY gm.id_petugas, gm.nama_petugas
ORDER BY sesi_didampingi DESC, gm.nama_petugas;

-- [SUBQUERY-7] Game Master yang belum pernah mendampingi sesi
SELECT nama_petugas
FROM petugas
WHERE jabatan = 'Game Master'
  AND id_petugas NOT IN (SELECT id_game_master FROM record_sewa WHERE id_game_master IS NOT NULL);

-- [SUBQUERY-8] Petugas yang pernah membuat laporan kendala
SELECT nama_petugas, jabatan
FROM petugas
WHERE id_petugas IN (SELECT id_petugas FROM laporan_kendala);

-- ================= TOPIK 5: Pembayaran, Review & Kendala =================
-- [JOIN-9] Rincian transaksi lunas (dasar nota)
SELECT s.id_sewa, p.nama_pelanggan, m.nomor_meja, s.total_harga, s.dp_reservasi,
       s.jumlah_bayar, s.metode_pembayaran, s.waktu_bayar
FROM record_sewa s
JOIN pelanggan p ON p.id_pelanggan = s.id_pelanggan
JOIN meja m ON m.id_meja = s.id_meja
WHERE s.waktu_bayar IS NOT NULL
ORDER BY s.waktu_bayar DESC;

-- [JOIN-10] Review pelanggan beserta meja yang digunakan
SELECT n.id_penilaian, p.nama_pelanggan, m.nomor_meja,
       n.skor_kenyamanan, n.skor_kebersihan, n.skor_kepuasan, n.skor_keramahan, n.komentar
FROM penilaian_pelanggan n
JOIN record_sewa s ON s.id_sewa = n.id_sewa
JOIN pelanggan p ON p.id_pelanggan = s.id_pelanggan
JOIN meja m ON m.id_meja = s.id_meja;

-- [AGREGASI-9] Pendapatan per metode pembayaran
SELECT metode_pembayaran, COUNT(*) AS jumlah_transaksi, SUM(total_harga) AS total_pendapatan
FROM record_sewa
WHERE waktu_bayar IS NOT NULL
GROUP BY metode_pembayaran
ORDER BY total_pendapatan DESC;

-- [AGREGASI-10] Rata-rata skor review per tipe meja
SELECT m.tipe_meja, COUNT(*) AS jumlah_review,
       ROUND(AVG(n.skor_kenyamanan), 2) AS kenyamanan, ROUND(AVG(n.skor_kebersihan), 2) AS kebersihan,
       ROUND(AVG(n.skor_kepuasan), 2) AS kepuasan, ROUND(AVG(n.skor_keramahan), 2) AS keramahan
FROM penilaian_pelanggan n
JOIN record_sewa s ON s.id_sewa = n.id_sewa
JOIN meja m ON m.id_meja = s.id_meja
GROUP BY m.tipe_meja;

-- [SUBQUERY-9] Transaksi dengan total di atas rata-rata
SELECT id_sewa, total_harga
FROM record_sewa
WHERE total_harga > (SELECT AVG(total_harga) FROM record_sewa WHERE total_harga IS NOT NULL)
ORDER BY total_harga DESC;

-- [SUBQUERY-10] Transaksi yang memiliki laporan kendala
SELECT id_sewa, status_sewa, total_harga
FROM record_sewa
WHERE id_sewa IN (SELECT id_sewa FROM laporan_kendala WHERE id_sewa IS NOT NULL);

-- ================= Objek pemrograman basis data =================
SELECT * FROM v_ketersediaan_game;                -- view: stok game
SELECT * FROM v_jadwal_meja ORDER BY mulai;       -- view: jadwal meja aktif
SELECT * FROM v_transaksi_lunas;                  -- view: dasar laporan pendapatan
SELECT id_sewa, total_harga, fn_total_sewa(id_sewa) AS total_dihitung_fungsi
FROM record_sewa WHERE status_sewa = 'Selesai';   -- function: harus sama dengan total_harga
