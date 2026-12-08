
CREATE DATABASE db_fp

USE db_fp

-- -----------------------------------------------------
-- 1. tipe_ruang
-- -----------------------------------------------------
CREATE TABLE tipe_ruang (
  id_tipe_ruang VARCHAR(10)  PRIMARY KEY,
  nama_tipe     VARCHAR(50)  NOT NULL,
  deskripsi     VARCHAR(255) NULL,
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
  nama_meja     VARCHAR(50) NOT NULL,
  kapasitas     TINYINT UNSIGNED NOT NULL,
  status        ENUM('Tersedia','Digunakan','Perlu Dirapikan')
                NOT NULL DEFAULT 'Tersedia',
  CONSTRAINT fk_meja_tipe_ruang FOREIGN KEY (id_tipe_ruang)
    REFERENCES tipe_ruang (id_tipe_ruang)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT uq_meja_nama UNIQUE (nama_meja),
  CONSTRAINT ck_meja_kapasitas CHECK (kapasitas > 0)
) ENGINE=InnoDB;

-- -----------------------------------------------------
-- 4. petugas
-- -----------------------------------------------------
CREATE TABLE petugas (
  id_petugas VARCHAR(10)  NOT PRIMARY KEY,
  nama       VARCHAR(100) NOT NULL,
  jabatan    ENUM('Penjaga','Admin','Kasir','Game Master') NOT NULL,
  no_telp    VARCHAR(15)  NOT NULL,
  status_aktif TINYINT(1) NOT NULL DEFAULT 1,
  CONSTRAINT uq_petugas_telp UNIQUE (no_telp)
) ENGINE=InnoDB;

-- -----------------------------------------------------
-- 5. pelanggan
-- -----------------------------------------------------
CREATE TABLE pelanggan (
  id_pelanggan VARCHAR(10)  PRIMARY KEY,
  nama         VARCHAR(100) NOT NULL,
  no_telp      VARCHAR(15)  NOT NULL,
  email        VARCHAR(100) NULL,
  CONSTRAINT uq_pelanggan_telp UNIQUE (no_telp),
  CONSTRAINT uq_pelanggan_email UNIQUE (email)
) ENGINE=InnoDB;

-- -----------------------------------------------------
-- 6. board_games
-- -----------------------------------------------------
CREATE TABLE board_games (
  id_board_game VARCHAR(10)  NOT NULL,
  judul         VARCHAR(100) NOT NULL,
  kategori      VARCHAR(50)  NULL,
  min_pemain    TINYINT UNSIGNED NOT NULL,
  max_pemain    TINYINT UNSIGNED NOT NULL,
  durasi_menit  SMALLINT UNSIGNED NULL,
  CONSTRAINT pk_board_games PRIMARY KEY (id_board_game),
  CONSTRAINT uq_board_games_judul UNIQUE (judul),
  CONSTRAINT ck_bg_pemain CHECK (min_pemain > 0 AND max_pemain >= min_pemain)
) ENGINE=InnoDB;

-- -----------------------------------------------------
-- 7. eksemplar_board_games (unit fisik tiap game)
-- -----------------------------------------------------
CREATE TABLE eksemplar_board_games (
  id_eksemplar  VARCHAR(10) NOT NULL,
  id_board_game VARCHAR(10) NOT NULL,
  kondisi       ENUM('Baik','Rusak','Hilang') NOT NULL DEFAULT 'Baik',
  status        ENUM('Tersedia','Dipakai','Tidak Tersedia')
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
  jenis_pemesanan    ENUM('Reservasi','Walk-in') NOT NULL,
  waktu_mulai_rencana DATETIME   NOT NULL,
  waktu_check_in     DATETIME    NULL,
  waktu_check_out    DATETIME    NULL,
  durasi_extend_jam  TINYINT UNSIGNED NOT NULL DEFAULT 0,
  total_harga        DECIMAL(12,2) NULL,
  dp_reservasi       DECIMAL(12,2) NOT NULL DEFAULT 0,  -- min. 25% untuk reservasi
  status             ENUM('Dipesan','Berlangsung','Selesai','Hangus','Batal')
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
  id_sewa        VARCHAR(15) NOT NULL,
  id_eksemplar   VARCHAR(10) NOT NULL,
  id_game_master VARCHAR(10) NULL,
  waktu_ambil    DATETIME    NOT NULL,
  waktu_kembali  DATETIME    NULL,
  CONSTRAINT pk_detail_pakai PRIMARY KEY (id_sewa, id_eksemplar),
  CONSTRAINT fk_dp_sewa FOREIGN KEY (id_sewa)
    REFERENCES record_sewa (id_sewa)
    ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_dp_eksemplar FOREIGN KEY (id_eksemplar)
    REFERENCES eksemplar_board_games (id_eksemplar)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_dp_gm FOREIGN KEY (id_game_master)
    REFERENCES petugas (id_petugas)
    ON UPDATE CASCADE ON DELETE SET NULL,
  CONSTRAINT ck_dp_waktu CHECK (waktu_kembali IS NULL OR waktu_kembali >= waktu_ambil)
) ENGINE=InnoDB;

-- -----------------------------------------------------
-- 10. penilaian_pelanggan
-- -----------------------------------------------------
CREATE TABLE penilaian_pelanggan (
  id_penilaian VARCHAR(10) NOT NULL,
  id_sewa      VARCHAR(15) NOT NULL,
  rating       TINYINT UNSIGNED NOT NULL,
  komentar     VARCHAR(500) NULL,
  waktu_input  DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT pk_penilaian PRIMARY KEY (id_penilaian),
  CONSTRAINT uq_penilaian_sewa UNIQUE (id_sewa),
  CONSTRAINT fk_penilaian_sewa FOREIGN KEY (id_sewa)
    REFERENCES record_sewa (id_sewa)
    ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT ck_penilaian_rating CHECK (rating BETWEEN 1 AND 5)
) ENGINE=InnoDB;

-- -----------------------------------------------------
-- 11. laporan_kendala (kehilangan / kerusakan / lainnya)
-- -----------------------------------------------------
CREATE TABLE laporan_kendala (
  id_laporan    VARCHAR(10) NOT NULL,
  id_petugas    VARCHAR(10) NOT NULL,   -- pelapor
  id_sewa       VARCHAR(15) NULL,
  id_eksemplar  VARCHAR(10) NULL,
  jenis_kendala ENUM('Kehilangan','Kerusakan','Lainnya') NOT NULL,
  deskripsi     VARCHAR(500) NOT NULL,
  status        ENUM('Dilaporkan','Diproses','Selesai')
                NOT NULL DEFAULT 'Dilaporkan',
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
)