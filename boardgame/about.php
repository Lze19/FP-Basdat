<?php
$judul = 'About Us'; $aktif = 'about';
require 'header.php';
$tim = [
  ['Danadyaksa Fathi Kenoji', '5054261019'],
  ['Farrel Ifsal Kusumasyaputra', '5054261049'],
  ['Muhammad Yasin Thalib Santoso', '5054261048'],
  ['Nairo Tammuz Yehuda Purba', '5054261032'],
  ['Rayy Ahsan Muhammad', '5054261023'],
];
?>
<section class="text-center" style="padding:80px 20px">
  <div class="container">
    <h1 class="fw-bold mb-4" style="font-size:3rem">BOARD GAME LOUNGE</h1>
    <p class="text-muted mx-auto" style="font-size:1.1rem;max-width:800px">
      Board Game Lounge adalah usaha penyewaan tempat bermain board game di Surabaya dengan konsep comfy board game.
      Pelanggan bisa memilih berbagai board game tanpa harus memilikinya, ditemani Game Master yang menjelaskan aturan
      dan membantu jalannya permainan. Tersedia meja umum dan ruang VIP, buka setiap hari pukul 10.00 - 23.00.
    </p>
  </div>
</section>

<div class="container px-4 pb-5">
  <h5 class="text-center mb-4">Kelompok 7 - Basis Data</h5>
  <div class="row g-4 justify-content-center">
    <?php foreach ($tim as $t): ?>
    <div class="col-6 col-md-4 col-lg-2 d-flex">
      <div class="team-card w-100 text-center">
        <p class="team-name"><?= e($t[0]) ?></p>
        <p class="team-role"><?= e($t[1]) ?></p>
      </div>
    </div>
    <?php endforeach; ?>
  </div>
  <p class="text-center text-muted mt-4 small">Teknik Informatika - Rekayasa Kecerdasan Artifisial, ITS</p>
</div>
<?php require 'footer.php'; ?>
