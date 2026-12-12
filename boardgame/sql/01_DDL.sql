-- ============================================================
-- Database : db_fp (Tempat Main Mas Rayy - Board Games Lounge)
-- DBMS     : MySQL 8.0.16+ / MariaDB 10.2+ / XAMPP (CHECK constraint aktif)
-- Catatan  : collation memakai utf8mb4_unicode_ci agar jalan di MySQL maupun MariaDB (XAMPP)
-- ============================================================

CREATE DATABASE db_fp
    DEFAULT CHARACTER SET utf8mb4
    DEFAULT COLLATE utf8mb4_unicode_ci;
USE db_fp;

-- ------------------------------------------------------------
-- Tabel master
-- ------------------------------------------------------------

CREATE TABLE petugas (
    id_petugas      VARCHAR(10)  NOT NULL,
    nama_petugas    VARCHAR(100) NOT NULL,
    jabatan         ENUM('Penjaga','Admin','Kasir','Game Master') NOT NULL,
    no_telp_petugas VARCHAR(15)  NOT NULL,
    PRIMARY KEY (id_petugas),
    UNIQUE KEY uq_petugas_telp (no_telp_petugas)
) ENGINE=InnoDB;

CREATE TABLE pelanggan (
    id_pelanggan      VARCHAR(10)  NOT NULL,
    nama_pelanggan    VARCHAR(100) NOT NULL,
    no_telp_pelanggan VARCHAR(15)  NOT NULL,
    PRIMARY KEY (id_pelanggan),
    UNIQUE KEY uq_pelanggan_telp (no_telp_pelanggan)
) ENGINE=InnoDB;

CREATE TABLE meja (
    id_meja     VARCHAR(10) NOT NULL,
    tipe_meja   ENUM('Umum','VIP') NOT NULL,
    nomor_meja  VARCHAR(50) NOT NULL,
    kapasitas   TINYINT UNSIGNED NOT NULL,
    status_meja ENUM('Tersedia','Digunakan','Perlu Dirapikan') NOT NULL DEFAULT 'Tersedia',
    PRIMARY KEY (id_meja),
    UNIQUE KEY uq_meja_nomor (nomor_meja),
    CONSTRAINT ck_meja_kapasitas CHECK (kapasitas > 0)
) ENGINE=InnoDB;

CREATE TABLE tarif (
    id_tarif    VARCHAR(10) NOT NULL,
    tipe_tarif  ENUM('Umum','VIP') NOT NULL,
    jenis_hari  ENUM('Weekday','Weekend') NOT NULL,
    jenis_tarif ENUM('Quickplay','Extend') NOT NULL,
    harga       DECIMAL(10,2) NOT NULL,
    PRIMARY KEY (id_tarif),
    UNIQUE KEY uq_tarif (tipe_tarif, jenis_hari, jenis_tarif),
    CONSTRAINT ck_tarif_harga CHECK (harga > 0)
) ENGINE=InnoDB;

CREATE TABLE board_games (
    id_board_game VARCHAR(10)  NOT NULL,
    judul         VARCHAR(100) NOT NULL,
    kategori      VARCHAR(50)  NOT NULL,
    min_pemain    TINYINT UNSIGNED NOT NULL,
    max_pemain    TINYINT UNSIGNED NOT NULL,
    PRIMARY KEY (id_board_game),
    UNIQUE KEY uq_board_games_judul (judul),
    CONSTRAINT ck_bg_pemain CHECK (min_pemain > 0 AND max_pemain >= min_pemain)
) ENGINE=InnoDB;

CREATE TABLE eksemplar_board_games (
    id_eksemplar     VARCHAR(12) NOT NULL,
    id_board_game    VARCHAR(10) NOT NULL,
    kondisi          ENUM('Baik','Rusak','Hilang') NOT NULL DEFAULT 'Baik',
    status_eksemplar ENUM('Tersedia','Dipakai','Tidak Tersedia') NOT NULL DEFAULT 'Tersedia',
    PRIMARY KEY (id_eksemplar),
    CONSTRAINT fk_eksemplar_bg FOREIGN KEY (id_board_game)
        REFERENCES board_games (id_board_game)
        ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB;

-- ------------------------------------------------------------
-- Tabel transaksi
-- ------------------------------------------------------------

CREATE TABLE record_sewa (
    id_sewa             VARCHAR(15) NOT NULL,
    id_pelanggan        VARCHAR(10) NOT NULL,
    id_meja             VARCHAR(10) NOT NULL,
    id_tarif            VARCHAR(10) NOT NULL,
    id_kasir            VARCHAR(10) NOT NULL,
    id_game_master      VARCHAR(10) DEFAULT NULL,
    jenis_sewa          ENUM('Reservasi','Walk-in') NOT NULL,
    waktu_mulai_rencana DATETIME NOT NULL,
    waktu_check_in      DATETIME DEFAULT NULL,
    waktu_check_out     DATETIME DEFAULT NULL,
    jumlah_extend       TINYINT UNSIGNED NOT NULL DEFAULT 0,
    total_harga         DECIMAL(12,2) DEFAULT NULL,
    dp_reservasi        DECIMAL(12,2) NOT NULL DEFAULT 0.00,
    status_sewa         ENUM('Dipesan','Berlangsung','Selesai','Hangus','Batal') NOT NULL DEFAULT 'Dipesan',
    metode_pembayaran   ENUM('Tunai','QRIS','Transfer','Debit') DEFAULT NULL,
    jumlah_bayar        DECIMAL(12,2) DEFAULT NULL,
    waktu_bayar         DATETIME DEFAULT NULL,
    PRIMARY KEY (id_sewa),
    KEY idx_sewa_meja_waktu (id_meja, waktu_mulai_rencana),
    CONSTRAINT fk_sewa_pelanggan FOREIGN KEY (id_pelanggan) REFERENCES pelanggan (id_pelanggan)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT fk_sewa_meja FOREIGN KEY (id_meja) REFERENCES meja (id_meja)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT fk_sewa_tarif FOREIGN KEY (id_tarif) REFERENCES tarif (id_tarif)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT fk_sewa_kasir FOREIGN KEY (id_kasir) REFERENCES petugas (id_petugas)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT fk_sewa_gm FOREIGN KEY (id_game_master) REFERENCES petugas (id_petugas)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT ck_sewa_uang CHECK (
        dp_reservasi >= 0
        AND (total_harga  IS NULL OR total_harga  >= 0)
        AND (jumlah_bayar IS NULL OR jumlah_bayar >= 0)
    ),
    CONSTRAINT ck_sewa_waktu CHECK (
        waktu_check_out IS NULL
        OR waktu_check_in IS NULL
        OR waktu_check_out > waktu_check_in
    )
) ENGINE=InnoDB;

CREATE TABLE detail_pakai (
    id_sewa      VARCHAR(15) NOT NULL,
    id_eksemplar VARCHAR(12) NOT NULL,
    PRIMARY KEY (id_sewa, id_eksemplar),
    CONSTRAINT fk_dp_sewa FOREIGN KEY (id_sewa) REFERENCES record_sewa (id_sewa)
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_dp_eksemplar FOREIGN KEY (id_eksemplar) REFERENCES eksemplar_board_games (id_eksemplar)
        ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB;

CREATE TABLE penilaian_pelanggan (
    id_penilaian    VARCHAR(15) NOT NULL,
    id_sewa         VARCHAR(15) NOT NULL,
    skor_kenyamanan SMALLINT NOT NULL,
    skor_kebersihan SMALLINT NOT NULL,
    skor_kepuasan   SMALLINT NOT NULL,
    skor_keramahan  SMALLINT NOT NULL,
    komentar        TEXT,
    PRIMARY KEY (id_penilaian),
    UNIQUE KEY uq_penilaian_sewa (id_sewa),
    CONSTRAINT fk_penilaian_sewa FOREIGN KEY (id_sewa) REFERENCES record_sewa (id_sewa)
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT ck_skor_kenyamanan CHECK (skor_kenyamanan BETWEEN 1 AND 5),
    CONSTRAINT ck_skor_kebersihan CHECK (skor_kebersihan BETWEEN 1 AND 5),
    CONSTRAINT ck_skor_kepuasan   CHECK (skor_kepuasan   BETWEEN 1 AND 5),
    CONSTRAINT ck_skor_keramahan  CHECK (skor_keramahan  BETWEEN 1 AND 5)
) ENGINE=InnoDB;

CREATE TABLE laporan_kendala (
    id_laporan    VARCHAR(10)  NOT NULL,
    id_petugas    VARCHAR(10)  NOT NULL,
    id_sewa       VARCHAR(15)  DEFAULT NULL,
    id_eksemplar  VARCHAR(12)  DEFAULT NULL,
    jenis_kendala ENUM('Hilang','Rusak') NOT NULL,
    keterangan    VARCHAR(500) NOT NULL,
    tanggal_lapor DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id_laporan),
    CONSTRAINT fk_laporan_petugas FOREIGN KEY (id_petugas) REFERENCES petugas (id_petugas)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT fk_laporan_sewa FOREIGN KEY (id_sewa) REFERENCES record_sewa (id_sewa)
        ON DELETE SET NULL ON UPDATE CASCADE,
    CONSTRAINT fk_laporan_eksemplar FOREIGN KEY (id_eksemplar) REFERENCES eksemplar_board_games (id_eksemplar)
        ON DELETE SET NULL ON UPDATE CASCADE
) ENGINE=InnoDB;