<?php
require_once __DIR__ . '/koneksi.php';

$id   = $_REQUEST['id'] ?? '';
$telp = preg_replace('/\D/', '', $_REQUEST['telp'] ?? '');
$s = row("SELECT s.*, m.nomor_meja FROM record_sewa s
          JOIN pelanggan p ON p.id_pelanggan=s.id_pelanggan
          JOIN meja m ON m.id_meja=s.id_meja
          WHERE s.id_sewa=? AND p.no_telp_pelanggan=? AND s.status_sewa='Selesai'", [$id, $telp]);
$sudah = $s ? row("SELECT id_penilaian FROM penilaian_pelanggan WHERE id_sewa=?", [$id]) : null;

if ($s && !$sudah && $_SERVER['REQUEST_METHOD'] === 'POST') {
    $sk = [];
    foreach (['kenyamanan', 'kebersihan', 'kepuasan', 'keramahan'] as $k) $sk[$k] = (int)($_POST[$k] ?? 0);
    if (min($sk) < 1 || max($sk) > 5) flash('danger', 'Semua skor harus 1-5.');
    else {
        run("INSERT INTO penilaian_pelanggan (id_penilaian,id_sewa,skor_kenyamanan,skor_kebersihan,skor_kepuasan,skor_keramahan,komentar)
             VALUES (?,?,?,?,?,?,?)",
            [next_id('RV', 'penilaian_pelanggan', 'id_penilaian', 6), $id, $sk['kenyamanan'], $sk['kebersihan'], $sk['kepuasan'], $sk['keramahan'], trim($_POST['komentar'] ?? '') ?: null]);
        flash('success', 'Terima kasih atas review-nya!');
        header('Location: riwayat.php?telp=' . urlencode($telp));
        exit;
    }
}

$judul = 'Review'; $aktif = 'riwayat';
require 'header.php';
?>
<div class="container py-5"><div class="row justify-content-center"><div class="col-lg-6">
  <h2 class="text-center mb-4">Beri Review</h2>
  <?php if (!$s): ?>
    <div class="alert alert-danger">Transaksi tidak ditemukan atau belum selesai. <a href="riwayat.php">Kembali</a></div>
  <?php elseif ($sudah): ?>
    <div class="alert alert-info">Transaksi ini sudah direview. <a href="riwayat.php?telp=<?= e($telp) ?>">Kembali</a></div>
  <?php else: ?>
  <div class="card shadow-sm"><div class="card-body">
    <p class="text-muted">Kode <strong><?= e($s['id_sewa']) ?></strong> &bull; <?= e($s['nomor_meja']) ?></p>
    <form method="post">
      <input type="hidden" name="id" value="<?= e($id) ?>"><input type="hidden" name="telp" value="<?= e($telp) ?>">
      <?php foreach (['kenyamanan' => 'Kenyamanan', 'kebersihan' => 'Kebersihan', 'kepuasan' => 'Kepuasan', 'keramahan' => 'Keramahan'] as $k => $lbl): ?>
      <div class="mb-3">
        <label class="form-label"><?= $lbl ?></label>
        <select name="<?= $k ?>" class="form-select" required>
          <option value="">- skor 1 sampai 5 -</option>
          <?php for ($i = 5; $i >= 1; $i--): ?><option value="<?= $i ?>"><?= $i ?> - <?= ['', 'Buruk', 'Kurang', 'Cukup', 'Baik', 'Sangat baik'][$i] ?></option><?php endfor; ?>
        </select>
      </div>
      <?php endforeach; ?>
      <div class="mb-3"><label class="form-label">Komentar (opsional)</label><textarea name="komentar" class="form-control" rows="3"></textarea></div>
      <div class="d-grid"><button class="btn btn-dark">Kirim Review</button></div>
    </form>
  </div></div>
  <?php endif; ?>
</div></div></div>
<?php require 'footer.php'; ?>
