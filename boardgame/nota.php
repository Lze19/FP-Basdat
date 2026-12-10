<?php
require_once __DIR__ . '/koneksi.php';
if (!staff()) { header('Location: login.php'); exit; }
$s = row("SELECT s.*, m.tipe_meja, m.nomor_meja, p.nama_pelanggan, p.no_telp_pelanggan, k.nama_petugas AS kasir
          FROM record_sewa s JOIN meja m ON m.id_meja=s.id_meja JOIN pelanggan p ON p.id_pelanggan=s.id_pelanggan
          JOIN petugas k ON k.id_petugas=s.id_kasir WHERE s.id_sewa=?", [$_GET['id'] ?? '']);
if (!$s || $s['total_harga'] === null) { flash('danger', 'Nota tidak ditemukan / transaksi belum check-out.'); header('Location: ' . halaman_peran(staff()['jabatan'])); exit; }
$r = rincian($s);
$judul = 'Nota ' . $s['id_sewa']; $aktif = 'admin';
require 'header.php';
?>
<div class="container py-4"><div class="card mx-auto" style="max-width:420px"><div class="card-body">
  <h5 class="text-center mb-0">BOARD GAME LOUNGE</h5><p class="text-center small text-muted">Nota Pembayaran</p><hr>
  <table class="table table-sm table-borderless mb-2">
    <tr><td>No. Sewa</td><td class="text-end"><?= e($s['id_sewa']) ?></td></tr>
    <tr><td>Pelanggan</td><td class="text-end"><?= e($s['nama_pelanggan']) ?></td></tr>
    <tr><td>Meja</td><td class="text-end"><?= e($s['nomor_meja']) ?> (<?= e($s['tipe_meja']) ?>)</td></tr>
    <tr><td>Check-in</td><td class="text-end"><?= date('d/m/Y H:i', strtotime($s['waktu_check_in'])) ?></td></tr>
    <tr><td>Check-out</td><td class="text-end"><?= date('d/m/Y H:i', strtotime($s['waktu_check_out'])) ?></td></tr>
    <tr><td>Kasir</td><td class="text-end"><?= e($s['kasir']) ?></td></tr>
  </table><hr class="my-2">
  <table class="table table-sm table-borderless mb-2">
    <tr><td>Quickplay (2 jam)</td><td class="text-end"><?= rp($r['qp']) ?></td></tr>
    <?php if ($s['jumlah_extend']): ?><tr><td>Extend <?= (int)$s['jumlah_extend'] ?> x <?= rp($r['ex']) ?></td><td class="text-end"><?= rp($r['ex'] * $s['jumlah_extend']) ?></td></tr><?php endif; ?>
    <tr class="fw-bold"><td>Total</td><td class="text-end"><?= rp($s['total_harga']) ?></td></tr>
    <tr><td>DP</td><td class="text-end">- <?= rp($s['dp_reservasi']) ?></td></tr>
    <tr class="fw-bold"><td>Dibayar (<?= e($s['metode_pembayaran'] ?: 'belum bayar') ?>)</td><td class="text-end"><?= $s['jumlah_bayar'] !== null ? rp($s['jumlah_bayar']) : '-' ?></td></tr>
  </table>
  <p class="text-center small text-muted mb-3">Terima kasih sudah bermain!</p>
  <button class="btn btn-dark w-100" onclick="window.print()"><i class="bi bi-printer"></i> Cetak</button>
</div></div></div>
<?php require 'footer.php'; ?>
