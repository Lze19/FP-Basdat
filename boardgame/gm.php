<?php
/* GAME MASTER: pendampingan & pencatatan board game yang dimainkan (proses 3 di laporan) */
require_once __DIR__ . '/koneksi.php';
$me = butuh('Game Master');

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $conn->begin_transaction();
    try {
        $s  = row("SELECT * FROM record_sewa WHERE id_sewa=?", [$_POST['id_sewa'] ?? '']);
        $ek = row("SELECT * FROM eksemplar_board_games WHERE id_eksemplar=?", [$_POST['id_eksemplar'] ?? '']);
        if (!$s || $s['status_sewa'] !== 'Berlangsung') throw new Exception('Sesi tidak berlangsung.');
        if ($s['id_game_master'] && $s['id_game_master'] !== $me['id']) throw new Exception('Sesi ini didampingi Game Master lain.');
        if (!$ek || $ek['kondisi'] !== 'Baik' || $ek['status_eksemplar'] !== 'Tersedia') throw new Exception('Eksemplar tidak tersedia.');
        run("INSERT INTO detail_pakai (id_sewa,id_eksemplar) VALUES (?,?)", [$s['id_sewa'], $ek['id_eksemplar']]);
        run("UPDATE eksemplar_board_games SET status_eksemplar='Dipakai' WHERE id_eksemplar=?", [$ek['id_eksemplar']]);
        run("UPDATE record_sewa SET id_game_master=? WHERE id_sewa=?", [$me['id'], $s['id_sewa']]);
        $conn->commit();
        flash('success', 'Board game dicatat untuk ' . $s['id_sewa'] . '.');
    } catch (Throwable $x) { $conn->rollback(); flash('danger', 'Gagal: ' . $x->getMessage()); }
    header('Location: gm.php'); exit;
}

$sesi = rows("SELECT s.id_sewa, s.id_game_master, p.nama_pelanggan AS nama, m.nomor_meja, m.kapasitas, s.waktu_check_in
              FROM record_sewa s JOIN pelanggan p ON p.id_pelanggan=s.id_pelanggan JOIN meja m ON m.id_meja=s.id_meja
              WHERE s.status_sewa='Berlangsung' AND (s.id_game_master=? OR s.id_game_master IS NULL) ORDER BY s.waktu_check_in", [$me['id']]);
$free = rows("SELECT e.id_eksemplar, b.judul, b.min_pemain, b.max_pemain FROM eksemplar_board_games e
              JOIN board_games b ON b.id_board_game=e.id_board_game
              WHERE e.status_eksemplar='Tersedia' AND e.kondisi='Baik' ORDER BY b.judul, e.id_eksemplar");
$pakai = [];
foreach (rows("SELECT d.id_sewa, b.judul FROM detail_pakai d JOIN eksemplar_board_games e ON e.id_eksemplar=d.id_eksemplar
               JOIN board_games b ON b.id_board_game=e.id_board_game") as $r) $pakai[$r['id_sewa']][] = $r['judul'];

$judul = 'Game Master'; $aktif = 'admin';
require 'header.php';
?>
<div class="container py-4">
  <h3 class="mb-1">Game Master</h3>
  <p class="text-muted">Dampingi pelanggan, jelaskan aturan, lalu catat board game yang dimainkan. Pelanggan boleh berganti game: catat lagi game barunya.</p>
  <?php if (!$sesi): ?><p class="text-center text-muted py-4">Belum ada sesi berlangsung.</p><?php endif; ?>
  <div class="row g-3">
  <?php foreach ($sesi as $s): ?>
    <div class="col-lg-6"><div class="card shadow-sm h-100"><div class="card-body">
      <div class="d-flex justify-content-between"><strong><?= e($s['nomor_meja']) ?></strong><small class="text-muted"><?= e($s['id_sewa']) ?> &bull; check-in <?= date('H:i', strtotime($s['waktu_check_in'])) ?></small></div>
      <p class="mb-1"><?= e($s['nama']) ?> (maks <?= (int)$s['kapasitas'] ?> orang)
        <?= $s['id_game_master'] ? '<span class="badge text-bg-success">Anda mendampingi</span>' : '<span class="badge text-bg-secondary">Belum ada GM</span>' ?></p>
      <p class="small mb-2">Game dimainkan: <?= isset($pakai[$s['id_sewa']]) ? e(implode(', ', $pakai[$s['id_sewa']])) : '<span class="text-muted">belum ada</span>' ?></p>
      <form method="post" class="d-flex gap-2"><input type="hidden" name="id_sewa" value="<?= e($s['id_sewa']) ?>">
        <select name="id_eksemplar" class="form-select form-select-sm" required><option value="">+ pilih board game</option>
          <?php foreach ($free as $x): ?><option value="<?= e($x['id_eksemplar']) ?>"><?= e($x['judul']) ?> (<?= (int)$x['min_pemain'] ?>-<?= (int)$x['max_pemain'] ?> pemain, <?= e($x['id_eksemplar']) ?>)</option><?php endforeach; ?></select>
        <button class="btn btn-sm btn-dark">Catat</button></form>
    </div></div></div>
  <?php endforeach; ?>
  </div>
</div>
<?php require 'footer.php'; ?>
