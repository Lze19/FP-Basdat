<?php
require_once __DIR__ . '/koneksi.php';

$meja = rows("SELECT m.*, m.tipe_meja AS nama_tipe FROM meja m ORDER BY m.id_meja");
$err = [];
$ok = null;
$in = ['nama' => '', 'telp' => '', 'id_meja' => '', 'tanggal' => date('Y-m-d'), 'jam' => 13, 'dp' => ''];

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $in = [
        'nama' => trim($_POST['nama'] ?? ''),
        'telp' => preg_replace('/\D/', '', $_POST['telp'] ?? ''),
        'id_meja' => $_POST['id_meja'] ?? '',
        'tanggal' => $_POST['tanggal'] ?? '',
        'jam' => (int)($_POST['jam'] ?? 0),
        'dp' => (float)($_POST['dp'] ?? 0),
    ];
    $m = row("SELECT * FROM meja WHERE id_meja=?", [$in['id_meja']]);

    if ($in['nama'] === '' || strlen($in['telp']) < 9 || strlen($in['telp']) > 15) $err[] = 'Nama wajib diisi dan no. telepon harus 9-15 digit.';
    if (!$m) $err[] = 'Meja tidak valid.';
    if (!preg_match('/^\d{4}-\d{2}-\d{2}$/', $in['tanggal']) || !strtotime($in['tanggal'])) $err[] = 'Tanggal tidak valid.';
    if ($in['jam'] < JAM_BUKA || $in['jam'] + DURASI_QUICKPLAY > JAM_TUTUP) $err[] = 'Reservasi hanya di jam operasional (10.00-23.00) dengan durasi minimal 2 jam.';

    if (!$err) {
        $mulai   = sprintf('%s %02d:00:00', $in['tanggal'], $in['jam']);
        $selesai = date('Y-m-d H:i:s', strtotime($mulai) + DURASI_QUICKPLAY * 3600);
        $tarif   = get_tarif($m['tipe_meja'], $in['tanggal'], 'Quickplay');
        if (strtotime($mulai) <= time()) $err[] = 'Waktu reservasi harus di masa depan.';
        elseif (!$tarif) $err[] = 'Tarif untuk meja ini belum diatur.';
        else {
            $minDp = $tarif['harga'] * DP_PERSEN;
            if ($in['dp'] < $minDp) $err[] = 'DP minimal 25% = ' . rp($minDp) . '.';
            if (bentrok($m['id_meja'], $mulai, $selesai)) $err[] = 'Meja sudah dipesan/dipakai pada jam tersebut. Pilih jam atau meja lain.';
        }
    }

    if (!$err) {
        $conn->begin_transaction();
        try {
            $idp = pelanggan_id($in['nama'], $in['telp']);
            $ids = next_id('SW', 'record_sewa', 'id_sewa', 6);
            run("INSERT INTO record_sewa (id_sewa,id_pelanggan,id_meja,id_tarif,id_kasir,jenis_sewa,waktu_mulai_rencana,dp_reservasi,status_sewa)
                 VALUES (?,?,?,?,?,'Reservasi',?,?,'Dipesan')",
                [$ids, $idp, $m['id_meja'], $tarif['id_tarif'], id_kasir(), $mulai, $in['dp']]);
            $conn->commit();
            $ok = ['id' => $ids, 'meja' => $m['nomor_meja'], 'mulai' => $mulai, 'selesai' => $selesai, 'harga' => $tarif['harga'], 'dp' => $in['dp'], 'telp' => $in['telp']];
        } catch (Throwable $x) {
            $conn->rollback();
            $err[] = 'Gagal menyimpan: ' . $x->getMessage();
        }
    }
}

// jadwal terisi pada tanggal tertentu
$cek = $_GET['cek'] ?? date('Y-m-d');
if (!preg_match('/^\d{4}-\d{2}-\d{2}$/', $cek)) $cek = date('Y-m-d');
$jadwal = rows("SELECT m.nomor_meja, s.waktu_mulai_rencana AS mulai,
    DATE_ADD(s.waktu_mulai_rencana, INTERVAL (" . DURASI_QUICKPLAY . " + s.jumlah_extend) HOUR) AS selesai, s.status_sewa
    FROM record_sewa s JOIN meja m ON m.id_meja=s.id_meja
    WHERE DATE(s.waktu_mulai_rencana)=? AND s.status_sewa IN ('Dipesan','Berlangsung')
    ORDER BY m.id_meja, s.waktu_mulai_rencana", [$cek]);

$judul = 'Reservasi'; $aktif = 'reservasi';
require 'header.php';
?>
<div class="container py-5">
  <h2 class="text-center mb-4">Reservasi Meja</h2>

  <?php if ($ok): ?>
  <div class="alert alert-success">
    <h5 class="alert-heading"><i class="bi bi-check-circle"></i> Reservasi berhasil</h5>
    <p class="mb-1">Kode: <strong><?= e($ok['id']) ?></strong> &bull; <?= e($ok['meja']) ?> &bull;
      <?= date('d/m/Y H:i', strtotime($ok['mulai'])) ?> - <?= date('H:i', strtotime($ok['selesai'])) ?></p>
    <p class="mb-1">Quickplay <?= rp($ok['harga']) ?> &bull; DP <?= rp($ok['dp']) ?></p>
    <p class="mb-0 small">Reservasi hangus jika pelanggan terlambat lebih dari 15 menit. Cek status di
      <a href="riwayat.php?telp=<?= e($ok['telp']) ?>">Riwayat</a>.</p>
  </div>
  <?php endif; ?>
  <?php foreach ($err as $x): ?><div class="alert alert-danger py-2"><?= e($x) ?></div><?php endforeach; ?>

  <div class="row g-4">
    <div class="col-lg-7">
      <div class="card shadow-sm"><div class="card-body">
        <form method="post" class="row g-3">
          <div class="col-md-6">
            <label class="form-label">Nama</label>
            <input type="text" name="nama" class="form-control" required maxlength="100" value="<?= e($in['nama']) ?>">
          </div>
          <div class="col-md-6">
            <label class="form-label">No. Telepon</label>
            <input type="tel" name="telp" class="form-control" required maxlength="15" value="<?= e($in['telp']) ?>" placeholder="08123456789">
          </div>
          <div class="col-12">
            <label class="form-label">Meja / Ruang</label>
            <select name="id_meja" class="form-select" required>
              <option value="">- pilih -</option>
              <?php foreach ($meja as $m): ?>
                <option value="<?= e($m['id_meja']) ?>" <?= $in['id_meja'] === $m['id_meja'] ? 'selected' : '' ?>>
                  <?= e($m['nomor_meja']) ?> (<?= e($m['nama_tipe']) ?>, maks <?= (int)$m['kapasitas'] ?> orang)
                </option>
              <?php endforeach; ?>
            </select>
          </div>
          <div class="col-md-6">
            <label class="form-label">Tanggal</label>
            <input type="date" name="tanggal" class="form-control" required min="<?= date('Y-m-d') ?>" value="<?= e($in['tanggal']) ?>">
          </div>
          <div class="col-md-6">
            <label class="form-label">Jam mulai (durasi 2 jam)</label>
            <select name="jam" class="form-select">
              <?php for ($j = JAM_BUKA; $j + DURASI_QUICKPLAY <= JAM_TUTUP; $j++): ?>
                <option value="<?= $j ?>" <?= (int)$in['jam'] === $j ? 'selected' : '' ?>>
                  <?= sprintf('%02d.00 - %02d.00', $j, $j + DURASI_QUICKPLAY) ?></option>
              <?php endfor; ?>
            </select>
          </div>
          <div class="col-12">
            <label class="form-label">DP (minimal 25% dari tarif Quickplay)</label>
            <div class="input-group"><span class="input-group-text">Rp</span>
              <input type="number" name="dp" class="form-control" min="0" step="1000" required value="<?= e($in['dp']) ?>"></div>
            <div class="form-text">Weekday umum Rp 40.000 &rarr; DP min Rp 10.000; VIP Rp 90.000 &rarr; Rp 22.500 (weekend lebih tinggi).</div>
          </div>
          <div class="col-12 d-grid"><button class="btn btn-dark" type="submit"><i class="bi bi-calendar-plus"></i> Pesan Sekarang</button></div>
        </form>
      </div></div>
    </div>

    <div class="col-lg-5">
      <div class="card shadow-sm"><div class="card-body">
        <h5>Jadwal Terisi</h5>
        <form method="get" class="d-flex gap-2 mb-3">
          <input type="date" name="cek" class="form-control" value="<?= e($cek) ?>">
          <button class="btn btn-outline-dark">Cek</button>
        </form>
        <?php if (!$jadwal): ?>
          <p class="text-muted mb-0">Belum ada reservasi pada <?= date('d/m/Y', strtotime($cek)) ?>.</p>
        <?php else: ?>
          <table class="table table-sm mb-0">
            <thead><tr><th>Meja</th><th>Jam</th><th>Status</th></tr></thead>
            <tbody>
            <?php foreach ($jadwal as $j): ?>
              <tr><td><?= e($j['nomor_meja']) ?></td>
                  <td><?= date('H:i', strtotime($j['mulai'])) ?> - <?= date('H:i', strtotime($j['selesai'])) ?></td>
                  <td><?= badge_sewa($j['status_sewa']) ?></td></tr>
            <?php endforeach; ?>
            </tbody>
          </table>
        <?php endif; ?>
      </div></div>
    </div>
  </div>
</div>
<?php require 'footer.php'; ?>
