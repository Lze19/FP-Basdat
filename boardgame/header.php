<?php
require_once __DIR__ . '/koneksi.php';
$judul = $judul ?? 'Board Game Lounge';
$aktif = $aktif ?? '';
$flash = $_SESSION['flash'] ?? null;
unset($_SESSION['flash']);
function act($k) { global $aktif; return $aktif === $k ? ' active' : ''; }
?>
<!DOCTYPE html>
<html lang="id">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title><?= e($judul) ?> | Board Game Lounge</title>
  <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.8/dist/css/bootstrap.min.css" rel="stylesheet"
    integrity="sha384-sRIl4kxILFvY47J16cr9ZwB07vP4J8+LH7qKQnuqkuIAvNWLzeN8tE5YBujZqJLB" crossorigin="anonymous">
  <link rel="stylesheet" href="https://cdn.jsdelivr.net/npm/bootstrap-icons@1.13.1/font/bootstrap-icons.min.css">
  <style>
    body { background-color: #f8f9fa; font-family: 'Segoe UI', Tahoma, Geneva, Verdana, sans-serif; }
    .hero { min-height: 360px; display: flex; align-items: center; justify-content: center; text-align: center; color: #fff; padding: 40px 20px; }
    .hs1 { background: linear-gradient(135deg, #1f1f1f, #515151); }
    .hs2 { background: linear-gradient(135deg, #515151, #2b3a42); }
    .hs3 { background: linear-gradient(135deg, #2b2b2b, #6b5b3e); }
    .team-card { border: none; border-radius: 15px; padding: 20px; background: #f1f1f1; transition: .3s; }
    .team-card:hover { transform: translateY(-5px); background: #e9ecef; }
    .team-name { font-weight: 600; font-size: 1.05rem; margin-bottom: 4px; }
    .team-role { font-size: .9rem; color: #777; margin: 0; }
    .rating { color: #f5a623; }
    .meja-card { border-radius: 12px; }
  </style>
</head>
<body class="d-flex flex-column min-vh-100">

<nav class="navbar navbar-expand-md bg-white sticky-top">
  <div class="container-fluid mx-3">
    <a href="index.php" class="navbar-brand fw-bold d-flex align-items-center gap-2">
      <i class="bi bi-dice-5-fill fs-4"></i><span>BOARD GAME LOUNGE.</span>
    </a>
    <button class="navbar-toggler" type="button" data-bs-toggle="collapse" data-bs-target="#navbarSupportedContent"
      aria-controls="navbarSupportedContent" aria-expanded="false" aria-label="Toggle navigation">
      <span class="navbar-toggler-icon"></span>
    </button>
    <div class="collapse navbar-collapse" id="navbarSupportedContent">
      <ul class="navbar-nav ms-auto mb-2 mb-lg-0">
        <li class="nav-item mx-3"><a class="nav-link<?= act('home') ?>" href="index.php">HOME</a></li>
        <li class="nav-item mx-3 dropdown">
          <a class="nav-link dropdown-toggle<?= act('layanan') ?>" href="#" role="button" data-bs-toggle="dropdown" aria-expanded="false">LAYANAN</a>
          <ul class="dropdown-menu">
            <li><a class="dropdown-item" href="fasilitas.php">Fasilitas &amp; Tarif</a></li>
            <li><a class="dropdown-item" href="boardgames.php">Katalog Board Game</a></li>
          </ul>
        </li>
        <li class="nav-item mx-3"><a class="nav-link<?= act('reservasi') ?>" href="reservasi.php">RESERVASI</a></li>
        <li class="nav-item mx-3"><a class="nav-link<?= act('about') ?>" href="about.php">ABOUT US</a></li>
        <li class="nav-item mx-3"><a class="nav-link<?= act('riwayat') ?>" href="riwayat.php" title="Riwayat reservasi"><i class="bi bi-calendar2-check"></i></a></li>
        <li class="nav-item mx-3"><a class="nav-link<?= act('cari') ?>" href="boardgames.php#cari" title="Cari board game"><i class="bi bi-search"></i></a></li>
        <li class="nav-item mx-3"><a class="nav-link<?= act('admin') ?>" href="<?= staff() ? halaman_peran(staff()['jabatan']) : 'login.php' ?>" title="Login petugas"><i class="bi bi-person-gear"></i></a></li>
      </ul>
    </div>
  </div>
</nav>

<?php if (staff()): $st = staff(); ?>
  <div class="bg-dark text-light small py-1 px-3 d-flex justify-content-between">
    <span>Masuk sebagai <strong><?= e($st['nama']) ?></strong> (<?= e($st['jabatan']) ?>)</span>
    <span><a class="text-light me-3" href="<?= halaman_peran($st['jabatan']) ?>">Halaman <?= e($st['jabatan']) ?></a><a class="text-light" href="login.php?logout=1">Logout</a></span>
  </div>
<?php endif; ?>

<?php if ($flash): ?>
  <div class="container mt-3"><div class="alert alert-<?= e($flash[0]) ?> mb-0"><?= e($flash[1]) ?></div></div>
<?php endif; ?>
