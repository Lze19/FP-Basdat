<?php
require_once __DIR__ . '/koneksi.php';

$telp = preg_replace('/\D/', '', $_REQUEST['telp'] ?? '');

if ($_SERVER['REQUEST_METHOD'] === 'POST' && ($_POST['aksi'] ?? '') === 'batal') {
    $s = row("SELECT s.* FROM record_sewa s JOIN pelanggan p ON p.id_pelanggan=s.id_pelanggan WHERE s.id_sewa=? AND p.no_telp_pelanggan=?",
        [$_POST['id_sewa'] ?? '', $telp]);
    if (!$s || $s['status_sewa'] !== 'Dipesan') flash('danger', 'Reservasi tidak bisa dibatalkan.');
    elseif (strtotime($s['waktu_mulai_rencana']) - 3600 < time()) flash('danger', 'Pembatalan paling lambat 1 jam sebelum jam mulai.');
    else { run("UPDATE record_sewa SET status_sewa='Batal' WHERE id_sewa=?", [$s['id_sewa']]); flash('success', 'Reservasi ' . $s['id_sewa'] . ' dibatalkan.'); }
    header('Location: riwayat.php?telp=' . urlencode($telp));
    exit;
}

$data = [];
if ($telp !== '') {
    $data = rows("SELECT s.*, m.nomor_meja, n.id_penilaian
        FROM record_sewa s
        JOIN pelanggan p ON p.id_pelanggan=s.id_pelanggan
        JOIN meja m ON m.id_meja=s.id_meja
        LEFT JOIN penilaian_pelanggan n ON n.id_sewa=s.id_sewa
        WHERE p.no_telp_pelanggan=? ORDER BY s.waktu_mulai_rencana DESC", [$telp]);
}

$judul = 'Riwayat Reservasi'; $aktif = 'riwayat';
require 'header.php';
?>
<div class="container py-5">
  <div class="row justify-content-center"><div class="col-lg-7">
    <div class="text-center mb-4">
      <h2 class="fw-bold">Riwayat Reservasi</h2>
      <p class="text-muted mb-0">Masukkan no. telepon yang dipakai saat reservasi.</p>
    </div>
    <form method="get">
      <div class="input-group input-group-lg">
        <span class="input-group-text bg-white"><i class="bi bi-telephone"></i></span>
        <input type="tel" name="telp" class="form-control" value="<?= e($telp) ?>" placeholder="08123456789" required>
        <button class="btn btn-dark" type="submit">Cari</button>
      </div>
    </form>
  </div></div>

  <?php if ($telp !== ''): ?>
  <div class="mt-4">
    <?php if (!$data): ?>
      <p class="text-center text-danger">Tidak ada reservasi untuk nomor ini.</p>
    <?php else: ?>
    <div class="table-responsive"><table class="table table-bordered bg-white align-middle">
      <thead class="table-light"><tr><th>Kode</th><th>Meja</th><th>Jadwal</th><th>DP</th><th>Total</th><th>Status</th><th>Aksi</th></tr></thead>
      <tbody>
      <?php foreach ($data as $s):
        $selesai = strtotime($s['waktu_mulai_rencana']) + (DURASI_QUICKPLAY + $s['jumlah_extend']) * 3600; ?>
        <tr>
          <td><?= e($s['id_sewa']) ?></td>
          <td><?= e($s['nomor_meja']) ?></td>
          <td><?= date('d/m/Y H:i', strtotime($s['waktu_mulai_rencana'])) ?> - <?= date('H:i', $selesai) ?></td>
          <td><?= rp($s['dp_reservasi']) ?></td>
          <td><?= $s['total_harga'] !== null ? rp($s['total_harga']) : '-' ?></td>
          <td><?= badge_sewa($s['status_sewa']) ?><?= $s['waktu_bayar'] ? ' <span class="badge text-bg-success">Lunas</span>' : '' ?></td>
          <td>
            <?php if ($s['status_sewa'] === 'Dipesan'): ?>
              <form method="post" onsubmit="return confirm('Batalkan reservasi ini?')">
                <input type="hidden" name="aksi" value="batal"><input type="hidden" name="telp" value="<?= e($telp) ?>">
                <input type="hidden" name="id_sewa" value="<?= e($s['id_sewa']) ?>">
                <button class="btn btn-sm btn-outline-danger">Batalkan</button>
              </form>
            <?php elseif ($s['status_sewa'] === 'Selesai' && !$s['id_penilaian']): ?>
              <a class="btn btn-sm btn-dark" href="review.php?id=<?= e($s['id_sewa']) ?>&telp=<?= e($telp) ?>">Beri Review</a>
            <?php elseif ($s['id_penilaian']): ?>
              <small class="text-muted">Sudah direview</small>
            <?php endif; ?>
          </td>
        </tr>
      <?php endforeach; ?>
      </tbody>
    </table></div>
    <?php endif; ?>
  </div>
  <?php endif; ?>
</div>
<?php require 'footer.php'; ?>
