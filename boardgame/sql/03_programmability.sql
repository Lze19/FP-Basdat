-- ============================================================
-- Objek pemrograman basis data (View, Function, Procedure, Trigger)
-- Jalankan SETELAH 01_DDL.sql dan 02_seed.sql.
-- phpMyAdmin: tab SQL, tempel seluruh isi file (DELIMITER didukung), klik Go.
-- ============================================================
USE db_fp;

-- ---------------------- VIEW ----------------------
CREATE OR REPLACE VIEW v_ketersediaan_game AS
SELECT b.id_board_game, b.judul, b.kategori, b.min_pemain, b.max_pemain,
       COUNT(e.id_eksemplar) AS total,
       COALESCE(SUM(e.kondisi = 'Baik' AND e.status_eksemplar = 'Tersedia'), 0) AS tersedia
FROM board_games b
LEFT JOIN eksemplar_board_games e ON e.id_board_game = b.id_board_game
GROUP BY b.id_board_game, b.judul, b.kategori, b.min_pemain, b.max_pemain;

CREATE OR REPLACE VIEW v_jadwal_meja AS
SELECT s.id_sewa, s.id_meja, m.nomor_meja, m.tipe_meja,
       s.waktu_mulai_rencana AS mulai,
       s.waktu_mulai_rencana + INTERVAL (2 + s.jumlah_extend) HOUR AS selesai,
       s.status_sewa
FROM record_sewa s JOIN meja m ON m.id_meja = s.id_meja
WHERE s.status_sewa IN ('Dipesan', 'Berlangsung');

CREATE OR REPLACE VIEW v_transaksi_lunas AS
SELECT s.id_sewa, s.id_pelanggan, m.tipe_meja, m.nomor_meja, s.metode_pembayaran,
       s.total_harga, s.jumlah_bayar, s.waktu_bayar
FROM record_sewa s JOIN meja m ON m.id_meja = s.id_meja
WHERE s.waktu_bayar IS NOT NULL;

DELIMITER $$

-- ---------------------- FUNCTION ----------------------
-- Total biaya = tarif Quickplay (id_tarif) + tarif Extend (tipe meja & jenis hari yang sama) x jumlah_extend
DROP FUNCTION IF EXISTS fn_total_sewa$$
CREATE FUNCTION fn_total_sewa(p_id_sewa VARCHAR(15)) RETURNS DECIMAL(12,2)
READS SQL DATA
BEGIN
  DECLARE v_tipe VARCHAR(10);
  DECLARE v_hari VARCHAR(10);
  DECLARE v_ext  TINYINT UNSIGNED;
  DECLARE v_qp   DECIMAL(10,2);
  DECLARE v_ex   DECIMAL(10,2);

  SELECT m.tipe_meja,
         IF(DAYOFWEEK(s.waktu_mulai_rencana) IN (1,7), 'Weekend', 'Weekday'),
         s.jumlah_extend, t.harga
    INTO v_tipe, v_hari, v_ext, v_qp
  FROM record_sewa s
  JOIN meja  m ON m.id_meja  = s.id_meja
  JOIN tarif t ON t.id_tarif = s.id_tarif
  WHERE s.id_sewa = p_id_sewa;

  SELECT harga INTO v_ex FROM tarif
  WHERE tipe_tarif = v_tipe AND jenis_hari = v_hari AND jenis_tarif = 'Extend';

  RETURN v_qp + IFNULL(v_ex, 0) * v_ext;
END$$

-- ---------------------- PROCEDURE ----------------------
-- Check-out: hitung total, tutup sesi, meja menunggu pemeriksaan penjaga.
-- Dijalankan di dalam transaksi pemanggil (atomik bersama langkah lain).
DROP PROCEDURE IF EXISTS sp_checkout$$
CREATE PROCEDURE sp_checkout(IN p_id_sewa VARCHAR(15), IN p_waktu DATETIME)
BEGIN
  DECLARE v_status VARCHAR(15);
  DECLARE v_in     DATETIME;
  DECLARE v_meja   VARCHAR(10);

  SELECT status_sewa, waktu_check_in, id_meja INTO v_status, v_in, v_meja
  FROM record_sewa WHERE id_sewa = p_id_sewa;

  IF v_status IS NULL OR v_status <> 'Berlangsung' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Check-out ditolak: sesi tidak sedang berlangsung';
  END IF;
  IF p_waktu <= v_in THEN SET p_waktu = v_in + INTERVAL 1 SECOND; END IF;

  UPDATE record_sewa
     SET status_sewa = 'Selesai', waktu_check_out = p_waktu, total_harga = fn_total_sewa(p_id_sewa)
   WHERE id_sewa = p_id_sewa;
  UPDATE meja SET status_meja = 'Perlu Dirapikan' WHERE id_meja = v_meja;
END$$

-- Aturan: reservasi otomatis Hangus bila pelanggan belum check-in lebih dari 15 menit setelah jam mulai.
DROP PROCEDURE IF EXISTS sp_hanguskan_reservasi$$
CREATE PROCEDURE sp_hanguskan_reservasi(IN p_sekarang DATETIME)
BEGIN
  UPDATE record_sewa SET status_sewa = 'Hangus'
   WHERE status_sewa = 'Dipesan' AND waktu_check_in IS NULL
     AND waktu_mulai_rencana < p_sekarang - INTERVAL 15 MINUTE;
END$$

-- ---------------------- TRIGGER ----------------------
-- record_sewa (INSERT): jam operasional, jabatan petugas, kesesuaian tarif, tidak bentrok
DROP TRIGGER IF EXISTS trg_sewa_bi$$
CREATE TRIGGER trg_sewa_bi BEFORE INSERT ON record_sewa FOR EACH ROW
BEGIN
  DECLARE v_tipe VARCHAR(10);

  IF TIME(NEW.waktu_mulai_rencana) < '10:00:00' OR TIME(NEW.waktu_mulai_rencana) > '21:00:00' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Waktu mulai harus 10.00-21.00 (sesi minimal 2 jam, tutup 23.00)';
  END IF;

  IF NOT EXISTS (SELECT 1 FROM petugas WHERE id_petugas = NEW.id_kasir AND jabatan = 'Kasir') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'id_kasir harus petugas berjabatan Kasir';
  END IF;
  IF NEW.id_game_master IS NOT NULL
     AND NOT EXISTS (SELECT 1 FROM petugas WHERE id_petugas = NEW.id_game_master AND jabatan = 'Game Master') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'id_game_master harus petugas berjabatan Game Master';
  END IF;

  SELECT tipe_meja INTO v_tipe FROM meja WHERE id_meja = NEW.id_meja;
  IF NOT EXISTS (SELECT 1 FROM tarif
                 WHERE id_tarif = NEW.id_tarif AND tipe_tarif = v_tipe AND jenis_tarif = 'Quickplay'
                   AND jenis_hari = IF(DAYOFWEEK(NEW.waktu_mulai_rencana) IN (1,7), 'Weekend', 'Weekday')) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Tarif tidak sesuai tipe meja / jenis hari / bukan Quickplay';
  END IF;

  IF NEW.status_sewa IN ('Dipesan', 'Berlangsung') AND EXISTS (
       SELECT 1 FROM record_sewa s
       WHERE s.id_meja = NEW.id_meja AND s.status_sewa IN ('Dipesan', 'Berlangsung')
         AND s.waktu_mulai_rencana < NEW.waktu_mulai_rencana + INTERVAL 2 HOUR
         AND s.waktu_mulai_rencana + INTERVAL (2 + s.jumlah_extend) HOUR > NEW.waktu_mulai_rencana) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Meja sudah dipesan/dipakai pada rentang waktu tersebut';
  END IF;
END$$

-- record_sewa (UPDATE): status final, pembayaran, kelengkapan data, aturan extend
DROP TRIGGER IF EXISTS trg_sewa_bu$$
CREATE TRIGGER trg_sewa_bu BEFORE UPDATE ON record_sewa FOR EACH ROW
BEGIN
  IF OLD.status_sewa IN ('Selesai', 'Hangus', 'Batal') AND NEW.status_sewa <> OLD.status_sewa THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Status final (Selesai/Hangus/Batal) tidak dapat diubah';
  END IF;
  IF NEW.waktu_bayar IS NOT NULL AND NEW.status_sewa <> 'Selesai' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Pembayaran hanya untuk transaksi berstatus Selesai';
  END IF;
  IF NEW.status_sewa = 'Berlangsung' AND NEW.waktu_check_in IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Sesi Berlangsung wajib memiliki waktu check-in';
  END IF;
  IF NEW.status_sewa = 'Selesai' AND (NEW.waktu_check_out IS NULL OR NEW.total_harga IS NULL) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Sesi Selesai wajib memiliki waktu check-out dan total harga';
  END IF;

  IF NEW.jumlah_extend > OLD.jumlah_extend THEN
    IF NEW.status_sewa <> 'Berlangsung' THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Extend hanya untuk sesi yang sedang berlangsung';
    END IF;
    IF NEW.waktu_mulai_rencana + INTERVAL (2 + NEW.jumlah_extend) HOUR
       > TIMESTAMP(DATE(NEW.waktu_mulai_rencana), '23:00:00') THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Extend melewati jam tutup (23.00)';
    END IF;
    IF EXISTS (SELECT 1 FROM record_sewa s
               WHERE s.id_meja = NEW.id_meja AND s.id_sewa <> NEW.id_sewa
                 AND s.status_sewa IN ('Dipesan', 'Berlangsung')
                 AND s.waktu_mulai_rencana < NEW.waktu_mulai_rencana + INTERVAL (2 + NEW.jumlah_extend) HOUR
                 AND s.waktu_mulai_rencana + INTERVAL (2 + s.jumlah_extend) HOUR > NEW.waktu_mulai_rencana) THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Extend bentrok dengan reservasi berikutnya';
    END IF;
  END IF;
END$$

-- detail_pakai: satu eksemplar hanya untuk satu sesi pada satu waktu
DROP TRIGGER IF EXISTS trg_detail_pakai_bi$$
CREATE TRIGGER trg_detail_pakai_bi BEFORE INSERT ON detail_pakai FOR EACH ROW
BEGIN
  IF (SELECT status_sewa FROM record_sewa WHERE id_sewa = NEW.id_sewa) <> 'Berlangsung' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Board game hanya dapat dicatat pada sesi yang sedang berlangsung';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM eksemplar_board_games
                 WHERE id_eksemplar = NEW.id_eksemplar AND kondisi = 'Baik' AND status_eksemplar = 'Tersedia') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Eksemplar tidak tersedia (sedang dipakai / rusak / hilang)';
  END IF;
END$$

DROP TRIGGER IF EXISTS trg_detail_pakai_ai$$
CREATE TRIGGER trg_detail_pakai_ai AFTER INSERT ON detail_pakai FOR EACH ROW
BEGIN
  UPDATE eksemplar_board_games SET status_eksemplar = 'Dipakai' WHERE id_eksemplar = NEW.id_eksemplar;
END$$

-- laporan_kendala: eksemplar yang dilaporkan rusak/hilang otomatis tidak tersedia
DROP TRIGGER IF EXISTS trg_laporan_ai$$
CREATE TRIGGER trg_laporan_ai AFTER INSERT ON laporan_kendala FOR EACH ROW
BEGIN
  IF NEW.id_eksemplar IS NOT NULL THEN
    UPDATE eksemplar_board_games
       SET kondisi = NEW.jenis_kendala, status_eksemplar = 'Tidak Tersedia'
     WHERE id_eksemplar = NEW.id_eksemplar;
  END IF;
END$$

-- penilaian_pelanggan: review hanya setelah sesi selesai
DROP TRIGGER IF EXISTS trg_penilaian_bi$$
CREATE TRIGGER trg_penilaian_bi BEFORE INSERT ON penilaian_pelanggan FOR EACH ROW
BEGIN
  IF (SELECT status_sewa FROM record_sewa WHERE id_sewa = NEW.id_sewa) <> 'Selesai' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Review hanya dapat diberikan untuk transaksi yang sudah Selesai';
  END IF;
END$$

DELIMITER ;
