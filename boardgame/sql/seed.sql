-- Data awal (seed) untuk db_fp. Jalankan SETELAH DDL.sql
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

-- Contoh data transaksi selesai + review (boleh dihapus)
INSERT INTO pelanggan (id_pelanggan,nama_pelanggan,no_telp_pelanggan) VALUES
('PL0001','Salsabila Rahmadinia','081300000001'),('PL0002','Maisya Dinda','081300000002'),('PL0003','Nazwa Mega','081300000003');
INSERT INTO record_sewa (id_sewa,id_pelanggan,id_meja,id_tarif,id_kasir,id_game_master,jenis_sewa,waktu_mulai_rencana,waktu_check_in,waktu_check_out,jumlah_extend,total_harga,dp_reservasi,status_sewa,metode_pembayaran,jumlah_bayar,waktu_bayar) VALUES
('SW000001','PL0001','M01','T01','P03','G01','Reservasi','2026-11-28 13:00:00','2026-11-28 13:05:00','2026-11-28 15:10:00',0,40000,10000,'Selesai','QRIS',30000,'2026-11-28 15:12:00'),
('SW000002','PL0002','M10','T05','P03','G02','Walk-in','2026-11-29 16:00:00','2026-11-29 16:00:00','2026-11-29 19:05:00',1,130000,0,'Selesai','Tunai',130000,'2026-11-29 19:10:00'),
('SW000003','PL0003','M02','T03','P03','G03','Reservasi','2026-11-30 18:00:00','2026-11-30 18:02:00','2026-11-30 20:05:00',0,50000,12500,'Selesai','Transfer',37500,'2026-11-30 20:08:00');
INSERT INTO penilaian_pelanggan (id_penilaian,id_sewa,skor_kenyamanan,skor_kebersihan,skor_kepuasan,skor_keramahan,komentar) VALUES
('RV000001','SW000001',5,5,5,5,'Tempatnya nyaman, Game Master-nya sabar jelasin aturan Catan.'),
('RV000002','SW000002',5,4,5,5,'Ruang VIP-nya enak buat main bareng satu geng.'),
('RV000003','SW000003',4,5,5,5,'Koleksi game-nya banyak dan harganya worth it.');
