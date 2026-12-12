<?php
/* ADMIN: laporan ringkasan (agregasi) per bulan, memakai view v_transaksi_lunas */
require_once __DIR__ . '/koneksi.php';
$me = butuh('Admin');

$bulan = $_GET['bulan'] ?? date('Y-m');
if (!preg_match('/^\d{4}-\d{2}$/', $bulan) || !strtotime($bulan . '-01')) $bulan = date('Y-m');
$awal  = $bulan . '-01 00:00:00';
$akhir = date('Y-m-d H:i:s', strtotime($awal . ' +1 month'));
$w = "waktu_bayar >= ? AND waktu_bayar < ?"; $pw = [$awal, $akhir];

$ring    = row("SELECT COUNT(*) AS n, IFNULL(SUM(total_harga),0) AS total, IFNULL(AVG(total_harga),0) AS rata FROM v_transaksi_lunas WHERE $w", $pw);
$perHari = rows("SELECT DATE(waktu_bayar) AS hari, COUNT(*) AS n, SUM(total_harga) AS total FROM v_transaksi_lunas WHERE $w GROUP BY DATE(waktu_bayar) ORDER BY hari", $pw);
$perTipe = rows("SELECT tipe_meja, COUNT(*) AS n, SUM(total_harga) AS total FROM v_transaksi_lunas WHERE $w GROUP BY tipe_meja ORDER BY total DESC", $pw);
$perMet  = rows("SELECT metode_pembayaran AS metode, COUNT(*) AS n, SUM(total_harga) AS total FROM v_transaksi_lunas WHERE $w GROUP BY metode_pembayaran ORDER BY total DESC", $pw);
$atas    = rows("SELECT id_sewa, nomor_meja, total_harga FROM v_transaksi_lunas
                 WHERE $w AND total_harga > (SELECT AVG(total_harga) FROM v_transaksi_lunas WHERE $w) ORDER BY total_harga DESC", array_merge($pw, $pw));
$populer = rows("SELECT b.judul, COUNT(*) AS n FROM detail_pakai d
                 JOIN record_sewa s ON s.id_sewa=d.id_sewa
                 JOIN eksemplar_board_games e ON e.id_eksemplar=d.id_eksemplar
                 JOIN board_games b ON b.id_board_game=e.id_board_game
                 WHERE s.waktu_mulai_rencana >= ? AND s.waktu_mulai_rencana < ? GROUP BY b.id_board_game, b.judul ORDER BY n DESC, b.judul LIMIT 5", $pw);
$skor = row("SELECT COUNT(*) AS n, AVG(n.skor_kenyamanan) AS a, AVG(n.skor_kebersihan) AS b, AVG(n.skor_kepuasan) AS c, AVG(n.skor_keramahan) AS d
             FROM penilaian_pelanggan n JOIN record_sewa s ON s.id_sewa=n.id_sewa
             WHERE s.waktu_mulai_rencana >= ? AND s.waktu_mulai_rencana < ?", $pw);
$maks = 0; foreach ($perHari as $h) $maks = max($maks, $h['total']);

$judul = 'Laporan'; $aktif = 'admin';
require 'header.php';
?>
<div class="container-fluid px-4 py-4">
  <h3 class="mb-3">Admin</h3>
  <?php $navAktif = 'laporan'; include 'admin_nav.php'; ?>
  <form method="get" class="d-flex gap-2 mb-4" style="max-width:300px">
    <input type="month" name="bulan" class="form-control" value="<?= e($bulan) ?>"><button class="btn btn-dark">Tampilkan</button>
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
        <div class="d-flex align-items-center gap-2 mb-1 small"><span style="width:80px"><?= date('d/m/Y', strtotime($h['hari'])) ?></span>
          <div class="progress flex-grow-1" style="height:18px"><div class="progress-bar bg-dark" style="width:<?= $maks ? round($h['total'] / $maks * 100) : 0 ?>%"></div></div>
          <span style="width:110px" class="text-end"><?= rp($h['total']) ?></span></div>
      <?php endforeach; ?>
      <h6 class="mt-4">Transaksi di Atas Rata-rata</h6>
      <table class="table table-sm table-bordered bg-white"><tbody>
        <?php foreach ($atas as $r): ?><tr><td><?= e($r['id_sewa']) ?></td><td><?= e($r['nomor_meja']) ?></td><td class="text-end"><?= rp($r['total_harga']) ?></td></tr><?php endforeach; ?>
        <?php if (!$atas): ?><tr><td class="text-muted text-center">-</td></tr><?php endif; ?></tbody></table>
    </div>
    <div class="col-lg-6"><div class="row g-3">
      <div class="col-md-6"><h6>Per Tipe Meja</h6><table class="table table-sm table-bordered bg-white"><thead class="table-light"><tr><th>Tipe</th><th>Trx</th><th>Total</th></tr></thead><tbody>
        <?php foreach ($perTipe as $r): ?><tr><td><?= e($r['tipe_meja']) ?></td><td><?= (int)$r['n'] ?></td><td><?= rp($r['total']) ?></td></tr><?php endforeach; ?>
        <?php if (!$perTipe): ?><tr><td colspan="3" class="text-muted text-center">-</td></tr><?php endif; ?></tbody></table></div>
      <div class="col-md-6"><h6>Per Metode Bayar</h6><table class="table table-sm table-bordered bg-white"><thead class="table-light"><tr><th>Metode</th><th>Trx</th><th>Total</th></tr></thead><tbody>
        <?php foreach ($perMet as $r): ?><tr><td><?= e($r['metode']) ?></td><td><?= (int)$r['n'] ?></td><td><?= rp($r['total']) ?></td></tr><?php endforeach; ?>
        <?php if (!$perMet): ?><tr><td colspan="3" class="text-muted text-center">-</td></tr><?php endif; ?></tbody></table></div>
      <div class="col-md-6"><h6>Board Game Terpopuler</h6><table class="table table-sm table-bordered bg-white"><tbody>
        <?php foreach ($populer as $r): ?><tr><td><?= e($r['judul']) ?></td><td><?= (int)$r['n'] ?>x</td></tr><?php endforeach; ?>
        <?php if (!$populer): ?><tr><td class="text-muted text-center">-</td></tr><?php endif; ?></tbody></table></div>
      <div class="col-md-6"><h6>Rata-rata Review (<?= (int)$skor['n'] ?>)</h6>
        <?php if ($skor['n']): foreach (['a' => 'Kenyamanan', 'b' => 'Kebersihan', 'c' => 'Kepuasan', 'd' => 'Keramahan'] as $k => $l): ?>
          <div class="d-flex justify-content-between small border-bottom py-1"><span><?= $l ?></span><strong><?= number_format($skor[$k], 1, ',', '') ?></strong></div>
        <?php endforeach; else: ?><p class="text-muted">Belum ada review.</p><?php endif; ?></div>
    </div></div>
  </div>
</div>
<?php require 'footer.php'; ?>
