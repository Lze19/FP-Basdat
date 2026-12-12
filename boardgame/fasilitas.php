<?php
$judul = 'Fasilitas & Tarif'; $aktif = 'layanan';
require 'header.php';

$tipe  = rows("SELECT DISTINCT tipe_tarif AS nama_tipe FROM tarif ORDER BY tipe_tarif");
$tarif = rows("SELECT * FROM tarif ORDER BY tipe_tarif, jenis_hari DESC, jenis_tarif");
$map = [];
foreach ($tarif as $t) $map[$t['tipe_tarif']][$t['jenis_hari']][$t['jenis_tarif']] = $t['harga'];
$meja = rows("SELECT * FROM meja ORDER BY id_meja");
?>
<div class="container py-5">
  <h4 class="text-center mb-5">Fasilitas &amp; Tarif</h4>

  <div class="row g-4 justify-content-center mb-5">
    <?php foreach ($tipe as $t): $h = $map[$t['nama_tipe']] ?? []; ?>
    <div class="col-lg-5">
      <div class="card h-100 shadow-sm">
        <div class="card-body">
          <h5 class="text-warning text-center"><strong><?= e($t['nama_tipe']) ?></strong></h5>
          <p class="text-center text-muted"><?= e(desk_tipe($t['nama_tipe'])) ?></p>
          <table class="table table-sm text-center mb-0">
            <thead><tr><th></th><th>Quickplay (2 jam)</th><th>Extend (/jam)</th></tr></thead>
            <tbody>
              <?php foreach (['Weekday', 'Weekend'] as $hari): ?>
              <tr>
                <th><?= $hari ?></th>
                <td><?= isset($h[$hari]['Quickplay']) ? rp($h[$hari]['Quickplay']) : '-' ?></td>
                <td><?= isset($h[$hari]['Extend']) ? rp($h[$hari]['Extend']) : '-' ?></td>
              </tr>
              <?php endforeach; ?>
            </tbody>
          </table>
        </div>
      </div>
    </div>
    <?php endforeach; ?>
  </div>

  <h5 class="text-center mb-3" id="status">Status Meja Saat Ini</h5>
  <div class="row g-3">
    <?php foreach ($meja as $m): ?>
    <div class="col-6 col-md-3 col-lg-2">
      <div class="card meja-card text-center h-100">
        <div class="card-body p-3">
          <strong><?= e($m['nomor_meja']) ?></strong>
          <div class="small text-muted mb-2"><?= (int)$m['kapasitas'] ?> orang</div>
          <?= badge_meja($m['status_meja']) ?>
        </div>
      </div>
    </div>
    <?php endforeach; ?>
  </div>
  <p class="text-center text-muted mt-4">Tanpa reservasi: datang langsung dan check-in di kasir.</p>
</div>
<?php require 'footer.php'; ?>
