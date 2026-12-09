-- Active: 1796721140171@@127.0.0.1@3306@db_fp

CREATE DATABASE db_fp;

USE db_fp;

-- -----------------------------------------------------
-- 1. tipe_ruang
-- -----------------------------------------------------
CREATE TABLE tipe_ruang (
  id_tipe_ruang VARCHAR(10)  PRIMARY KEY,
  nama_tipe     VARCHAR(50)  NOT NULL,  
  CONSTRAINT uq_tipe_ruang_nama UNIQUE (nama_tipe)
) ENGINE=InnoDB;

-- -----------------------------------------------------
-- 2. tarif
--    Quickplay = paket 2 jam, Extend = tambahan per jam
-- -----------------------------------------------------
CREATE TABLE tarif (
  id_tarif      VARCHAR(10)   PRIMARY KEY,
  id_tipe_ruang VARCHAR(10)   NOT NULL,
  jenis_hari    ENUM('Weekday','Weekend')   NOT NULL,
  jenis_tarif   ENUM('Quickplay','Extend')  NOT NULL,
  harga         DECIMAL(10,2) NOT NULL,
  CONSTRAINT fk_tarif_tipe_ruang FOREIGN KEY (id_tipe_ruang)
    REFERENCES tipe_ruang (id_tipe_ruang)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT uq_tarif UNIQUE (id_tipe_ruang, jenis_hari, jenis_tarif),
  CONSTRAINT ck_tarif_harga CHECK (harga > 0)
) ENGINE=InnoDB;

-- -----------------------------------------------------
-- 3. meja (satuan sewa)
-- -----------------------------------------------------
CREATE TABLE meja (
  id_meja       VARCHAR(10) PRIMARY KEY,
  id_tipe_ruang VARCHAR(10) NOT NULL,
  nomor_meja    VARCHAR(50) NOT NULL,
  kapasitas     TINYINT UNSIGNED NOT NULL,
  status_meja   ENUM('Tersedia','Digunakan','Perlu Dirapikan')
                NOT NULL DEFAULT 'Tersedia',
  CONSTRAINT fk_meja_tipe_ruang FOREIGN KEY (id_tipe_ruang)
    REFERENCES tipe_ruang (id_tipe_ruang)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT uq_meja_nomor UNIQUE (nomor_meja),
  CONSTRAINT ck_meja_kapasitas CHECK (kapasitas > 0)
) ENGINE=InnoDB;

-- -----------------------------------------------------
-- 4. petugas
-- -----------------------------------------------------
CREATE TABLE petugas (
  id_petugas VARCHAR(10)  PRIMARY KEY,
  nama       VARCHAR(100) NOT NULL,
  jabatan    ENUM('Penjaga','Admin','Kasir','Game Master') NOT NULL,
  no_telp    VARCHAR(15)  NOT NULL,
  CONSTRAINT uq_petugas_telp UNIQUE (no_telp)
) ENGINE=InnoDB;

-- -----------------------------------------------------
-- 5. pelanggan
-- -----------------------------------------------------
CREATE TABLE pelanggan (
  id_pelanggan VARCHAR(10)  PRIMARY KEY,
  nama         VARCHAR(100) NOT NULL,
  no_telp      VARCHAR(15)  NOT NULL,
  CONSTRAINT uq_pelanggan_telp UNIQUE (no_telp)
) ENGINE=InnoDB;

-- -----------------------------------------------------
-- 6. board_games
-- -----------------------------------------------------
CREATE TABLE board_games (
  id_board_game VARCHAR(10)  NOT NULL,
  judul         VARCHAR(100) NOT NULL,
  kategori      VARCHAR(50)  NOT NULL,
  min_pemain    TINYINT UNSIGNED NOT NULL,
  max_pemain    TINYINT UNSIGNED NOT NULL,
  CONSTRAINT pk_board_games PRIMARY KEY (id_board_game),
  CONSTRAINT uq_board_games_judul UNIQUE (judul),
  CONSTRAINT ck_bg_pemain CHECK (min_pemain > 0 AND max_pemain >= min_pemain)
) ENGINE=InnoDB;

-- -----------------------------------------------------
-- 7. eksemplar_board_games (unit fisik tiap game)
-- -----------------------------------------------------
CREATE TABLE eksemplar_board_games (
  id_eksemplar      VARCHAR(12) NOT NULL,
  id_board_game     VARCHAR(10) NOT NULL,
  kondisi           ENUM('Baik','Rusak','Hilang') NOT NULL DEFAULT 'Baik',
  status_eksemplar  ENUM('Tersedia','Dipakai','Tidak Tersedia')
                    NOT NULL DEFAULT 'Tersedia',
  CONSTRAINT pk_eksemplar PRIMARY KEY (id_eksemplar),
  CONSTRAINT fk_eksemplar_bg FOREIGN KEY (id_board_game)
    REFERENCES board_games (id_board_game)
    ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

-- -----------------------------------------------------
-- 8. record_sewa
--    Gabungan reservasi + sewa + pembayaran
--    (1 transaksi = 1 meja, 1 metode pembayaran)
-- -----------------------------------------------------
CREATE TABLE record_sewa (
  id_sewa            VARCHAR(15) NOT NULL,
  id_pelanggan       VARCHAR(10) NOT NULL,
  id_meja            VARCHAR(10) NOT NULL,
  id_tarif           VARCHAR(10) NOT NULL,  -- tarif Quickplay
  id_kasir           VARCHAR(10) NOT NULL,
  id_game_master     VARCHAR(10) NULL,
  jenis_pemesanan    ENUM('Reservasi','Walk-in') NOT NULL,
  waktu_mulai_rencana DATETIME   NOT NULL,
  waktu_check_in     DATETIME    NULL,
  waktu_check_out    DATETIME    NULL,
  durasi_extend_jam  TINYINT UNSIGNED NOT NULL DEFAULT 0,
  total_harga        DECIMAL(12,2) NULL,
  dp_reservasi       DECIMAL(12,2) NOT NULL DEFAULT 0,  -- min. 25% untuk reservasi
  status_sewa        ENUM('Dipesan','Berlangsung','Selesai','Hangus','Batal')
                     NOT NULL DEFAULT 'Dipesan',
  metode_pembayaran  ENUM('Tunai','QRIS','Transfer','Debit') NULL,
  jumlah_bayar       DECIMAL(12,2) NULL,
  waktu_bayar        DATETIME    NULL,
  CONSTRAINT pk_record_sewa PRIMARY KEY (id_sewa),
  CONSTRAINT fk_sewa_pelanggan FOREIGN KEY (id_pelanggan)
    REFERENCES pelanggan (id_pelanggan)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_sewa_meja FOREIGN KEY (id_meja)
    REFERENCES meja (id_meja)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_sewa_tarif FOREIGN KEY (id_tarif)
    REFERENCES tarif (id_tarif)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_sewa_kasir FOREIGN KEY (id_kasir)
    REFERENCES petugas (id_petugas)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_sewa_gm FOREIGN KEY (id_game_master)
    REFERENCES petugas (id_petugas)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT ck_sewa_waktu CHECK (waktu_check_out IS NULL
    OR waktu_check_in IS NULL OR waktu_check_out > waktu_check_in),
  CONSTRAINT ck_sewa_uang CHECK (dp_reservasi >= 0
    AND (total_harga IS NULL OR total_harga >= 0)
    AND (jumlah_bayar IS NULL OR jumlah_bayar >= 0))
) ENGINE=InnoDB;

CREATE INDEX idx_sewa_meja_waktu ON record_sewa (id_meja, waktu_mulai_rencana);

-- -----------------------------------------------------
-- 9. detail_pakai (relasi M:N record_sewa <-> eksemplar)
-- -----------------------------------------------------
CREATE TABLE detail_pakai (
  id_sewa      VARCHAR(15) NOT NULL,
  id_eksemplar VARCHAR(12) NOT NULL,
  CONSTRAINT pk_detail_pakai PRIMARY KEY (id_sewa, id_eksemplar),
  CONSTRAINT fk_dp_sewa FOREIGN KEY (id_sewa)
    REFERENCES record_sewa (id_sewa)
    ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_dp_eksemplar FOREIGN KEY (id_eksemplar)
    REFERENCES eksemplar_board_games (id_eksemplar)
    ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

-- -----------------------------------------------------
-- 10. penilaian_pelanggan
-- -----------------------------------------------------
CREATE TABLE penilaian_pelanggan (
  id_penilaian    VARCHAR(15) NOT NULL,
  id_sewa         VARCHAR(15) NOT NULL,
  skor_kenyamanan SMALLINT    NOT NULL,
  skor_kebersihan SMALLINT    NOT NULL,
  skor_kepuasan   SMALLINT    NOT NULL,
  skor_keramahan  SMALLINT    NOT NULL,
  komentar        TEXT        NULL,
  CONSTRAINT pk_penilaian PRIMARY KEY (id_penilaian),
  CONSTRAINT uq_penilaian_sewa UNIQUE (id_sewa),
  CONSTRAINT fk_penilaian_sewa FOREIGN KEY (id_sewa)
    REFERENCES record_sewa (id_sewa)
    ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT ck_skor_kenyamanan CHECK (skor_kenyamanan BETWEEN 1 AND 5),
  CONSTRAINT ck_skor_kebersihan CHECK (skor_kebersihan BETWEEN 1 AND 5),
  CONSTRAINT ck_skor_kepuasan   CHECK (skor_kepuasan   BETWEEN 1 AND 5),
  CONSTRAINT ck_skor_keramahan  CHECK (skor_keramahan  BETWEEN 1 AND 5)
) ENGINE=InnoDB;

-- -----------------------------------------------------
-- 11. laporan_kendala (kehilangan / kerusakan / lainnya)
-- -----------------------------------------------------
CREATE TABLE laporan_kendala (
  id_laporan    VARCHAR(10) NOT NULL,
  id_petugas    VARCHAR(10) NOT NULL,   -- pelapor
  id_sewa       VARCHAR(15) NULL,
  id_eksemplar  VARCHAR(12) NULL,
  jenis_kendala ENUM('Hilang','Rusak') NOT NULL,
  deskripsi     VARCHAR(500) NOT NULL,
  waktu_lapor   DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT pk_laporan PRIMARY KEY (id_laporan),
  CONSTRAINT fk_laporan_petugas FOREIGN KEY (id_petugas)
    REFERENCES petugas (id_petugas)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_laporan_sewa FOREIGN KEY (id_sewa)
    REFERENCES record_sewa (id_sewa)
    ON UPDATE CASCADE ON DELETE SET NULL,
  CONSTRAINT fk_laporan_eksemplar FOREIGN KEY (id_eksemplar)
    REFERENCES eksemplar_board_games (id_eksemplar)
    ON UPDATE CASCADE ON DELETE SET NULL
) ENGINE=InnoDB;

#================================================BENERIN NAMA ATRIBUT======================
USE db_fp;

ALTER TABLE laporan_kendala
RENAME COLUMN deskripsi TO keterangan

ALTER TABLE record_sewa
RENAME COLUMN jenis_pemesanan TO jenis_sewa,
RENAME COLUMN durasi_extend_jam TO jumlah_extend;

ALTER TABLE petugas
RENAME COLUMN nama TO nama_petugas,
RENAME COLUMN no_telp TO no_telp_petugas;

ALTER TABLE pelanggan
RENAME COLUMN no_telp TO no_telp_pelanggan

ALTER TABLE laporan_kendala
RENAME COLUMN waktu_lapor TO tanggal_lapor

ALTER TABLE pelanggan
RENAME COLUMN nama TO nama_pelanggan

ALTER TABLE tipe_ruang
DROP COLUMN deskripsi

#===================UPDATE SESUAI PDM BARU=======================
USE db_fp;

SET FOREIGN_KEY_CHECKS = 0;

DROP TABLE IF EXISTS tarif;
DROP TABLE IF EXISTS meja;
DROP TABLE IF EXISTS tipe_ruang;

CREATE TABLE tarif (
  id_tarif    VARCHAR(10)   PRIMARY KEY,
  tipe_tarif  ENUM('Umum','VIP')          NOT NULL,
  jenis_hari  ENUM('Weekday','Weekend')   NOT NULL,
  jenis_tarif ENUM('Quickplay','Extend')  NOT NULL,
  harga       DECIMAL(10,2) NOT NULL,
  CONSTRAINT uq_tarif UNIQUE (tipe_tarif, jenis_hari, jenis_tarif),
  CONSTRAINT ck_tarif_harga CHECK (harga > 0)
) ENGINE=InnoDB;

CREATE TABLE meja (
  id_meja     VARCHAR(10) PRIMARY KEY,
  tipe_meja  ENUM('Umum','VIP') NOT NULL,
  nomor_meja  VARCHAR(50) NOT NULL,
  kapasitas   TINYINT UNSIGNED NOT NULL,
  status_meja ENUM('Tersedia','Digunakan','Perlu Dirapikan')
              NOT NULL DEFAULT 'Tersedia',
  CONSTRAINT uq_meja_nomor UNIQUE (nomor_meja),
  CONSTRAINT ck_meja_kapasitas CHECK (kapasitas > 0)
) ENGINE=InnoDB;

SET FOREIGN_KEY_CHECKS = 1;
