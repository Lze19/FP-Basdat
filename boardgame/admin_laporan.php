<?php
require_once __DIR__ . '/koneksi.php';
if (empty($_SESSION['admin'])) { header('Location: admin.php'); exit; }

$bulan = $_GET['bulan'] ?? date('Y-m');
if (!preg_match('/^\d{4}-\d{2}$/', $bulan) || !strtotime($bulan . '-01')) $bulan = date('Y-m');
$awal  = $bulan . '-01 00:00:00';
$akhir = date('Y-m-d H:i:s', strtotime($awal . ' +1 month'));

// pendapatan = total_harga transaksi yang sudah lunas, dihitung per bulan pembayaran
$ring = row("SELECT COUNT(*) AS n, IFNULL(SUM(total_harga),0) AS total, IFNULL(AVG(total_harga),0) AS rata
             FROM record_sewa WHERE waktu_bayar >= ? AND waktu_bayar < ?", [$awal, $akhir]);
$perTipe = rows("SELECT m.tipe_meja AS nama_tipe, COUNT(*) AS n, SUM(s.total_harga) AS total
                 FROM record_sewa s JOIN meja m ON m.id_meja=s.id_meja
                 WHERE s.waktu_bayar >= ? AND s.waktu_bayar < ? GROUP BY m.tipe_meja ORDER BY total DESC", [$awal, $akhir]);
$perMetode = rows("SELECT metode_pembayaran AS metode, COUNT(*) AS n, SUM(total_harga) AS total
                   FROM record_sewa WHERE waktu_bayar >= ? AND waktu_bayar < ? GROUP BY metode_pembayaran ORDER BY total DESC", [$awal, $akhir]);
$perHari = rows("SELECT DATE(waktu_bayar) AS hari, COUNT(*) AS n, SUM(total_harga) AS total
                 FROM record_sewa WHERE waktu_bayar >= ? AND waktu_bayar < ? GROUP BY DATE(waktu_bayar) ORDER BY hari", [$awal, $akhir]);
$status = rows("SELECT status_sewa, COUNT(*) AS n FROM record_sewa WHERE waktu_mulai_rencana >= ? AND waktu_mulai_rencana < ? GROUP BY status_sewa", [$awal, $akhir]);
$populer = rows("SELECT b.judul, COUNT(*) AS n FROM detail_pakai d
                 JOIN record_sewa s ON s.id_sewa=d.id_sewa
                 JOIN eksemplar_board_games e ON e.id_eksemplar=d.id_eksemplar
                 JOIN board_games b ON b.id_board_game=e.id_board_game
                 WHERE s.waktu_mulai_rencana >= ? AND s.waktu_mulai_rencana < ? GROUP BY b.judul ORDER BY n DESC, b.judul LIMIT 5", [$awal, $akhir]);
$skor = row("SELECT COUNT(*) AS n, AVG(n.skor_kenyamanan) AS a, AVG(n.skor_kebersihan) AS b, AVG(n.skor_kepuasan) AS c, AVG(n.skor_keramahan) AS d
             FROM penilaian_pelanggan n JOIN record_sewa s ON s.id_sewa=n.id_sewa
             WHERE s.waktu_mulai_rencana >= ? AND s.waktu_mulai_rencana < ?", [$awal, $akhir]);
$maks = 0; foreach ($perHari as $h) $maks = max($maks, $h['total']);

$judul = 'Laporan Pendapatan'; $aktif = 'admin';
require 'header.php';
?>
<div class="container-fluid px-4 py-4">
  <div class="d-flex justify-content-between align-items-center mb-3">
    <h3 class="mb-0">Panel Admin / Kasir</h3>
    <a href="admin.php?logout=1" class="btn btn-outline-dark btn-sm">Logout</a>
  </div>
  <?php $navAktif = 'laporan'; include 'admin_nav.php'; ?>

  <form method="get" class="d-flex gap-2 mb-4" style="max-width:300px">
    <input type="month" name="bulan" class="form-control" value="<?= e($bulan) ?>">
    <button class="btn btn-dark">Tampilkan</button>
  </form>

  <div class="row g-3 mb-4">
    <div class="col-md-4"><div class="card text-center shadow-sm"><div class="card-body"><div class="text-muted">Total Pendapatan</div><h3 class="text-warning mb-0"><?= rp($ring['total']) ?></h3></div></div></div>
    <div class="col-md-4"><div class="card text-center shadow-sm"><div class="card-body"><div class="text-muted">Transaksi Lunas</div><h3 class="mb-0"><?= (int)$ring['n'] ?></h3></div></div></div>
    <div class="col-md-4"><div class="card text-center shadow-sm"><div class="card-body"><div class="text-muted">Rata-rata / Transaksi</div><h3 class="mb-0"><?= rp($ring['rata']) ?></h3></div></div></div>
  </div>

  <div class="row g-4">
    <div class="col-lg-6">
      <h6>Pendapatan per Hari</h6>
      <?php if (!$perHari): ?><p class="text-muted">Belum ada pembayaran pada bulan ini.</p><?php endif; ?>
      <?php foreach ($perHari as $h): ?>
        <div class="d-flex align-items-center gap-2 mb-1 small">
          <span style="width:80px"><?= date('d/m/Y', strtotime($h['hari'])) ?></span>
          <div class="progress flex-grow-1" style="height:18px"><div class="progress-bar bg-dark" style="width:<?= $maks ? round($h['total'] / $maks * 100) : 0 ?>%"></div></div>
          <span style="width:110px" class="text-end"><?= rp($h['total']) ?></span>
        </div>
      <?php endforeach; ?>
    </div>
    <div class="col-lg-6">
      <div class="row g-3">
        <div class="col-md-6"><h6>Per Tipe Ruang</h6>
          <table class="table table-sm table-bordered bg-white"><thead class="table-light"><tr><th>Tipe</th><th>Trx</th><th>Total</th></tr></thead><tbody>
          <?php foreach ($perTipe as $r): ?><tr><td><?= e($r['nama_tipe']) ?></td><td><?= (int)$r['n'] ?></td><td><?= rp($r['total']) ?></td></tr><?php endforeach; ?>
          <?php if (!$perTipe): ?><tr><td colspan="3" class="text-muted text-center">-</td></tr><?php endif; ?></tbody></table></div>
        <div class="col-md-6"><h6>Per Metode Bayar</h6>
          <table class="table table-sm table-bordered bg-white"><thead class="table-light"><tr><th>Metode</th><th>Trx</th><th>Total</th></tr></thead><tbody>
          <?php foreach ($perMetode as $r): ?><tr><td><?= e($r['metode']) ?></td><td><?= (int)$r['n'] ?></td><td><?= rp($r['total']) ?></td></tr><?php endforeach; ?>
          <?php if (!$perMetode): ?><tr><td colspan="3" class="text-muted text-center">-</td></tr><?php endif; ?></tbody></table></div>
        <div class="col-md-6"><h6>Status Reservasi/Sewa</h6>
          <table class="table table-sm table-bordered bg-white"><tbody>
          <?php foreach ($status as $r): ?><tr><td><?= badge_sewa($r['status_sewa']) ?></td><td><?= (int)$r['n'] ?></td></tr><?php endforeach; ?>
          <?php if (!$status): ?><tr><td class="text-muted text-center">-</td></tr><?php endif; ?></tbody></table></div>
        <div class="col-md-6"><h6>Board Game Terpopuler</h6>
          <table class="table table-sm table-bordered bg-white"><tbody>
          <?php foreach ($populer as $r): ?><tr><td><?= e($r['judul']) ?></td><td><?= (int)$r['n'] ?>x</td></tr><?php endforeach; ?>
          <?php if (!$populer): ?><tr><td class="text-muted text-center">-</td></tr><?php endif; ?></tbody></table></div>
        <div class="col-12"><h6>Rata-rata Review (<?= (int)$skor['n'] ?> review)</h6>
          <?php if ($skor['n']): ?>
          <div class="row text-center small">
            <?php foreach (['a' => 'Kenyamanan', 'b' => 'Kebersihan', 'c' => 'Kepuasan', 'd' => 'Keramahan'] as $k => $l): ?>
              <div class="col-3"><div class="fw-bold fs-5"><?= number_format($skor[$k], 1, ',', '') ?></div><?= $l ?></div>
            <?php endforeach; ?>
          </div>
          <?php else: ?><p class="text-muted">Belum ada review.</p><?php endif; ?>
        </div>
      </div>
    </div>
  </div>
</div>
<?php require 'footer.php'; ?>
