<?php
require_once __DIR__ . '/koneksi.php';
if (isset($_GET['logout'])) { unset($_SESSION['staff']); header('Location: login.php'); exit; }
if (staff()) { header('Location: ' . halaman_peran(staff()['jabatan'])); exit; }

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $p = row("SELECT id_petugas, nama_petugas, jabatan FROM petugas WHERE id_petugas=?", [$_POST['id_petugas'] ?? '']);
    if ($p && hash_equals(PASS_PETUGAS, $_POST['pass'] ?? '')) {
        $_SESSION['staff'] = ['id' => $p['id_petugas'], 'nama' => $p['nama_petugas'], 'jabatan' => $p['jabatan']];
        header('Location: ' . halaman_peran($p['jabatan'])); exit;
    }
    flash('danger', 'Petugas atau password salah.');
    header('Location: login.php'); exit;
}
$petugas = rows("SELECT id_petugas, nama_petugas, jabatan FROM petugas ORDER BY FIELD(jabatan,'Admin','Kasir','Penjaga','Game Master'), nama_petugas");

$judul = 'Login Petugas'; $aktif = 'admin';
require 'header.php';
?>
<div class="container py-5"><div class="row justify-content-center"><div class="col-md-4">
  <h3 class="text-center mb-3">Login Petugas</h3>
  <form method="post" class="card card-body shadow-sm">
    <label class="form-label">Petugas</label>
    <select name="id_petugas" class="form-select mb-3" required>
      <option value="">- pilih -</option>
      <?php foreach ($petugas as $p): ?><option value="<?= e($p['id_petugas']) ?>"><?= e($p['nama_petugas']) ?> (<?= e($p['jabatan']) ?>)</option><?php endforeach; ?>
    </select>
    <label class="form-label">Password</label>
    <input type="password" name="pass" class="form-control mb-3" required>
    <button class="btn btn-dark">Masuk</button>
  </form>
</div></div></div>
<?php require 'footer.php'; ?>
