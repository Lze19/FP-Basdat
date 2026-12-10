<?php
/* KASIR: check-in, extend, check-out, pembayaran (proses 2, 4, 5 di laporan) */
require_once __DIR__ . '/koneksi.php';
$me = butuh('Kasir');

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $aksi = $_POST['aksi'] ?? ''; $now = date('Y-m-d H:i:s');
    $conn->begin_transaction();
    try {
        $s = row("SELECT s.*, m.tipe_meja FROM record_sewa s JOIN meja m ON m.id_meja=s.id_meja WHERE s.id_sewa=?", [$_POST['id_sewa'] ?? '']);
        switch ($aksi) {
        case 'checkin':   // buka transaksi dari reservasi
            if (!$s || $s['status_sewa'] !== 'Dipesan') throw new Exception('Status bukan Dipesan.');
            $mj = row("SELECT status_meja FROM meja WHERE id_meja=?", [$s['id_meja']]);
            if ($mj['status_meja'] !== 'Tersedia') throw new Exception('Meja belum tersedia (' . $mj['status_meja'] . ').');
            run("UPDATE record_sewa SET status_sewa='Berlangsung', waktu_check_in=?, id_kasir=?, id_game_master=? WHERE id_sewa=?",
                [$now, $me['id'], ($_POST['id_gm'] ?? '') ?: null, $s['id_sewa']]);
            run("UPDATE meja SET status_meja='Digunakan' WHERE id_meja=?", [$s['id_meja']]);
            flash('success', 'Check-in ' . $s['id_sewa'] . ' berhasil.'); break;

        case 'walkin':    // pelanggan datang langsung
            $nama = trim($_POST['nama'] ?? ''); $telp = preg_replace('/\D/', '', $_POST['telp'] ?? '');
            $m = row("SELECT * FROM meja WHERE id_meja=?", [$_POST['id_meja'] ?? '']);
            if ($nama === '' || strlen($telp) < 9 || strlen($telp) > 15) throw new Exception('Nama / no. telepon tidak valid.');
            if (!$m || $m['status_meja'] !== 'Tersedia') throw new Exception('Meja tidak tersedia.');
            $selesai = date('Y-m-d H:i:s', time() + DURASI_QUICKPLAY * 3600);
            if ((int)date('G') < JAM_BUKA || strtotime($selesai) > strtotime(date('Y-m-d') . ' ' . JAM_TUTUP . ':00:00')) throw new Exception('Di luar jam operasional (sesi minimal 2 jam sebelum tutup).');
            if (bentrok($m['id_meja'], $now, $selesai)) throw new Exception('Meja sudah dipesan dalam 2 jam ke depan.');
            $tarif = get_tarif($m['tipe_meja'], date('Y-m-d'), 'Quickplay');
            $ids = next_id('SW', 'record_sewa', 'id_sewa', 6);
            run("INSERT INTO record_sewa (id_sewa,id_pelanggan,id_meja,id_tarif,id_kasir,id_game_master,jenis_sewa,waktu_mulai_rencana,waktu_check_in,status_sewa)
                 VALUES (?,?,?,?,?,?,'Walk-in',?,?,'Berlangsung')",
                [$ids, pelanggan_id($nama, $telp), $m['id_meja'], $tarif['id_tarif'], $me['id'], ($_POST['id_gm'] ?? '') ?: null, $now, $now]);
            run("UPDATE meja SET status_meja='Digunakan' WHERE id_meja=?", [$m['id_meja']]);
            flash('success', 'Walk-in ' . $ids . ' (' . $m['nomor_meja'] . ') dibuka.'); break;

        case 'extend':
            if (!$s || $s['status_sewa'] !== 'Berlangsung') throw new Exception('Sesi tidak berlangsung.');
            $akhir = strtotime($s['waktu_mulai_rencana']) + (DURASI_QUICKPLAY + $s['jumlah_extend']) * 3600;
            $baru = $akhir + 3600;
            if ($baru > strtotime(substr($s['waktu_mulai_rencana'], 0, 10) . ' ' . JAM_TUTUP . ':00:00')) throw new Exception('Extend melewati jam tutup.');
            if (bentrok($s['id_meja'], date('Y-m-d H:i:s', $akhir), date('Y-m-d H:i:s', $baru), $s['id_sewa'])) throw new Exception('Bentrok dengan reservasi berikutnya.');
            run("UPDATE record_sewa SET jumlah_extend=jumlah_extend+1 WHERE id_sewa=?", [$s['id_sewa']]);
            flash('success', 'Extend +1 jam untuk ' . $s['id_sewa'] . '.'); break;

        case 'checkout':  // hitung total, meja menunggu pemeriksaan penjaga
            if (!$s || $s['status_sewa'] !== 'Berlangsung') throw new Exception('Sesi tidak berlangsung.');
            $r = rincian($s);
            $out = date('Y-m-d H:i:s', max(time(), strtotime($s['waktu_check_in']) + 1));
            run("UPDATE record_sewa SET status_sewa='Selesai', waktu_check_out=?, total_harga=? WHERE id_sewa=?", [$out, $r['total'], $s['id_sewa']]);
            run("UPDATE meja SET status_meja='Perlu Dirapikan' WHERE id_meja=?", [$s['id_meja']]);
            flash('success', 'Check-out ' . $s['id_sewa'] . '. Total ' . rp($r['total']) . '. Panggil Penjaga untuk memeriksa meja & board game.'); break;

        case 'bayar':
            if (!$s || $s['status_sewa'] !== 'Selesai' || $s['waktu_bayar'] !== null) throw new Exception('Transaksi tidak bisa dibayar.');
            if (!in_array($_POST['metode'] ?? '', ['Tunai', 'QRIS', 'Transfer', 'Debit'])) throw new Exception('Metode tidak valid.');
            $sisa = max(0, $s['total_harga'] - $s['dp_reservasi']);     // jumlah_bayar = pelunasan (total - DP)
            $jml = (float)($_POST['jumlah'] ?? 0);
            if ($jml < $sisa) throw new Exception('Jumlah bayar kurang dari sisa tagihan ' . rp($sisa) . '.');
            run("UPDATE record_sewa SET metode_pembayaran=?, jumlah_bayar=?, waktu_bayar=? WHERE id_sewa=?", [$_POST['metode'], $jml, $now, $s['id_sewa']]);
            flash('success', 'Pembayaran ' . $s['id_sewa'] . ' dicatat. Nota ada di daftar "Nota terakhir".'); break;

        default: throw new Exception('Aksi tidak dikenal.');
        }
        $conn->commit();
    } catch (Throwable $x) { $conn->rollback(); flash('danger', 'Gagal: ' . $x->getMessage()); }
    header('Location: kasir.php'); exit;
}

$base = "SELECT s.*, p.nama_pelanggan AS nama, p.no_telp_pelanggan AS telp, m.nomor_meja FROM record_sewa s
         JOIN pelanggan p ON p.id_pelanggan=s.id_pelanggan JOIN meja m ON m.id_meja=s.id_meja";
$dipesan  = rows("$base WHERE s.status_sewa='Dipesan' ORDER BY s.waktu_mulai_rencana");
$jalan    = rows("$base WHERE s.status_sewa='Berlangsung' ORDER BY s.waktu_mulai_rencana");
$bayar    = rows("$base WHERE s.status_sewa='Selesai' AND s.waktu_bayar IS NULL ORDER BY s.waktu_check_out");
$lunas    = rows("$base WHERE s.waktu_bayar IS NOT NULL ORDER BY s.waktu_bayar DESC LIMIT 8");
$gms      = rows("SELECT id_petugas, nama_petugas AS nama FROM petugas WHERE jabatan='Game Master' ORDER BY nama_petugas");
$mejaFree = rows("SELECT * FROM meja WHERE status_meja='Tersedia' ORDER BY id_meja");
$gmOpt = function () use ($gms) { $o = '<option value="">GM (opsional)</option>'; foreach ($gms as $g) $o .= '<option value="' . e($g['id_petugas']) . '">' . e($g['nama']) . '</option>'; return $o; };
$akhirDari = fn($s) => strtotime($s['waktu_mulai_rencana']) + (DURASI_QUICKPLAY + $s['jumlah_extend']) * 3600;

$judul = 'Kasir'; $aktif = 'admin';
require 'header.php';
?>
<div class="container-fluid px-4 py-4">
  <h3 class="mb-4">Kasir</h3>

  <h5>1. Check-in reservasi</h5>
  <div class="table-responsive mb-4"><table class="table table-bordered table-sm bg-white align-middle">
    <thead class="table-light"><tr><th>Kode</th><th>Pelanggan</th><th>Meja</th><th>Jadwal</th><th>DP</th><th>Aksi</th></tr></thead><tbody>
    <?php foreach ($dipesan as $s): ?>
      <tr><td><?= e($s['id_sewa']) ?></td><td><?= e($s['nama']) ?><br><small class="text-muted"><?= e($s['telp']) ?></small></td><td><?= e($s['nomor_meja']) ?></td>
        <td><?= date('d/m H:i', strtotime($s['waktu_mulai_rencana'])) ?> - <?= date('H:i', $akhirDari($s)) ?></td><td><?= rp($s['dp_reservasi']) ?></td>
        <td><form method="post" class="d-flex gap-1"><input type="hidden" name="aksi" value="checkin"><input type="hidden" name="id_sewa" value="<?= e($s['id_sewa']) ?>">
          <select name="id_gm" class="form-select form-select-sm" style="width:170px"><?= $gmOpt() ?></select><button class="btn btn-sm btn-success">Check-in</button></form></td></tr>
    <?php endforeach; if (!$dipesan): ?><tr><td colspan="6" class="text-center text-muted">Tidak ada reservasi.</td></tr><?php endif; ?>
    </tbody></table></div>

  <div class="card shadow-sm mb-4" style="max-width:640px"><div class="card-body">
    <h6>Walk-in (datang langsung, Quickplay 2 jam)</h6>
    <form method="post" class="row g-2"><input type="hidden" name="aksi" value="walkin">
      <div class="col-md-4"><input name="nama" class="form-control form-control-sm" placeholder="Nama" required></div>
      <div class="col-md-4"><input name="telp" class="form-control form-control-sm" placeholder="No. telepon" required></div>
      <div class="col-md-4"><select name="id_meja" class="form-select form-select-sm" required><option value="">Meja tersedia</option>
        <?php foreach ($mejaFree as $m): ?><option value="<?= e($m['id_meja']) ?>"><?= e($m['nomor_meja']) ?> (<?= (int)$m['kapasitas'] ?> org)</option><?php endforeach; ?></select></div>
      <div class="col-md-8"><select name="id_gm" class="form-select form-select-sm"><?= $gmOpt() ?></select></div>
      <div class="col-md-4 d-grid"><button class="btn btn-sm btn-dark">Buka Transaksi</button></div>
    </form></div></div>

  <h5>2. Sesi berlangsung</h5>
  <div class="table-responsive mb-4"><table class="table table-bordered table-sm bg-white align-middle">
    <thead class="table-light"><tr><th>Kode</th><th>Pelanggan</th><th>Meja</th><th>Check-in</th><th>Selesai (rencana)</th><th>Aksi</th></tr></thead><tbody>
    <?php foreach ($jalan as $s): ?>
      <tr><td><?= e($s['id_sewa']) ?></td><td><?= e($s['nama']) ?></td><td><?= e($s['nomor_meja']) ?></td>
        <td><?= date('H:i', strtotime($s['waktu_check_in'])) ?></td>
        <td><?= date('H:i', $akhirDari($s)) ?> <?php if ($s['jumlah_extend']): ?><small class="text-muted">(extend <?= (int)$s['jumlah_extend'] ?>)</small><?php endif; ?></td>
        <td class="d-flex gap-1">
          <form method="post"><input type="hidden" name="aksi" value="extend"><input type="hidden" name="id_sewa" value="<?= e($s['id_sewa']) ?>"><button class="btn btn-sm btn-outline-primary">Extend +1 jam</button></form>
          <form method="post" onsubmit="return confirm('Check-out sesi ini?')"><input type="hidden" name="aksi" value="checkout"><input type="hidden" name="id_sewa" value="<?= e($s['id_sewa']) ?>"><button class="btn btn-sm btn-dark">Check-out</button></form></td></tr>
    <?php endforeach; if (!$jalan): ?><tr><td colspan="6" class="text-center text-muted">Tidak ada sesi berlangsung.</td></tr><?php endif; ?>
    </tbody></table></div>

  <h5>3. Pembayaran</h5>
  <div class="table-responsive mb-3"><table class="table table-bordered table-sm bg-white align-middle">
    <thead class="table-light"><tr><th>Kode</th><th>Pelanggan</th><th>Total</th><th>DP</th><th>Sisa</th><th>Bayar</th></tr></thead><tbody>
    <?php foreach ($bayar as $s): $sisa = max(0, $s['total_harga'] - $s['dp_reservasi']); ?>
      <tr><td><?= e($s['id_sewa']) ?></td><td><?= e($s['nama']) ?></td><td><?= rp($s['total_harga']) ?></td><td><?= rp($s['dp_reservasi']) ?></td><td><strong><?= rp($sisa) ?></strong></td>
        <td><form method="post" class="d-flex gap-1"><input type="hidden" name="aksi" value="bayar"><input type="hidden" name="id_sewa" value="<?= e($s['id_sewa']) ?>">
          <select name="metode" class="form-select form-select-sm" style="width:100px"><option>Tunai</option><option>QRIS</option><option>Transfer</option><option>Debit</option></select>
          <input type="number" name="jumlah" class="form-control form-control-sm" style="width:110px" min="<?= $sisa ?>" value="<?= $sisa ?>">
          <button class="btn btn-sm btn-success">Bayar</button></form></td></tr>
    <?php endforeach; if (!$bayar): ?><tr><td colspan="6" class="text-center text-muted">Tidak ada tagihan.</td></tr><?php endif; ?>
    </tbody></table></div>
  <?php if ($lunas): ?><p class="small mb-0">Nota terakhir:
    <?php foreach ($lunas as $s): ?><a class="me-2" target="_blank" href="nota.php?id=<?= e($s['id_sewa']) ?>"><?= e($s['id_sewa']) ?></a><?php endforeach; ?></p><?php endif; ?>
</div>
<?php require 'footer.php'; ?>
