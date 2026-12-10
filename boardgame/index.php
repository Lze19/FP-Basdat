<?php
$judul = 'Home'; $aktif = 'home';
require 'header.php';

$tipe = rows("SELECT m.tipe_meja AS nama_tipe, COUNT(*) AS jml, MAX(m.kapasitas) AS kap,
  (SELECT harga FROM tarif x WHERE x.tipe_tarif=m.tipe_meja AND x.jenis_hari='Weekday' AND x.jenis_tarif='Quickplay') AS hd,
  (SELECT harga FROM tarif x WHERE x.tipe_tarif=m.tipe_meja AND x.jenis_hari='Weekend' AND x.jenis_tarif='Quickplay') AS he
  FROM meja m GROUP BY m.tipe_meja ORDER BY m.tipe_meja");

$games = rows("SELECT b.*,
  (SELECT COUNT(*) FROM eksemplar_board_games e WHERE e.id_board_game=b.id_board_game AND e.kondisi='Baik' AND e.status_eksemplar='Tersedia') AS tersedia
  FROM board_games b ORDER BY b.id_board_game DESC LIMIT 4");

$review = rows("SELECT p.nama_pelanggan AS nama, n.komentar,
  ROUND((n.skor_kenyamanan+n.skor_kebersihan+n.skor_kepuasan+n.skor_keramahan)/4) AS rata
  FROM penilaian_pelanggan n
  JOIN record_sewa s ON s.id_sewa=n.id_sewa
  JOIN pelanggan p ON p.id_pelanggan=s.id_pelanggan
  ORDER BY n.id_penilaian DESC LIMIT 4");
?>

<div id="carouselHero" class="carousel slide" data-bs-ride="carousel">
  <div class="carousel-inner">
    <div class="carousel-item active"><div class="hero hs1"><div>
      <h1 class="fw-bold">Main Board Game Tanpa Ribet</h1>
      <p class="lead mb-3">Tempat nyaman, koleksi lengkap, ditemani Game Master.</p>
      <a href="reservasi.php" class="btn btn-outline-light">Reservasi Meja</a>
    </div></div></div>
    <div class="carousel-item"><div class="hero hs2"><div>
      <h1 class="fw-bold">Quickplay 2 Jam</h1>
      <p class="lead mb-3">Perpanjang kapan saja lewat layanan Extend per jam.</p>
      <a href="fasilitas.php" class="btn btn-outline-light">Lihat Tarif</a>
    </div></div></div>
    <div class="carousel-item"><div class="hero hs3"><div>
      <h1 class="fw-bold">Koleksi Board Game</h1>
      <p class="lead mb-3">Dari party game sampai strategi, tinggal pilih.</p>
      <a href="boardgames.php" class="btn btn-outline-light">Lihat Katalog</a>
    </div></div></div>
  </div>
  <button class="carousel-control-prev" type="button" data-bs-target="#carouselHero" data-bs-slide="prev">
    <span class="carousel-control-prev-icon" aria-hidden="true"></span><span class="visually-hidden">Previous</span>
  </button>
  <button class="carousel-control-next" type="button" data-bs-target="#carouselHero" data-bs-slide="next">
    <span class="carousel-control-next-icon" aria-hidden="true"></span><span class="visually-hidden">Next</span>
  </button>
</div>

<div class="container py-5">
  <h2 class="text-center mb-4">Pilih Fasilitasmu</h2>
  <div class="row justify-content-center g-4">
    <?php foreach ($tipe as $t): ?>
    <div class="col-md-5">
      <div class="card h-100 shadow-sm">
        <div class="card-body text-center">
          <h4 class="text-warning"><strong><?= e($t['nama_tipe']) ?></strong></h4>
          <p class="text-muted mb-2"><?= e(desk_tipe($t['nama_tipe'])) ?></p>
          <p class="mb-1"><?= (int)$t['jml'] ?> meja &bull; maks <?= (int)$t['kap'] ?> orang/meja</p>
          <p class="mb-1">Weekday <strong><?= rp($t['hd']) ?></strong> / 2 jam</p>
          <p class="mb-3">Weekend <strong><?= rp($t['he']) ?></strong> / 2 jam</p>
          <a href="reservasi.php" class="btn btn-dark w-100"><i class="bi bi-calendar-plus"></i> Reservasi</a>
        </div>
      </div>
    </div>
    <?php endforeach; ?>
  </div>
</div>

<div class="container pb-4">
  <h2 class="text-center mb-4">Board Game Terbaru</h2>
  <div class="row">
    <?php foreach ($games as $g): ?>
    <div class="col-6 col-md-3 mb-4">
      <div class="card h-100">
        <div class="card-body text-center">
          <i class="bi bi-puzzle fs-1"></i>
          <h5 class="text-warning mt-2"><strong><?= e($g['judul']) ?></strong></h5>
          <p class="mb-1 text-muted"><?= e($g['kategori']) ?></p>
          <p class="mb-1"><i class="bi bi-people"></i> <?= (int)$g['min_pemain'] ?>-<?= (int)$g['max_pemain'] ?> pemain</p>
          <small class="text-muted"><?= (int)$g['tersedia'] ?> eksemplar tersedia</small>
        </div>
      </div>
    </div>
    <?php endforeach; ?>
  </div>
  <div class="text-center"><a href="boardgames.php" class="btn btn-outline-dark btn-sm">Lihat Semua</a></div>
</div>

<div class="container py-4">
  <h2 class="text-center mb-4">Kata Mereka</h2>
  <?php if (!$review): ?>
    <p class="text-center text-muted">Belum ada review.</p>
  <?php else: ?>
  <div class="row">
    <?php foreach ($review as $r): ?>
    <div class="col-6 col-md-3 mb-4">
      <div class="card h-100">
        <div class="card-body">
          <h6 class="text-muted mb-1"><?= e($r['nama']) ?></h6>
          <div class="rating mb-1"><?= bintang($r['rata']) ?></div>
          <p class="card-text">"<?= e($r['komentar'] ?: 'Seru banget!') ?>"</p>
        </div>
      </div>
    </div>
    <?php endforeach; ?>
  </div>
  <?php endif; ?>
</div>

<div class="container-fluid bg-light py-5">
  <div class="container"><div class="row text-center">
    <div class="col-4"><i class="bi bi-controller fs-2"></i><p class="fw-semibold mt-2 mb-0">Game Master</p></div>
    <div class="col-4"><i class="bi bi-cup-hot fs-2"></i><p class="fw-semibold mt-2 mb-0">Comfy Place</p></div>
    <div class="col-4"><i class="bi bi-calendar-check fs-2"></i><p class="fw-semibold mt-2 mb-0">Reservasi Mudah</p></div>
  </div></div>
</div>

<?php require 'footer.php'; ?>
