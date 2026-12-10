-- ============================================================
-- SKENARIO PENGUJIAN db_fp (Bab 5: skenario, hasil aktual, kesimpulan)
-- Jalankan satu per satu di phpMyAdmin. Kolom "Harapan" = hasil yang seharusnya terjadi.
-- Jalankan setelah DDL.sql + seed.sql + programmability.sql
-- ============================================================
USE db_fp;

-- ---------- A. Constraint dasar (input harus DITOLAK) ----------
-- U01 UNIQUE: no. telepon pelanggan sama.        Harapan: ERROR 1062 Duplicate entry
INSERT INTO pelanggan VALUES ('PL0099', 'Dobel Telp', '081300000001');
-- U02 CHECK: kapasitas meja 0.                    Harapan: ERROR CONSTRAINT ck_meja_kapasitas failed
INSERT INTO meja (id_meja, tipe_meja, nomor_meja, kapasitas) VALUES ('M99', 'Umum', 'Umum 99', 0);
-- U03 CHECK: harga tarif negatif.                 Harapan: ERROR CONSTRAINT ck_tarif_harga failed
INSERT INTO tarif VALUES ('T99', 'Umum', 'Weekday', 'Quickplay', -1000);
-- U04 UNIQUE: kombinasi tarif sudah ada.          Harapan: ERROR 1062 (uq_tarif)
INSERT INTO tarif VALUES ('T98', 'Umum', 'Weekday', 'Quickplay', 45000);
-- U05 CHECK: max_pemain < min_pemain.             Harapan: ERROR CONSTRAINT ck_bg_pemain failed
INSERT INTO board_games VALUES ('BG99', 'Game Salah', 'Uji', 5, 2);
-- U06 CHECK: skor review 6.                       Harapan: ERROR CONSTRAINT ck_skor_kenyamanan failed
INSERT INTO penilaian_pelanggan VALUES ('RV999999', 'SW000008', 6, 5, 5, 5, 'skor di luar 1-5');
-- U07 ENUM: status meja tidak dikenal.            Harapan: ERROR (Data truncated / invalid ENUM)
UPDATE meja SET status_meja = 'Rusak' WHERE id_meja = 'M01';
-- U08 FK: pelanggan tidak terdaftar.              Harapan: ERROR 1452 foreign key (fk_sewa_pelanggan)
INSERT INTO record_sewa (id_sewa, id_pelanggan, id_meja, id_tarif, id_kasir, jenis_sewa, waktu_mulai_rencana)
VALUES ('SW900001', 'PL9999', 'M08', 'T01', 'P03', 'Reservasi', '2026-12-23 13:00:00');
-- U09 FK RESTRICT: hapus meja yang sudah punya transaksi.   Harapan: ERROR 1451
DELETE FROM meja WHERE id_meja = 'M01';

-- ---------- B. Aturan bisnis lewat TRIGGER (harus DITOLAK) ----------
-- U10 jam operasional: mulai 22.00.               Harapan: 'Waktu mulai harus 10.00-21.00 ...'
INSERT INTO record_sewa (id_sewa, id_pelanggan, id_meja, id_tarif, id_kasir, jenis_sewa, waktu_mulai_rencana)
VALUES ('SW900002', 'PL0001', 'M08', 'T01', 'P03', 'Reservasi', '2026-12-21 22:00:00');
-- U11 bentrok jadwal: M11 sudah dipesan 12 Des 13.00-15.00 (SW000014).   Harapan: 'Meja sudah dipesan/dipakai ...'
INSERT INTO record_sewa (id_sewa, id_pelanggan, id_meja, id_tarif, id_kasir, jenis_sewa, waktu_mulai_rencana)
VALUES ('SW900003', 'PL0001', 'M11', 'T07', 'P03', 'Reservasi', '2026-12-12 14:00:00');
-- U12 tarif tidak sesuai: meja VIP memakai tarif Umum.     Harapan: 'Tarif tidak sesuai tipe meja ...'
INSERT INTO record_sewa (id_sewa, id_pelanggan, id_meja, id_tarif, id_kasir, jenis_sewa, waktu_mulai_rencana)
VALUES ('SW900004', 'PL0001', 'M12', 'T01', 'P03', 'Reservasi', '2026-12-22 13:00:00');
-- U13 tarif weekday dipakai pada hari Sabtu (19 Des 2026).  Harapan: 'Tarif tidak sesuai ...'
INSERT INTO record_sewa (id_sewa, id_pelanggan, id_meja, id_tarif, id_kasir, jenis_sewa, waktu_mulai_rencana)
VALUES ('SW900005', 'PL0001', 'M08', 'T01', 'P03', 'Reservasi', '2026-12-19 13:00:00');
-- U14 kasir bukan berjabatan Kasir (G01 = Game Master).      Harapan: 'id_kasir harus petugas berjabatan Kasir'
INSERT INTO record_sewa (id_sewa, id_pelanggan, id_meja, id_tarif, id_kasir, jenis_sewa, waktu_mulai_rencana)
VALUES ('SW900006', 'PL0001', 'M08', 'T01', 'G01', 'Reservasi', '2026-12-23 13:00:00');
-- U15 board game dicatat pada sesi yang sudah Selesai.      Harapan: 'Board game hanya dapat dicatat ...'
INSERT INTO detail_pakai VALUES ('SW000001', 'BG04-02');
-- U16 review untuk transaksi yang belum Selesai (SW000014).  Harapan: 'Review hanya dapat diberikan ...'
INSERT INTO penilaian_pelanggan VALUES ('RV900001', 'SW000014', 5, 5, 5, 5, NULL);
-- U17 status final diubah (Selesai -> Berlangsung).          Harapan: 'Status final ... tidak dapat diubah'
UPDATE record_sewa SET status_sewa = 'Berlangsung' WHERE id_sewa = 'SW000001';
-- U18 pembayaran pada transaksi yang belum Selesai.          Harapan: 'Pembayaran hanya untuk ...'
UPDATE record_sewa SET waktu_bayar = NOW(), metode_pembayaran = 'Tunai', jumlah_bayar = 1 WHERE id_sewa = 'SW000014';

-- ---------- C. Transaksi: konsistensi saat berhasil & gagal ----------
-- T01 BERHASIL lalu di-ROLLBACK: sesi walk-in, 2 game, check-out (trigger + function + procedure)
START TRANSACTION;
  INSERT INTO record_sewa (id_sewa, id_pelanggan, id_meja, id_tarif, id_kasir, id_game_master, jenis_sewa,
                           waktu_mulai_rencana, waktu_check_in, status_sewa)
  VALUES ('SW900010', 'PL0001', 'M08', 'T01', 'P03', 'G01', 'Walk-in',
          '2026-12-23 13:00:00', '2026-12-23 13:00:00', 'Berlangsung');       -- 23 Des 2026 = Rabu (weekday)
  INSERT INTO detail_pakai VALUES ('SW900010', 'BG04-02');
  SELECT id_eksemplar, status_eksemplar FROM eksemplar_board_games WHERE id_eksemplar = 'BG04-02';  -- Harapan: Dipakai (trigger AFTER INSERT)
  UPDATE record_sewa SET jumlah_extend = 1 WHERE id_sewa = 'SW900010';        -- extend +1 jam diterima
  CALL sp_checkout('SW900010', '2026-12-23 15:30:00');
  SELECT id_sewa, status_sewa, total_harga FROM record_sewa WHERE id_sewa = 'SW900010';   -- Harapan: Selesai, 60000
  SELECT id_meja, status_meja FROM meja WHERE id_meja = 'M08';                            -- Harapan: Perlu Dirapikan
ROLLBACK;
SELECT COUNT(*) AS sisa_data_uji FROM record_sewa WHERE id_sewa = 'SW900010';             -- Harapan: 0 (batal total)
SELECT status_eksemplar FROM eksemplar_board_games WHERE id_eksemplar = 'BG04-02';        -- Harapan: Tersedia

-- T02 GAGAL di tengah transaksi: pelanggan baru ikut dibatalkan karena reservasinya ditolak
START TRANSACTION;
  INSERT INTO pelanggan VALUES ('PL0098', 'Uji Rollback', '081399999998');
  INSERT INTO record_sewa (id_sewa, id_pelanggan, id_meja, id_tarif, id_kasir, jenis_sewa, waktu_mulai_rencana)
  VALUES ('SW900011', 'PL0098', 'M11', 'T07', 'P03', 'Reservasi', '2026-12-12 14:00:00');   -- Harapan: ERROR bentrok
ROLLBACK;
SELECT COUNT(*) AS pelanggan_tersisa FROM pelanggan WHERE id_pelanggan = 'PL0098';        -- Harapan: 0

-- T03 Eksemplar tidak bisa dipakai dua sesi sekaligus
START TRANSACTION;
  INSERT INTO record_sewa (id_sewa, id_pelanggan, id_meja, id_tarif, id_kasir, id_game_master, jenis_sewa,
                           waktu_mulai_rencana, waktu_check_in, status_sewa)
  VALUES ('SW900012', 'PL0001', 'M08', 'T01', 'P03', 'G01', 'Walk-in', '2026-12-23 13:00:00', '2026-12-23 13:00:00', 'Berlangsung'),
         ('SW900013', 'PL0002', 'M09', 'T01', 'P03', 'G02', 'Walk-in', '2026-12-23 13:00:00', '2026-12-23 13:00:00', 'Berlangsung');
  INSERT INTO detail_pakai VALUES ('SW900012', 'BG04-02');   -- berhasil
  INSERT INTO detail_pakai VALUES ('SW900013', 'BG04-02');   -- Harapan: ERROR 'Eksemplar tidak tersedia ...'
ROLLBACK;

-- ---------- D. DML normal (harus BERHASIL; data dikembalikan dengan ROLLBACK) ----------
START TRANSACTION;
  INSERT INTO pelanggan VALUES ('PL0097', 'Uji DML', '081399999997');       -- INSERT
  UPDATE tarif SET harga = 42000 WHERE id_tarif = 'T01';                    -- UPDATE
  DELETE FROM pelanggan WHERE id_pelanggan = 'PL0097';                      -- DELETE
  SELECT harga FROM tarif WHERE id_tarif = 'T01';                           -- Harapan: 42000
ROLLBACK;
SELECT harga FROM tarif WHERE id_tarif = 'T01';                             -- Harapan: 40000
