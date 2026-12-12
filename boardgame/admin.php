<?php
/* ADMIN: pantau transaksi dan status meja; data master di admin_master.php */
require_once __DIR__ . '/koneksi.php';
$me  = butuh('Admin');

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $aksi = $_POST['aksi'] ?? '';
    try {
        if ($aksi === 'tersedia') {   // setelah penjaga selesai memeriksa
            $idm = $_POST['id_meja'] ?? '';
            $c = row("SELECT COUNT(*) AS c FROM detail_pakai d JOIN eksemplar_board_games e ON e.id_eksemplar=d.id_eksemplar
                      WHERE e.status_eksemplar='Dipakai' AND d.id_sewa=(SELECT id_sewa FROM record_sewa WHERE id_meja=? AND status_sewa='Selesai' ORDER BY waktu_check_out DESC LIMIT 1)", [$idm])['c'];
            if ($c > 0) throw new Exception('Penjaga belum selesai memeriksa board game di meja ini.');
            run("UPDATE meja SET status_meja='Tersedia' WHERE id_meja=? AND status_meja='Perlu Dirapikan'", [$idm]);
            flash('success', 'Meja kembali tersedia.');
        } else throw new Exception('Aksi tidak dikenal.');
    } catch (Throwable $x) { flash('danger', 'Gagal: ' . $x->getMessage()); }
    header('Location: admin.php'); exit;
}

$judul = 'Admin'; $aktif = 'admin';
require 'header.php';
?>
<div class="container-fluid px-4 py-4">
  <h3 class="mb-3">Admin</h3>
  <?php $navAktif = 'sewa'; include 'admin_nav.php'; ?>

<?php
  $mejaAll = rows("SELECT * FROM meja ORDER BY id_meja");
  $fs = $_GET['status'] ?? '';
  $sql = "SELECT s.*, p.nama_pelanggan AS nama, p.no_telp_pelanggan AS telp, m.nomor_meja FROM record_sewa s
          JOIN pelanggan p ON p.id_pelanggan=s.id_pelanggan JOIN meja m ON m.id_meja=s.id_meja";
  $par = []; $w = [];
  $q = trim($_GET['q'] ?? '');
  if (in_array($fs, ['Berlangsung', 'Selesai'])) { $w[] = "s.status_sewa=?"; $par[] = $fs; }
  if ($q !== '') { $w[] = "(p.nama_pelanggan LIKE ? OR s.id_sewa LIKE ? OR p.no_telp_pelanggan LIKE ?)"; array_push($par, "%$q%", "%$q%", "%$q%"); }
  if ($w) $sql .= " WHERE " . implode(' AND ', $w);
  $sewa = rows($sql . " ORDER BY s.waktu_check_in DESC LIMIT 100", $par); ?>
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
    <form method="get" class="d-flex gap-2"><select name="status" class="form-select form-select-sm" onchange="this.form.submit()"><option value="">Semua status</option>
        <?php foreach (['Berlangsung', 'Selesai'] as $st): ?><option <?= $fs === $st ? 'selected' : '' ?>><?= $st ?></option><?php endforeach; ?></select>
      <input name="q" value="<?= e($q) ?>" class="form-control form-control-sm" placeholder="cari nama / kode / telp" style="width:210px">
      <button class="btn btn-sm btn-outline-dark">Cari</button></form>
  </div>
  <div class="table-responsive"><table class="table table-bordered table-sm bg-white align-middle" style="font-size:.9rem">
    <thead class="table-light"><tr><th>Kode</th><th>Pelanggan</th><th>Meja</th><th>Waktu (selesai/rencana)</th><th>Total</th><th>Status</th></tr></thead><tbody>
    <?php foreach ($sewa as $s): $akhir = strtotime($s['waktu_check_in']) + (DURASI_QUICKPLAY + $s['jumlah_extend']) * 3600; ?>
      <tr><td><?= e($s['id_sewa']) ?></td>
        <td><?= e($s['nama']) ?><br><small class="text-muted"><?= e($s['telp']) ?></small></td><td><?= e($s['nomor_meja']) ?></td>
        <td><?= date('d/m/Y H:i', strtotime($s['waktu_check_in'])) ?> - <?= date('H:i', $s['waktu_check_out'] ? strtotime($s['waktu_check_out']) : $akhir) ?></td>
        <td><?= $s['total_harga'] !== null ? rp($s['total_harga']) : '-' ?></td>
        <td><?= badge_sewa($s['status_sewa']) ?><?= $s['waktu_bayar'] ? ' <span class="badge text-bg-success">Lunas</span>' : '' ?></td></tr>
    <?php endforeach; ?></tbody></table></div>

</div>
<?php require 'footer.php'; ?>
