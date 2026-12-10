<?php
$judul = 'Katalog Board Game'; $aktif = 'layanan';
require 'header.php';

$q   = trim($_GET['q'] ?? '');
$kat = trim($_GET['kategori'] ?? '');
$sql = "SELECT b.*,
  (SELECT COUNT(*) FROM eksemplar_board_games e WHERE e.id_board_game=b.id_board_game AND e.kondisi='Baik' AND e.status_eksemplar='Tersedia') AS tersedia,
  (SELECT COUNT(*) FROM eksemplar_board_games e WHERE e.id_board_game=b.id_board_game) AS total
  FROM board_games b WHERE b.judul LIKE ?";
$p = ['%' . $q . '%'];
if ($kat !== '') { $sql .= " AND b.kategori=?"; $p[] = $kat; }
$games = rows($sql . " ORDER BY b.judul", $p);
$kategori = rows("SELECT DISTINCT kategori FROM board_games ORDER BY kategori");
?>
<div class="container py-5" id="cari">
  <h4 class="text-center mb-4">Katalog Board Game</h4>

  <form class="row g-2 justify-content-center mb-4" method="get">
    <div class="col-md-5">
      <div class="input-group">
        <span class="input-group-text bg-white"><i class="bi bi-search"></i></span>
        <input type="text" name="q" value="<?= e($q) ?>" class="form-control" placeholder="Cari judul, contoh: catan">
      </div>
    </div>
    <div class="col-md-3">
      <select name="kategori" class="form-select">
        <option value="">Semua kategori</option>
        <?php foreach ($kategori as $k): ?>
          <option <?= $kat === $k['kategori'] ? 'selected' : '' ?>><?= e($k['kategori']) ?></option>
        <?php endforeach; ?>
      </select>
    </div>
    <div class="col-md-2 d-grid"><button class="btn btn-dark">Cari</button></div>
  </form>

  <?php if (!$games): ?>
    <p class="text-center text-danger">Board game tidak ditemukan. Coba kata lain.</p>
  <?php endif; ?>

  <div class="row">
    <?php foreach ($games as $g): ?>
    <div class="col-sm-6 col-lg-4 mb-3">
      <div class="card h-100">
        <div class="card-body text-center">
          <i class="bi bi-puzzle fs-1"></i>
          <h5 class="card-title text-warning mt-2"><strong><?= e($g['judul']) ?></strong></h5>
          <p class="text-muted mb-1"><?= e($g['kategori']) ?></p>
          <p class="mb-2"><i class="bi bi-people"></i> <?= (int)$g['min_pemain'] ?>-<?= (int)$g['max_pemain'] ?> pemain</p>
          <?php if ($g['tersedia'] > 0): ?>
            <span class="badge text-bg-success">Tersedia <?= (int)$g['tersedia'] ?>/<?= (int)$g['total'] ?></span>
          <?php else: ?>
            <span class="badge text-bg-secondary">Sedang dipakai / tidak tersedia</span>
          <?php endif; ?>
        </div>
      </div>
    </div>
    <?php endforeach; ?>
  </div>
</div>
<?php require 'footer.php'; ?>
