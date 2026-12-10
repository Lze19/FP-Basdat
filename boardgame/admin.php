<?php
/* ADMIN: pantau reservasi, status meja, review; data master di admin_master.php */
require_once __DIR__ . '/koneksi.php';
$me  = butuh('Admin');
$tab = in_array($_GET['tab'] ?? '', ['reservasi', 'review']) ? $_GET['tab'] : 'reservasi';

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $aksi = $_POST['aksi'] ?? '';
    try {
        if (in_array($aksi, ['batal', 'hangus'])) {
            $n = run("UPDATE record_sewa SET status_sewa=? WHERE id_sewa=? AND status_sewa='Dipesan'", [$aksi === 'batal' ? 'Batal' : 'Hangus', $_POST['id_sewa'] ?? '']);
            if (!$n) throw new Exception('Hanya reservasi berstatus Dipesan yang bisa diubah.');
            flash('success', 'Status reservasi diubah.');
        } elseif ($aksi === 'tersedia') {   // setelah penjaga selesai memeriksa
            $idm = $_POST['id_meja'] ?? '';
            $c = row("SELECT COUNT(*) AS c FROM detail_pakai d JOIN eksemplar_board_games e ON e.id_eksemplar=d.id_eksemplar
                      WHERE e.status_eksemplar='Dipakai' AND d.id_sewa=(SELECT id_sewa FROM record_sewa WHERE id_meja=? AND status_sewa='Selesai' ORDER BY waktu_check_out DESC LIMIT 1)", [$idm])['c'];
            if ($c > 0) throw new Exception('Penjaga belum selesai memeriksa board game di meja ini.');
            run("UPDATE meja SET status_meja='Tersedia' WHERE id_meja=? AND status_meja='Perlu Dirapikan'", [$idm]);
            flash('success', 'Meja kembali tersedia.');
        } else throw new Exception('Aksi tidak dikenal.');
    } catch (Throwable $x) { flash('danger', 'Gagal: ' . $x->getMessage()); }
    header('Location: admin.php?tab=' . $tab); exit;
}

$judul = 'Admin'; $aktif = 'admin';
require 'header.php';
?>
<div class="container-fluid px-4 py-4">
  <h3 class="mb-3">Admin</h3>
  <?php $navAktif = $tab; include 'admin_nav.php'; ?>

<?php if ($tab === 'reservasi'):
  $mejaAll = rows("SELECT * FROM meja ORDER BY id_meja");
  $fs = $_GET['status'] ?? '';
  $sql = "SELECT s.*, p.nama_pelanggan AS nama, p.no_telp_pelanggan AS telp, m.nomor_meja FROM record_sewa s
          JOIN pelanggan p ON p.id_pelanggan=s.id_pelanggan JOIN meja m ON m.id_meja=s.id_meja";
  $par = []; $w = [];
  $q = trim($_GET['q'] ?? '');
  if (in_array($fs, ['Dipesan', 'Berlangsung', 'Selesai', 'Hangus', 'Batal'])) { $w[] = "s.status_sewa=?"; $par[] = $fs; }
  if ($q !== '') { $w[] = "(p.nama_pelanggan LIKE ? OR s.id_sewa LIKE ? OR p.no_telp_pelanggan LIKE ?)"; array_push($par, "%$q%", "%$q%", "%$q%"); }
  if ($w) $sql .= " WHERE " . implode(' AND ', $w);
  $sewa = rows($sql . " ORDER BY s.waktu_mulai_rencana DESC LIMIT 100", $par); ?>
  <div class="d-flex flex-wrap gap-2 mb-3 align-items-center">
    <?php foreach ($mejaAll as $m): ?>
      <form method="post" class="border rounded bg-white px-2 py-1 small d-flex align-items-center gap-2">
        <strong><?= e($m['nomor_meja']) ?></strong> <?= badge_meja($m['status_meja']) ?>
        <?php if ($m['status_meja'] === 'Perlu Dirapikan'): ?>
          <input type="hidden" name="aksi" value="tersedia"><input type="hidden" name="id_meja" value="<?= e($m['id_meja']) ?>">
          <button class="btn btn-sm btn-warning py-0">Set tersedia</button><?php endif; ?>
      </form>
    <?php endforeach; ?>
  </div>
  <div class="d-flex gap-2 mb-3">
    <form method="get" class="d-flex gap-2"><input type="hidden" name="tab" value="reservasi">
      <select name="status" class="form-select form-select-sm" onchange="this.form.submit()"><option value="">Semua status</option>
        <?php foreach (['Dipesan', 'Berlangsung', 'Selesai', 'Hangus', 'Batal'] as $st): ?><option <?= $fs === $st ? 'selected' : '' ?>><?= $st ?></option><?php endforeach; ?></select>
      <input name="q" value="<?= e($q) ?>" class="form-control form-control-sm" placeholder="cari nama / kode / telp" style="width:210px">
      <button class="btn btn-sm btn-outline-dark">Cari</button></form>
    <a href="reservasi.php" class="btn btn-sm btn-dark">+ Buat Reservasi (atas nama pelanggan)</a>
  </div>
  <div class="table-responsive"><table class="table table-bordered table-sm bg-white align-middle" style="font-size:.9rem">
    <thead class="table-light"><tr><th>Kode</th><th>Pelanggan</th><th>Meja</th><th>Jadwal</th><th>DP</th><th>Total</th><th>Status</th><th>Aksi</th></tr></thead><tbody>
    <?php foreach ($sewa as $s): $akhir = strtotime($s['waktu_mulai_rencana']) + (DURASI_QUICKPLAY + $s['jumlah_extend']) * 3600; ?>
      <tr><td><?= e($s['id_sewa']) ?><br><small class="text-muted"><?= e($s['jenis_sewa']) ?></small></td>
        <td><?= e($s['nama']) ?><br><small class="text-muted"><?= e($s['telp']) ?></small></td><td><?= e($s['nomor_meja']) ?></td>
        <td><?= date('d/m/Y H:i', strtotime($s['waktu_mulai_rencana'])) ?> - <?= date('H:i', $akhir) ?></td>
        <td><?= rp($s['dp_reservasi']) ?></td><td><?= $s['total_harga'] !== null ? rp($s['total_harga']) : '-' ?></td>
        <td><?= badge_sewa($s['status_sewa']) ?><?= $s['waktu_bayar'] ? ' <span class="badge text-bg-success">Lunas</span>' : '' ?></td>
        <td><?php if ($s['status_sewa'] === 'Dipesan'): ?>
          <form method="post" class="d-inline" onsubmit="return confirm('Batalkan?')"><input type="hidden" name="aksi" value="batal"><input type="hidden" name="id_sewa" value="<?= e($s['id_sewa']) ?>"><button class="btn btn-sm btn-outline-secondary">Batal</button></form>
          <form method="post" class="d-inline" onsubmit="return confirm('Hanguskan?')"><input type="hidden" name="aksi" value="hangus"><input type="hidden" name="id_sewa" value="<?= e($s['id_sewa']) ?>"><button class="btn btn-sm btn-outline-danger">Hangus</button></form>
        <?php else: ?><small class="text-muted">-</small><?php endif; ?></td></tr>
    <?php endforeach; ?></tbody></table></div>

<?php else:
  $rev = rows("SELECT n.*, p.nama_pelanggan AS nama, m.nomor_meja FROM penilaian_pelanggan n
               JOIN record_sewa s ON s.id_sewa=n.id_sewa JOIN pelanggan p ON p.id_pelanggan=s.id_pelanggan JOIN meja m ON m.id_meja=s.id_meja
               ORDER BY n.id_penilaian DESC LIMIT 100");
  $avg = row("SELECT COUNT(*) AS n, AVG(skor_kenyamanan) AS a, AVG(skor_kebersihan) AS b, AVG(skor_kepuasan) AS c, AVG(skor_keramahan) AS d FROM penilaian_pelanggan"); ?>
  <?php if ($avg['n']): ?>
  <div class="row text-center mb-4" style="max-width:640px">
    <?php foreach (['a' => 'Kenyamanan', 'b' => 'Kebersihan', 'c' => 'Kepuasan', 'd' => 'Keramahan'] as $k => $l): ?>
      <div class="col-3"><div class="fs-4 fw-bold"><?= number_format($avg[$k], 1, ',', '') ?></div><small class="text-muted"><?= $l ?></small></div>
    <?php endforeach; ?></div>
  <?php endif; ?>
  <div class="table-responsive"><table class="table table-bordered table-sm bg-white" style="font-size:.9rem">
    <thead class="table-light"><tr><th>Sewa</th><th>Pelanggan</th><th>Meja</th><th>Nyaman</th><th>Bersih</th><th>Puas</th><th>Ramah</th><th>Komentar</th></tr></thead><tbody>
    <?php foreach ($rev as $r): ?><tr><td><?= e($r['id_sewa']) ?></td><td><?= e($r['nama']) ?></td><td><?= e($r['nomor_meja']) ?></td>
      <td><?= (int)$r['skor_kenyamanan'] ?></td><td><?= (int)$r['skor_kebersihan'] ?></td><td><?= (int)$r['skor_kepuasan'] ?></td><td><?= (int)$r['skor_keramahan'] ?></td><td><?= e($r['komentar'] ?: '-') ?></td></tr><?php endforeach; ?>
    <?php if (!$rev): ?><tr><td colspan="8" class="text-center text-muted">Belum ada review.</td></tr><?php endif; ?></tbody></table></div>
<?php endif; ?>
</div>
<?php require 'footer.php'; ?>
