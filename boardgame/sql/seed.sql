-- DATA UJI db_fp. Urutan: DDL -> seed.sql -> programmability.sql (trigger dipasang SETELAH seed)
USE db_fp;

INSERT INTO tarif (id_tarif,tipe_tarif,jenis_hari,jenis_tarif,harga) VALUES
('T01','Umum','Weekday','Quickplay',40000),('T02','Umum','Weekday','Extend',20000),
('T03','Umum','Weekend','Quickplay',50000),('T04','Umum','Weekend','Extend',25000),
('T05','VIP','Weekday','Quickplay',90000),('T06','VIP','Weekday','Extend',40000),
('T07','VIP','Weekend','Quickplay',100000),('T08','VIP','Weekend','Extend',45000);

INSERT INTO meja (id_meja,tipe_meja,nomor_meja,kapasitas) VALUES
('M01','Umum','Umum 1',4),
('M02','Umum','Umum 2',4),
('M03','Umum','Umum 3',4),
('M04','Umum','Umum 4',4),
('M05','Umum','Umum 5',4),
('M06','Umum','Umum 6',4),
('M07','Umum','Umum 7',4),
('M08','Umum','Umum 8',4),
('M09','Umum','Umum 9',4),
('M10','VIP','VIP 1',6),
('M11','VIP','VIP 2',6),
('M12','VIP','VIP 3',6),
('M13','VIP','VIP 4',6);

INSERT INTO petugas (id_petugas,nama_petugas,jabatan,no_telp_petugas) VALUES
('P01','Rudi Hartono','Penjaga','081200000001'),
('P02','Siti Aminah','Admin','081200000002'),
('P03','Budi Santoso','Kasir','081200000003'),
('G01','Alya Putri','Game Master','081200000101'),
('G02','Bagas Pratama','Game Master','081200000102'),
('G03','Citra Lestari','Game Master','081200000103'),
('G04','Dimas Saputra','Game Master','081200000104'),
('G05','Eka Wulandari','Game Master','081200000105'),
('G06','Fajar Nugroho','Game Master','081200000106'),
('G07','Gita Ramadhani','Game Master','081200000107'),
('G08','Hendra Wijaya','Game Master','081200000108'),
('G09','Indah Permata','Game Master','081200000109'),
('G10','Joko Santoso','Game Master','081200000110'),
('G11','Kirana Dewi','Game Master','081200000111'),
('G12','Lukman Hakim','Game Master','081200000112'),
('G13','Mira Anjani','Game Master','081200000113');

INSERT INTO pelanggan (id_pelanggan,nama_pelanggan,no_telp_pelanggan) VALUES
('PL0001','Salsabila Rahmadinia','081300000001'),
('PL0002','Maisya Dinda','081300000002'),
('PL0003','Nazwa Mega','081300000003'),
('PL0004','Rizky Pratama','081300000004'),
('PL0005','Dewi Anggraini','081300000005'),
('PL0006','Fikri Maulana','081300000006'),
('PL0007','Hana Safira','081300000007'),
('PL0008','Galih Prakoso','081300000008');

INSERT INTO board_games (id_board_game,judul,kategori,min_pemain,max_pemain) VALUES
('BG01','Catan','Strategi',3,4),
('BG02','Ticket to Ride','Strategi',2,5),
('BG03','Codenames','Party',4,8),
('BG04','Uno','Kartu',2,10),
('BG05','Splendor','Strategi',2,4),
('BG06','Carcassonne','Strategi',2,5),
('BG07','Pandemic','Kooperatif',2,4),
('BG08','Dixit','Party',3,6),
('BG09','Exploding Kittens','Kartu',2,5),
('BG10','Azul','Abstrak',2,4),
('BG11','Jenga','Dexterity',2,8),
('BG12','Werewolf','Party',5,10);

INSERT INTO eksemplar_board_games (id_eksemplar,id_board_game) VALUES
('BG01-01','BG01'),
('BG01-02','BG01'),
('BG02-01','BG02'),
('BG02-02','BG02'),
('BG03-01','BG03'),
('BG03-02','BG03'),
('BG04-01','BG04'),
('BG04-02','BG04'),
('BG05-01','BG05'),
('BG05-02','BG05'),
('BG06-01','BG06'),
('BG06-02','BG06'),
('BG07-01','BG07'),
('BG07-02','BG07'),
('BG08-01','BG08'),
('BG08-02','BG08'),
('BG09-01','BG09'),
('BG09-02','BG09'),
('BG10-01','BG10'),
('BG10-02','BG10'),
('BG11-01','BG11'),
('BG11-02','BG11'),
('BG12-01','BG12'),
('BG12-02','BG12');

INSERT INTO record_sewa (id_sewa,id_pelanggan,id_meja,id_tarif,id_kasir,id_game_master,jenis_sewa,waktu_mulai_rencana,waktu_check_in,waktu_check_out,jumlah_extend,total_harga,dp_reservasi,status_sewa,metode_pembayaran,jumlah_bayar,waktu_bayar) VALUES
('SW000001','PL0001','M01','T01','P03','G01','Reservasi','2026-11-02 13:00:00','2026-11-02 13:03:00','2026-11-02 15:05:00',0,40000,10000,'Selesai','QRIS',30000,'2026-11-02 15:08:00'),
('SW000002','PL0002','M10','T07','P03','G02','Walk-in','2026-11-07 16:00:00','2026-11-07 16:00:00','2026-11-07 19:05:00',1,145000,0,'Selesai','Tunai',145000,'2026-11-07 19:08:00'),
('SW000003','PL0003','M02','T01','P03','G03','Reservasi','2026-11-09 18:00:00','2026-11-09 18:03:00','2026-11-09 20:05:00',0,40000,10000,'Selesai','Transfer',30000,'2026-11-09 20:08:00'),
('SW000004','PL0004','M11','T07','P03','G04','Reservasi','2026-11-14 14:00:00','2026-11-14 14:03:00','2026-11-14 16:05:00',0,100000,25000,'Selesai','Debit',75000,'2026-11-14 16:08:00'),
('SW000005','PL0001','M03','T03','P03','G01','Walk-in','2026-11-15 15:00:00','2026-11-15 15:00:00','2026-11-15 19:05:00',2,100000,0,'Selesai','Tunai',100000,'2026-11-15 19:08:00'),
('SW000006','PL0005','M05','T01','P03','G05','Reservasi','2026-11-18 19:00:00','2026-11-18 19:03:00','2026-11-18 21:05:00',0,40000,10000,'Selesai','QRIS',30000,'2026-11-18 21:08:00'),
('SW000007','PL0006','M12','T07','P03','G02','Reservasi','2026-11-21 11:00:00','2026-11-21 11:03:00','2026-11-21 14:05:00',1,145000,25000,'Selesai','QRIS',120000,'2026-11-21 14:08:00'),
('SW000008','PL0002','M01','T03','P03','G06','Walk-in','2026-11-22 13:00:00','2026-11-22 13:00:00','2026-11-22 15:05:00',0,50000,0,'Selesai','Tunai',50000,'2026-11-22 15:08:00'),
('SW000009','PL0007','M13','T05','P03','G03','Reservasi','2026-11-27 17:00:00','2026-11-27 17:03:00','2026-11-27 19:05:00',0,90000,22500,'Selesai','Transfer',67500,'2026-11-27 19:08:00'),
('SW000010','PL0008','M04','T03','P03','G07','Reservasi','2026-11-28 12:00:00','2026-11-28 12:03:00','2026-11-28 15:05:00',1,75000,12500,'Selesai','Debit',62500,'2026-11-28 15:08:00'),
('SW000011','PL0003','M06','T01','P03','G08','Walk-in','2026-12-09 14:00:00','2026-12-09 14:00:00','2026-12-09 16:05:00',0,40000,0,'Selesai',NULL,NULL,NULL),
('SW000012','PL0005','M07','T03','P03',NULL,'Reservasi','2026-12-05 15:00:00',NULL,NULL,0,NULL,12500,'Hangus',NULL,NULL,NULL),
('SW000013','PL0006','M10','T07','P03',NULL,'Reservasi','2026-12-06 13:00:00',NULL,NULL,0,NULL,25000,'Batal',NULL,NULL,NULL),
('SW000014','PL0004','M11','T07','P03',NULL,'Reservasi','2026-12-12 13:00:00',NULL,NULL,0,NULL,25000,'Dipesan',NULL,NULL,NULL),
('SW000015','PL0007','M05','T01','P03',NULL,'Reservasi','2026-12-14 15:00:00',NULL,NULL,0,NULL,10000,'Dipesan',NULL,NULL,NULL);

INSERT INTO detail_pakai (id_sewa,id_eksemplar) VALUES
('SW000001','BG01-01'),
('SW000002','BG02-01'),
('SW000002','BG03-01'),
('SW000003','BG04-01'),
('SW000004','BG05-01'),
('SW000005','BG06-01'),
('SW000005','BG07-01'),
('SW000006','BG08-01'),
('SW000007','BG09-01'),
('SW000007','BG10-01'),
('SW000008','BG01-02'),
('SW000009','BG03-02'),
('SW000010','BG12-01'),
('SW000011','BG11-01');

INSERT INTO penilaian_pelanggan (id_penilaian,id_sewa,skor_kenyamanan,skor_kebersihan,skor_kepuasan,skor_keramahan,komentar) VALUES
('RV000001','SW000001',5,5,5,5,'Tempatnya nyaman, Game Master sabar jelasin aturan Catan.'),
('RV000002','SW000002',5,4,5,5,'Ruang VIP-nya enak buat main bareng satu geng.'),
('RV000003','SW000003',4,5,5,5,'Koleksi game banyak dan harganya worth it.'),
('RV000004','SW000004',4,4,3,4,'Seru, tapi ada kartu yang sobek.'),
('RV000005','SW000005',5,5,5,4,NULL),
('RV000006','SW000006',3,4,4,5,'Agak ramai, tapi stafnya ramah.'),
('RV000007','SW000007',5,5,4,5,'Cocok buat ulang tahun kecil-kecilan.'),
('RV000009','SW000009',4,5,4,5,'Dadu ada yang hilang, selebihnya oke.');

INSERT INTO laporan_kendala (id_laporan,id_petugas,id_sewa,id_eksemplar,jenis_kendala,keterangan,tanggal_lapor) VALUES
('LK0001','P01','SW000009','BG03-02','Hilang','Dadu pada Codenames tidak lengkap setelah sesi.','2026-11-27 19:20:00'),
('LK0002','P01','SW000004','BG05-01','Rusak','Beberapa kartu Splendor sobek.','2026-11-14 16:15:00'),
('LK0003','P01','SW000008',NULL,'Rusak','Papan permainan terkena tumpahan minuman.','2026-11-22 15:10:00');
UPDATE eksemplar_board_games SET kondisi='Hilang', status_eksemplar='Tidak Tersedia' WHERE id_eksemplar='BG03-02';
UPDATE eksemplar_board_games SET kondisi='Rusak',  status_eksemplar='Tidak Tersedia' WHERE id_eksemplar='BG05-01';
