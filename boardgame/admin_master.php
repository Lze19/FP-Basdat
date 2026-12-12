<?php
require_once __DIR__ . '/koneksi.php';
$me = butuh('Admin');
$bagian = in_array($_GET['bagian'] ?? '', ['tarif', 'meja', 'game', 'petugas', 'pelanggan']) ? $_GET['bagian'] : 'tarif';

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $aksi = $_POST['aksi'] ?? '';
    try {
        switch ($aksi) {
        case 'tarif_update':
            $h = (float)($_POST['harga'] ?? 0);
            if ($h <= 0) throw new Exception('Harga harus lebih dari 0.');
            run("UPDATE tarif SET harga=? WHERE id_tarif=?", [$h, $_POST['id_tarif'] ?? '']);
            flash('success', 'Tarif diperbarui.'); break;

        case 'meja_tambah':
            $no = trim($_POST['nomor_meja'] ?? ''); $kap = (int)($_POST['kapasitas'] ?? 0);
            if ($no === '' || $kap < 1 || $kap > 50) throw new Exception('Nomor meja wajib diisi, kapasitas 1-50.');
            if (!in_array($_POST['tipe_meja'] ?? '', ['Umum', 'VIP'])) throw new Exception('Tipe meja harus Umum atau VIP.');
            run("INSERT INTO meja (id_meja,tipe_meja,nomor_meja,kapasitas) VALUES (?,?,?,?)",
                [next_id('M', 'meja', 'id_meja', 2), $_POST['tipe_meja'] ?? '', $no, $kap]);
            flash('success', 'Meja ditambahkan.'); break;

        case 'meja_update':
            $kap = (int)($_POST['kapasitas'] ?? 0);
            if ($kap < 1 || $kap > 50) throw new Exception('Kapasitas 1-50.');
            run("UPDATE meja SET kapasitas=? WHERE id_meja=?", [$kap, $_POST['id_meja'] ?? '']);
            flash('success', 'Meja diperbarui.'); break;

        case 'meja_hapus':
            run("DELETE FROM meja WHERE id_meja=?", [$_POST['id_meja'] ?? '']);
            flash('success', 'Meja dihapus.'); break;

        case 'game_tambah':
            $j = trim($_POST['judul'] ?? ''); $k = trim($_POST['kategori'] ?? '');
            $mn = (int)($_POST['min_pemain'] ?? 0); $mx = (int)($_POST['max_pemain'] ?? 0);
            if ($j === '' || $k === '' || $mn < 1 || $mx < $mn || $mx > 100) throw new Exception('Data game tidak valid (min >= 1, max >= min).');
            $id = next_id('BG', 'board_games', 'id_board_game', 2);
            run("INSERT INTO board_games (id_board_game,judul,kategori,min_pemain,max_pemain) VALUES (?,?,?,?,?)", [$id, $j, $k, $mn, $mx]);
            run("INSERT INTO eksemplar_board_games (id_eksemplar,id_board_game) VALUES (?,?)", [$id . '-01', $id]);
            flash('success', "Game $id ditambahkan beserta 1 eksemplar."); break;

        case 'game_hapus':
            run("DELETE FROM board_games WHERE id_board_game=?", [$_POST['id_board_game'] ?? '']);
            flash('success', 'Game dihapus.'); break;

        case 'eksemplar_tambah':
            $g = $_POST['id_board_game'] ?? '';
            $n = row("SELECT IFNULL(MAX(CAST(SUBSTRING(id_eksemplar, LENGTH(id_board_game)+2) AS UNSIGNED)),0)+1 AS n
                      FROM eksemplar_board_games WHERE id_board_game=?", [$g])['n'];
            run("INSERT INTO eksemplar_board_games (id_eksemplar,id_board_game) VALUES (?,?)", [$g . '-' . str_pad($n, 2, '0', STR_PAD_LEFT), $g]);
            flash('success', 'Eksemplar ditambahkan.'); break;

        case 'eksemplar_kondisi':
            $kond = $_POST['kondisi'] ?? '';
            if (!in_array($kond, ['Baik', 'Rusak', 'Hilang'])) throw new Exception('Kondisi tidak valid.');
            $id = $_POST['id_eksemplar'] ?? '';
            if ($kond === 'Baik') run("UPDATE eksemplar_board_games SET kondisi='Baik', status_eksemplar=IF(status_eksemplar='Tidak Tersedia','Tersedia',status_eksemplar) WHERE id_eksemplar=?", [$id]);
            else run("UPDATE eksemplar_board_games SET kondisi=?, status_eksemplar='Tidak Tersedia' WHERE id_eksemplar=?", [$kond, $id]);
            flash('success', 'Kondisi eksemplar diperbarui.'); break;

        case 'eksemplar_hapus':
            run("DELETE FROM eksemplar_board_games WHERE id_eksemplar=?", [$_POST['id_eksemplar'] ?? '']);
            flash('success', 'Eksemplar dihapus.'); break;

        case 'petugas_tambah':
        case 'petugas_update':
            $nama = trim($_POST['nama'] ?? ''); $jab = $_POST['jabatan'] ?? ''; $telp = preg_replace('/\D/', '', $_POST['no_telp'] ?? '');
            if ($nama === '' || !in_array($jab, ['Penjaga', 'Admin', 'Kasir', 'Game Master'])) throw new Exception('Nama dan jabatan wajib diisi.');
            if (strlen($telp) < 9 || strlen($telp) > 15) throw new Exception('No. telepon harus 9-15 digit.');
            if ($aksi === 'petugas_tambah') {
                $id = next_id($jab === 'Game Master' ? 'G' : 'P', 'petugas', 'id_petugas', 2);
                run("INSERT INTO petugas (id_petugas,nama_petugas,jabatan,no_telp_petugas) VALUES (?,?,?,?)", [$id, $nama, $jab, $telp]);
                flash('success', "Karyawan $id ditambahkan.");
            } else {
                $lama = row("SELECT jabatan FROM petugas WHERE id_petugas=?", [$_POST['id_petugas'] ?? '']);
                if ($lama && $lama['jabatan'] === 'Kasir' && $jab !== 'Kasir' && row("SELECT COUNT(*) AS c FROM petugas WHERE jabatan='Kasir'")['c'] < 2)
                    throw new Exception('Harus ada minimal 1 Kasir.');
                run("UPDATE petugas SET nama_petugas=?, jabatan=?, no_telp_petugas=? WHERE id_petugas=?", [$nama, $jab, $telp, $_POST['id_petugas'] ?? '']);
                flash('success', 'Data karyawan diperbarui.');
            }
            break;

        case 'petugas_hapus':
            $lama = row("SELECT jabatan FROM petugas WHERE id_petugas=?", [$_POST['id_petugas'] ?? '']);
            if ($lama && $lama['jabatan'] === 'Kasir' && row("SELECT COUNT(*) AS c FROM petugas WHERE jabatan='Kasir'")['c'] < 2)
                throw new Exception('Harus ada minimal 1 Kasir.');
            run("DELETE FROM petugas WHERE id_petugas=?", [$_POST['id_petugas'] ?? '']);
            flash('success', 'Karyawan dihapus.'); break;

        case 'tarif_tambah':
            $h = (float)($_POST['harga'] ?? 0);
            if ($h <= 0) throw new Exception('Harga harus lebih dari 0.');
            run("INSERT INTO tarif (id_tarif,tipe_tarif,jenis_hari,jenis_tarif,harga) VALUES (?,?,?,?,?)",
                [next_id('T', 'tarif', 'id_tarif', 2), $_POST['tipe_tarif'] ?? '', $_POST['jenis_hari'] ?? '', $_POST['jenis_tarif'] ?? '', $h]);
            flash('success', 'Tarif ditambahkan.'); break;

        case 'tarif_hapus':
            run("DELETE FROM tarif WHERE id_tarif=?", [$_POST['id_tarif'] ?? '']);
            flash('success', 'Tarif dihapus.'); break;

        case 'pelanggan_tambah':
        case 'pelanggan_update':
            $nama = trim($_POST['nama'] ?? ''); $telp = preg_replace('/\D/', '', $_POST['no_telp'] ?? '');
            if ($nama === '' || strlen($telp) < 9 || strlen($telp) > 15) throw new Exception('Nama wajib diisi, no. telepon 9-15 digit.');
            if ($aksi === 'pelanggan_tambah') {
                run("INSERT INTO pelanggan (id_pelanggan,nama_pelanggan,no_telp_pelanggan) VALUES (?,?,?)", [next_id('PL', 'pelanggan', 'id_pelanggan', 4), $nama, $telp]);
                flash('success', 'Pelanggan ditambahkan.');
            } else {
                run("UPDATE pelanggan SET nama_pelanggan=?, no_telp_pelanggan=? WHERE id_pelanggan=?", [$nama, $telp, $_POST['id_pelanggan'] ?? '']);
                flash('success', 'Data pelanggan diperbarui.');
            }
            break;

        case 'pelanggan_hapus':
            run("DELETE FROM pelanggan WHERE id_pelanggan=?", [$_POST['id_pelanggan'] ?? '']);
            flash('success', 'Pelanggan dihapus.'); break;

        default: throw new Exception('Aksi tidak dikenal.');
        }
    } catch (mysqli_sql_exception $x) {
        $dup = $x->getCode() == 1062; $fk = in_array($x->getCode(), [1451, 1452]);
        flash('danger', $fk ? 'Tidak bisa diproses: data masih dipakai/terkait data lain.' : ($dup ? 'Data duplikat (nomor meja / judul / no. telepon / kombinasi tarif sudah ada).' : 'Gagal: ' . $x->getMessage()));
    } catch (Throwable $x) {
        flash('danger', 'Gagal: ' . $x->getMessage());
    }
    header('Location: admin_master.php?bagian=' . $bagian); exit;
}

$judul = 'Kelola Data'; $aktif = 'admin';
require 'header.php';
?>
<div class="container-fluid px-4 py-4">
  <h3 class="mb-3">Admin</h3>
  <?php $navAktif = 'master'; include 'admin_nav.php'; ?>
  <div class="btn-group mb-3">
    <?php foreach (['tarif' => 'Tarif', 'meja' => 'Meja', 'game' => 'Board Game', 'petugas' => 'Karyawan', 'pelanggan' => 'Pelanggan'] as $k => $l): ?>
      <a class="btn btn-sm btn-<?= $bagian === $k ? 'dark' : 'outline-dark' ?>" href="?bagian=<?= $k ?>"><?= $l ?></a>
    <?php endforeach; ?>
  </div>

<?php if ($bagian === 'tarif'):
  $tarif = rows("SELECT t.*, t.tipe_tarif AS nama_tipe FROM tarif t ORDER BY t.tipe_tarif, t.jenis_hari DESC, t.jenis_tarif"); ?>
  <div class="table-responsive" style="max-width:720px"><table class="table table-bordered table-sm bg-white align-middle">
    <thead class="table-light"><tr><th>Tipe</th><th>Hari</th><th>Jenis</th><th colspan="2">Harga (Rp)</th><th></th></tr></thead>
    <tbody>
    <?php foreach ($tarif as $t): ?>
      <tr>
        <td><?= e($t['nama_tipe']) ?></td><td><?= e($t['jenis_hari']) ?></td><td><?= e($t['jenis_tarif']) ?></td>
        <td colspan="2"><form method="post" class="d-flex gap-1">
          <input type="hidden" name="aksi" value="tarif_update"><input type="hidden" name="id_tarif" value="<?= e($t['id_tarif']) ?>">
          <input type="number" name="harga" class="form-control form-control-sm" min="1000" step="500" value="<?= (int)$t['harga'] ?>" required>
          <button class="btn btn-sm btn-dark">Simpan</button></form></td>
        <td><form method="post" onsubmit="return confirm('Hapus tarif ini?')"><input type="hidden" name="aksi" value="tarif_hapus"><input type="hidden" name="id_tarif" value="<?= e($t['id_tarif']) ?>">
          <button class="btn btn-sm btn-outline-danger"><i class="bi bi-trash"></i></button></form></td>
      </tr>
    <?php endforeach; ?>
    </tbody>
  </table></div>
  <div class="card shadow-sm mb-3" style="max-width:720px"><div class="card-body">
    <h6>Tambah Tarif</h6>
    <form method="post" class="row g-2"><input type="hidden" name="aksi" value="tarif_tambah">
      <div class="col-md-3"><select name="tipe_tarif" class="form-select form-select-sm"><option>Umum</option><option>VIP</option></select></div>
      <div class="col-md-3"><select name="jenis_hari" class="form-select form-select-sm"><option>Weekday</option><option>Weekend</option></select></div>
      <div class="col-md-3"><select name="jenis_tarif" class="form-select form-select-sm"><option>Quickplay</option><option>Extend</option></select></div>
      <div class="col-md-3 d-flex gap-1"><input type="number" name="harga" class="form-control form-control-sm" min="1000" step="500" placeholder="Harga" required><button class="btn btn-sm btn-dark">Tambah</button></div>
    </form></div></div>
  <p class="text-muted small">Perubahan tarif hanya berlaku untuk transaksi baru; total transaksi lama memakai tarif yang tersimpan.</p>

<?php elseif ($bagian === 'meja'):
  $meja = rows("SELECT m.*, m.tipe_meja AS nama_tipe FROM meja m ORDER BY m.id_meja");
  $tipe = [['nama_tipe' => 'Umum'], ['nama_tipe' => 'VIP']]; ?>
  <div class="row g-4">
    <div class="col-lg-7"><div class="table-responsive"><table class="table table-bordered table-sm bg-white align-middle">
      <thead class="table-light"><tr><th>ID</th><th>Nomor</th><th>Tipe</th><th>Status</th><th>Kapasitas</th><th></th></tr></thead>
      <tbody>
      <?php foreach ($meja as $m): ?>
        <tr><td><?= e($m['id_meja']) ?></td><td><?= e($m['nomor_meja']) ?></td><td><?= e($m['nama_tipe']) ?></td><td><?= badge_meja($m['status_meja']) ?></td>
          <td><form method="post" class="d-flex gap-1"><input type="hidden" name="aksi" value="meja_update"><input type="hidden" name="id_meja" value="<?= e($m['id_meja']) ?>">
            <input type="number" name="kapasitas" min="1" max="50" class="form-control form-control-sm" style="width:80px" value="<?= (int)$m['kapasitas'] ?>">
            <button class="btn btn-sm btn-dark">Simpan</button></form></td>
          <td><form method="post" onsubmit="return confirm('Hapus meja ini?')"><input type="hidden" name="aksi" value="meja_hapus"><input type="hidden" name="id_meja" value="<?= e($m['id_meja']) ?>">
            <button class="btn btn-sm btn-outline-danger"><i class="bi bi-trash"></i></button></form></td></tr>
      <?php endforeach; ?>
      </tbody></table></div></div>
    <div class="col-lg-4"><div class="card shadow-sm"><div class="card-body">
      <h5>Tambah Meja</h5>
      <form method="post" class="row g-3"><input type="hidden" name="aksi" value="meja_tambah">
        <div class="col-12"><label class="form-label">Tipe</label><select name="tipe_meja" class="form-select">
          <?php foreach ($tipe as $t): ?><option><?= e($t['nama_tipe']) ?></option><?php endforeach; ?></select></div>
        <div class="col-7"><label class="form-label">Nomor meja</label><input name="nomor_meja" class="form-control" placeholder="Umum 10" required></div>
        <div class="col-5"><label class="form-label">Kapasitas</label><input type="number" name="kapasitas" class="form-control" min="1" max="50" value="4" required></div>
        <div class="col-12 d-grid"><button class="btn btn-dark">Tambah</button></div>
      </form></div></div></div>
  </div>

<?php elseif ($bagian === 'petugas'):
  $pt = rows("SELECT id_petugas, nama_petugas AS nama, jabatan, no_telp_petugas AS no_telp FROM petugas ORDER BY FIELD(jabatan,'Admin','Kasir','Penjaga','Game Master'), id_petugas");
  $jabs = ['Penjaga', 'Admin', 'Kasir', 'Game Master']; ?>
  <div class="row g-4">
    <div class="col-lg-8">
      <?php foreach ($pt as $p): ?>
      <div class="d-flex gap-2 align-items-center mb-2">
        <form method="post" class="d-flex gap-2 flex-grow-1 align-items-center">
          <input type="hidden" name="aksi" value="petugas_update"><input type="hidden" name="id_petugas" value="<?= e($p['id_petugas']) ?>">
          <span class="small text-muted" style="width:40px"><?= e($p['id_petugas']) ?></span>
          <input name="nama" class="form-control form-control-sm" value="<?= e($p['nama']) ?>" maxlength="100" required>
          <select name="jabatan" class="form-select form-select-sm" style="width:130px">
            <?php foreach ($jabs as $j): ?><option <?= $p['jabatan'] === $j ? 'selected' : '' ?>><?= $j ?></option><?php endforeach; ?></select>
          <input name="no_telp" class="form-control form-control-sm" style="width:150px" value="<?= e($p['no_telp']) ?>" maxlength="15" required>
          <button class="btn btn-sm btn-dark">Simpan</button>
        </form>
        <form method="post" onsubmit="return confirm('Hapus karyawan ini?')"><input type="hidden" name="aksi" value="petugas_hapus"><input type="hidden" name="id_petugas" value="<?= e($p['id_petugas']) ?>">
          <button class="btn btn-sm btn-outline-danger"><i class="bi bi-trash"></i></button></form>
      </div>
      <?php endforeach; ?>
    </div>
    <div class="col-lg-4"><div class="card shadow-sm"><div class="card-body">
      <h5>Tambah Karyawan</h5>
      <form method="post" class="row g-3"><input type="hidden" name="aksi" value="petugas_tambah">
        <div class="col-12"><label class="form-label">Nama</label><input name="nama" class="form-control" required maxlength="100"></div>
        <div class="col-6"><label class="form-label">Jabatan</label><select name="jabatan" class="form-select"><?php foreach ($jabs as $j): ?><option><?= $j ?></option><?php endforeach; ?></select></div>
        <div class="col-6"><label class="form-label">No. Telepon</label><input name="no_telp" class="form-control" required maxlength="15"></div>
        <div class="col-12 d-grid"><button class="btn btn-dark">Tambah</button></div>
      </form></div></div></div>
  </div>

<?php elseif ($bagian === 'pelanggan'):
  $q = trim($_GET['q'] ?? '');
  $pl = rows("SELECT p.id_pelanggan, p.nama_pelanggan AS nama, p.no_telp_pelanggan AS no_telp, COUNT(s.id_sewa) AS jml
              FROM pelanggan p LEFT JOIN record_sewa s ON s.id_pelanggan=p.id_pelanggan
              WHERE p.nama_pelanggan LIKE ? OR p.no_telp_pelanggan LIKE ?
              GROUP BY p.id_pelanggan, p.nama_pelanggan, p.no_telp_pelanggan ORDER BY p.id_pelanggan", ["%$q%", "%$q%"]); ?>
  <div class="row g-4">
    <div class="col-lg-8">
      <form method="get" class="d-flex gap-2 mb-3" style="max-width:360px"><input type="hidden" name="bagian" value="pelanggan">
        <input name="q" value="<?= e($q) ?>" class="form-control form-control-sm" placeholder="cari nama / no. telepon"><button class="btn btn-sm btn-outline-dark">Cari</button></form>
      <?php foreach ($pl as $p): ?>
      <div class="d-flex gap-2 align-items-center mb-2">
        <form method="post" class="d-flex gap-2 flex-grow-1 align-items-center">
          <input type="hidden" name="aksi" value="pelanggan_update"><input type="hidden" name="id_pelanggan" value="<?= e($p['id_pelanggan']) ?>">
          <span class="small text-muted" style="width:60px"><?= e($p['id_pelanggan']) ?></span>
          <input name="nama" class="form-control form-control-sm" value="<?= e($p['nama']) ?>" maxlength="100" required>
          <input name="no_telp" class="form-control form-control-sm" style="width:150px" value="<?= e($p['no_telp']) ?>" maxlength="15" required>
          <span class="badge text-bg-light"><?= (int)$p['jml'] ?> sewa</span>
          <button class="btn btn-sm btn-dark">Simpan</button>
        </form>
        <form method="post" onsubmit="return confirm('Hapus pelanggan ini?')"><input type="hidden" name="aksi" value="pelanggan_hapus"><input type="hidden" name="id_pelanggan" value="<?= e($p['id_pelanggan']) ?>">
          <button class="btn btn-sm btn-outline-danger"><i class="bi bi-trash"></i></button></form>
      </div>
      <?php endforeach; if (!$pl): ?><p class="text-muted">Tidak ada pelanggan.</p><?php endif; ?>
    </div>
    <div class="col-lg-4"><div class="card shadow-sm"><div class="card-body">
      <h5>Tambah Pelanggan</h5>
      <form method="post" class="row g-3"><input type="hidden" name="aksi" value="pelanggan_tambah">
        <div class="col-12"><label class="form-label">Nama</label><input name="nama" class="form-control" required maxlength="100"></div>
        <div class="col-12"><label class="form-label">No. Telepon</label><input name="no_telp" class="form-control" required maxlength="15"></div>
        <div class="col-12 d-grid"><button class="btn btn-dark">Tambah</button></div>
      </form></div></div></div>
  </div>

<?php else:
  $games = rows("SELECT b.*, (SELECT COUNT(*) FROM eksemplar_board_games e WHERE e.id_board_game=b.id_board_game) AS jml FROM board_games b ORDER BY b.id_board_game");
  $eks = [];
  foreach (rows("SELECT * FROM eksemplar_board_games ORDER BY id_eksemplar") as $x) $eks[$x['id_board_game']][] = $x; ?>
  <div class="row g-4">
    <div class="col-lg-8">
      <?php foreach ($games as $g): ?>
      <div class="card mb-2"><div class="card-body py-2">
        <div class="d-flex justify-content-between align-items-center flex-wrap gap-2">
          <div><strong><?= e($g['judul']) ?></strong> <small class="text-muted">(<?= e($g['id_board_game']) ?> &bull; <?= e($g['kategori']) ?> &bull; <?= (int)$g['min_pemain'] ?>-<?= (int)$g['max_pemain'] ?> pemain)</small></div>
          <div class="d-flex gap-1">
            <form method="post"><input type="hidden" name="aksi" value="eksemplar_tambah"><input type="hidden" name="id_board_game" value="<?= e($g['id_board_game']) ?>"><button class="btn btn-sm btn-outline-dark">+ eksemplar</button></form>
            <form method="post" onsubmit="return confirm('Hapus game ini?')"><input type="hidden" name="aksi" value="game_hapus"><input type="hidden" name="id_board_game" value="<?= e($g['id_board_game']) ?>"><button class="btn btn-sm btn-outline-danger"><i class="bi bi-trash"></i></button></form>
          </div>
        </div>
        <div class="d-flex flex-wrap gap-2 mt-2">
          <?php foreach ($eks[$g['id_board_game']] ?? [] as $x): ?>
            <form method="post" class="border rounded px-2 py-1 small d-flex align-items-center gap-1 bg-light">
              <input type="hidden" name="aksi" value="eksemplar_kondisi"><input type="hidden" name="id_eksemplar" value="<?= e($x['id_eksemplar']) ?>">
              <span><?= e($x['id_eksemplar']) ?></span><span class="text-muted">[<?= e($x['status_eksemplar']) ?>]</span>
              <select name="kondisi" class="form-select form-select-sm" style="width:90px" onchange="this.form.submit()">
                <?php foreach (['Baik', 'Rusak', 'Hilang'] as $k): ?><option <?= $x['kondisi'] === $k ? 'selected' : '' ?>><?= $k ?></option><?php endforeach; ?>
              </select>
              <button class="btn btn-sm btn-outline-danger py-0" name="aksi" value="eksemplar_hapus" onclick="return confirm('Hapus eksemplar?')" title="Hapus"><i class="bi bi-x"></i></button>
            </form>
          <?php endforeach; ?>
        </div>
      </div></div>
      <?php endforeach; ?>
    </div>
    <div class="col-lg-4"><div class="card shadow-sm"><div class="card-body">
      <h5>Tambah Board Game</h5>
      <form method="post" class="row g-3"><input type="hidden" name="aksi" value="game_tambah">
        <div class="col-12"><label class="form-label">Judul</label><input name="judul" class="form-control" required maxlength="100"></div>
        <div class="col-12"><label class="form-label">Kategori</label><input name="kategori" class="form-control" required maxlength="50" placeholder="Strategi / Party / Kartu"></div>
        <div class="col-6"><label class="form-label">Min pemain</label><input type="number" name="min_pemain" class="form-control" min="1" value="2" required></div>
        <div class="col-6"><label class="form-label">Max pemain</label><input type="number" name="max_pemain" class="form-control" min="1" value="4" required></div>
        <div class="col-12 d-grid"><button class="btn btn-dark">Tambah</button></div>
      </form></div></div></div>
  </div>
<?php endif; ?>
</div>
<?php require 'footer.php'; ?>
