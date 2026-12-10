<?php
/* PENJAGA: pemeriksaan setelah sesi + laporan kehilangan/kerusakan (proses 4 dan 6 di laporan) */
require_once __DIR__ . '/koneksi.php';
$me = butuh('Penjaga');

function set_kendala($eks, $jenis) {   // eksemplar rusak/hilang -> tidak tersedia
    run("UPDATE eksemplar_board_games SET kondisi=?, status_eksemplar='Tidak Tersedia' WHERE id_eksemplar=?", [$jenis, $eks]);
}

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $aksi = $_POST['aksi'] ?? ''; $now = date('Y-m-d H:i:s');
    $conn->begin_transaction();
    try {
        if ($aksi === 'periksa') {          // hasil pemeriksaan eksemplar milik 1 sesi
            $id = $_POST['id_sewa'] ?? '';
            $list = rows("SELECT e.id_eksemplar FROM detail_pakai d JOIN eksemplar_board_games e ON e.id_eksemplar=d.id_eksemplar
                          WHERE d.id_sewa=? AND e.status_eksemplar='Dipakai'", [$id]);
            foreach ($list as $x) {
                $k = $_POST['kondisi'][$x['id_eksemplar']] ?? 'Baik';
                if (!in_array($k, ['Baik', 'Rusak', 'Hilang'])) throw new Exception('Kondisi tidak valid.');
                if ($k === 'Baik') {
                    run("UPDATE eksemplar_board_games SET kondisi='Baik', status_eksemplar='Tersedia' WHERE id_eksemplar=?", [$x['id_eksemplar']]);
                } else {
                    set_kendala($x['id_eksemplar'], $k);
                    run("INSERT INTO laporan_kendala (id_laporan,id_petugas,id_sewa,id_eksemplar,jenis_kendala,keterangan,tanggal_lapor) VALUES (?,?,?,?,?,?,?)",
                        [next_id('LK', 'laporan_kendala', 'id_laporan', 4), $me['id'], $id, $x['id_eksemplar'], $k, trim($_POST['ket'][$x['id_eksemplar']] ?? '') ?: ('Ditemukan ' . strtolower($k) . ' saat pemeriksaan'), $now]);
                }
            }
            flash('success', 'Hasil pemeriksaan disimpan. Beritahu Kasir/Admin bahwa meja siap dirapikan.');
        } elseif ($aksi === 'lapor') {      // laporan dari pelanggan
            $jenis = $_POST['jenis'] ?? '';
            if (!in_array($jenis, ['Hilang', 'Rusak'])) throw new Exception('Jenis kendala tidak valid.');
            if (trim($_POST['keterangan'] ?? '') === '') throw new Exception('Keterangan wajib diisi.');
            $eks = ($_POST['id_eksemplar'] ?? '') ?: null;
            run("INSERT INTO laporan_kendala (id_laporan,id_petugas,id_sewa,id_eksemplar,jenis_kendala,keterangan,tanggal_lapor) VALUES (?,?,?,?,?,?,?)",
                [next_id('LK', 'laporan_kendala', 'id_laporan', 4), $me['id'], ($_POST['id_sewa'] ?? '') ?: null, $eks, $jenis, trim($_POST['keterangan']), $now]);
            if ($eks) set_kendala($eks, $jenis);
            flash('success', 'Laporan kendala dicatat.');
        } else throw new Exception('Aksi tidak dikenal.');
        $conn->commit();
    } catch (Throwable $x) { $conn->rollback(); flash('danger', 'Gagal: ' . $x->getMessage()); }
    header('Location: penjaga.php'); exit;
}

// sesi terakhir tiap meja yang statusnya "Perlu Dirapikan"
$cek = rows("SELECT s.id_sewa, m.nomor_meja, p.nama_pelanggan AS nama, s.waktu_check_out
             FROM record_sewa s JOIN meja m ON m.id_meja=s.id_meja JOIN pelanggan p ON p.id_pelanggan=s.id_pelanggan
             WHERE s.status_sewa='Selesai' AND m.status_meja='Perlu Dirapikan'
               AND s.waktu_check_out=(SELECT MAX(x.waktu_check_out) FROM record_sewa x WHERE x.id_meja=s.id_meja AND x.status_sewa='Selesai')
             ORDER BY s.waktu_check_out");
$ekDipakai = [];
foreach (rows("SELECT d.id_sewa, e.id_eksemplar, b.judul FROM detail_pakai d JOIN eksemplar_board_games e ON e.id_eksemplar=d.id_eksemplar
               JOIN board_games b ON b.id_board_game=e.id_board_game WHERE e.status_eksemplar='Dipakai'") as $r) $ekDipakai[$r['id_sewa']][] = $r;
$sewaList = rows("SELECT s.id_sewa, p.nama_pelanggan AS nama FROM record_sewa s JOIN pelanggan p ON p.id_pelanggan=s.id_pelanggan ORDER BY s.waktu_mulai_rencana DESC LIMIT 50");
$eksAll   = rows("SELECT e.id_eksemplar, b.judul, e.kondisi FROM eksemplar_board_games e JOIN board_games b ON b.id_board_game=e.id_board_game ORDER BY b.judul, e.id_eksemplar");
$lap = rows("SELECT l.*, pt.nama_petugas AS pelapor FROM laporan_kendala l JOIN petugas pt ON pt.id_petugas=l.id_petugas ORDER BY l.tanggal_lapor DESC LIMIT 10");

$judul = 'Penjaga'; $aktif = 'admin';
require 'header.php';
?>
<div class="container-fluid px-4 py-4">
  <h3 class="mb-4">Penjaga</h3>
  <div class="row g-4">
    <div class="col-lg-7">
      <h5>1. Pemeriksaan setelah sesi (check-out)</h5>
      <p class="small text-muted">Periksa meja dan kelengkapan board game, lalu laporkan hasilnya ke Kasir. Setelah itu Admin menandai meja tersedia.</p>
      <?php if (!$cek): ?><p class="text-muted">Tidak ada meja yang menunggu pemeriksaan.</p><?php endif; ?>
      <?php foreach ($cek as $c): ?>
      <div class="card mb-2"><div class="card-body py-2">
        <strong><?= e($c['nomor_meja']) ?></strong> <small class="text-muted">&bull; <?= e($c['id_sewa']) ?> &bull; <?= e($c['nama']) ?> &bull; check-out <?= date('H:i', strtotime($c['waktu_check_out'])) ?></small>
        <?php if (empty($ekDipakai[$c['id_sewa']])): ?>
          <p class="small mb-0 mt-1">Tidak ada board game yang perlu diperiksa. Periksa meja lalu lapor ke Kasir/Admin.</p>
        <?php else: ?>
        <form method="post" class="mt-2"><input type="hidden" name="aksi" value="periksa"><input type="hidden" name="id_sewa" value="<?= e($c['id_sewa']) ?>">
          <?php foreach ($ekDipakai[$c['id_sewa']] as $x): ?>
            <div class="d-flex gap-2 mb-1 align-items-center">
              <span class="small" style="width:170px"><?= e($x['judul']) ?> <span class="text-muted">(<?= e($x['id_eksemplar']) ?>)</span></span>
              <select name="kondisi[<?= e($x['id_eksemplar']) ?>]" class="form-select form-select-sm" style="width:100px"><option>Baik</option><option>Rusak</option><option>Hilang</option></select>
              <input name="ket[<?= e($x['id_eksemplar']) ?>]" class="form-control form-control-sm" placeholder="keterangan (jika rusak/hilang)">
            </div>
          <?php endforeach; ?>
          <button class="btn btn-sm btn-dark mt-1">Simpan hasil pemeriksaan</button>
        </form>
        <?php endif; ?>
      </div></div>
      <?php endforeach; ?>

      <h5 class="mt-4">Laporan terbaru</h5>
      <div class="table-responsive"><table class="table table-bordered table-sm bg-white" style="font-size:.9rem">
        <thead class="table-light"><tr><th>ID</th><th>Waktu</th><th>Jenis</th><th>Eksemplar</th><th>Pelapor</th><th>Keterangan</th></tr></thead><tbody>
        <?php foreach ($lap as $l): ?><tr><td><?= e($l['id_laporan']) ?></td><td><?= date('d/m H:i', strtotime($l['tanggal_lapor'])) ?></td><td><?= e($l['jenis_kendala']) ?></td>
          <td><?= e($l['id_eksemplar'] ?: '-') ?></td><td><?= e($l['pelapor']) ?></td><td><?= e($l['keterangan']) ?></td></tr><?php endforeach; ?>
        <?php if (!$lap): ?><tr><td colspan="6" class="text-center text-muted">Belum ada laporan.</td></tr><?php endif; ?></tbody></table></div>
    </div>

    <div class="col-lg-5"><div class="card shadow-sm"><div class="card-body">
      <h5>2. Laporan kehilangan / kerusakan dari pelanggan</h5>
      <form method="post" class="row g-2"><input type="hidden" name="aksi" value="lapor">
        <div class="col-6"><label class="form-label small">Jenis</label><select name="jenis" class="form-select form-select-sm"><option>Rusak</option><option>Hilang</option></select></div>
        <div class="col-6"><label class="form-label small">Transaksi (opsional)</label><select name="id_sewa" class="form-select form-select-sm"><option value="">-</option>
          <?php foreach ($sewaList as $x): ?><option value="<?= e($x['id_sewa']) ?>"><?= e($x['id_sewa']) ?> - <?= e($x['nama']) ?></option><?php endforeach; ?></select></div>
        <div class="col-12"><label class="form-label small">Eksemplar board game (opsional)</label><select name="id_eksemplar" class="form-select form-select-sm"><option value="">-</option>
          <?php foreach ($eksAll as $x): ?><option value="<?= e($x['id_eksemplar']) ?>"><?= e($x['judul']) ?> (<?= e($x['id_eksemplar']) ?>, <?= e($x['kondisi']) ?>)</option><?php endforeach; ?></select></div>
        <div class="col-12"><label class="form-label small">Keterangan</label><textarea name="keterangan" class="form-control form-control-sm" rows="3" maxlength="500" required></textarea></div>
        <div class="col-12 d-grid"><button class="btn btn-sm btn-dark">Simpan Laporan</button></div>
      </form></div></div></div>
  </div>
</div>
<?php require 'footer.php'; ?>
