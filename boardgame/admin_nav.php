<?php // menu halaman Admin; set $navAktif sebelum include ?>
<ul class="nav nav-tabs mb-3">
  <?php foreach (['reservasi' => ['admin.php?tab=reservasi', 'Reservasi & Meja'], 'review' => ['admin.php?tab=review', 'Review Pelanggan'],
                  'laporan' => ['admin_laporan.php', 'Laporan'], 'master' => ['admin_master.php', 'Data Master']] as $k => $v): ?>
    <li class="nav-item"><a class="nav-link <?= ($navAktif ?? '') === $k ? 'active' : '' ?>" href="<?= $v[0] ?>"><?= $v[1] ?></a></li>
  <?php endforeach; ?>
</ul>
