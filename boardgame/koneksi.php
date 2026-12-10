<?php
session_start();
date_default_timezone_set('Asia/Jakarta');
mysqli_report(MYSQLI_REPORT_ERROR | MYSQLI_REPORT_STRICT);

const DB_HOST = 'localhost', DB_USER = 'root', DB_PASS = '', DB_NAME = 'db_fp';
const PASS_PETUGAS = 'admin123';        // password login petugas (semua peran), ganti sesuai kebutuhan
const JAM_BUKA = 10, JAM_TUTUP = 23, DURASI_QUICKPLAY = 2, DP_PERSEN = 0.25;

try {
    $conn = new mysqli(DB_HOST, DB_USER, DB_PASS, DB_NAME);
} catch (Throwable $e) {
    die('Koneksi gagal: ' . htmlspecialchars($e->getMessage()) . '<br>Pastikan MySQL di XAMPP sudah Start dan database db_fp sudah dibuat.');
}
$conn->set_charset('utf8mb4');
$conn->query("SET time_zone = '+07:00'");

/* ---------- helper query (prepared statement) ---------- */
function rows($sql, $p = []) {
    global $conn;
    $st = $conn->prepare($sql);
    if ($p) $st->bind_param(str_repeat('s', count($p)), ...$p);
    $st->execute();
    $r = $st->get_result()->fetch_all(MYSQLI_ASSOC);
    $st->close();
    return $r;
}
function row($sql, $p = []) { return rows($sql, $p)[0] ?? null; }
function run($sql, $p = []) {
    global $conn;
    $st = $conn->prepare($sql);
    if ($p) $st->bind_param(str_repeat('s', count($p)), ...$p);
    $st->execute();
    $n = $st->affected_rows;
    $st->close();
    return $n;
}
function e($s) { return htmlspecialchars((string)$s, ENT_QUOTES, 'UTF-8'); }
function rp($n) { return 'Rp ' . number_format((float)$n, 0, ',', '.'); }
function flash($tipe, $msg) { $_SESSION['flash'] = [$tipe, $msg]; }
function bintang($n) { $n = max(0, min(5, (int)$n)); return str_repeat('<i class="bi bi-star-fill"></i>', $n) . str_repeat('<i class="bi bi-star"></i>', 5 - $n); }
function badge_sewa($s) {
    $c = ['Dipesan' => 'primary', 'Berlangsung' => 'success', 'Selesai' => 'dark', 'Hangus' => 'danger', 'Batal' => 'secondary'][$s] ?? 'secondary';
    return '<span class="badge text-bg-' . $c . '">' . e($s) . '</span>';
}
function badge_meja($s) {
    $c = ['Tersedia' => 'success', 'Digunakan' => 'danger', 'Perlu Dirapikan' => 'warning'][$s] ?? 'secondary';
    return '<span class="badge text-bg-' . $c . '">' . e($s) . '</span>';
}

/* ---------- helper bisnis ---------- */
function next_id($prefix, $table, $col, $pad) {
    $r = row("SELECT IFNULL(MAX(CAST(SUBSTRING($col," . (strlen($prefix) + 1) . ") AS UNSIGNED)),0)+1 AS n FROM $table WHERE $col LIKE ?", [$prefix . '%']);
    return $prefix . str_pad($r['n'], $pad, '0', STR_PAD_LEFT);
}
function is_weekend($tgl) { return (int)date('N', strtotime($tgl)) >= 6; }
function get_tarif($tipe, $tgl, $jenis) {   // $tipe = 'Umum' / 'VIP' (meja.tipe_meja)
    return row("SELECT * FROM tarif WHERE tipe_tarif=? AND jenis_hari=? AND jenis_tarif=?",
        [$tipe, is_weekend($tgl) ? 'Weekend' : 'Weekday', $jenis]);
}
// true jika meja sudah dipakai/dipesan pada rentang [mulai, selesai)
function bentrok($id_meja, $mulai, $selesai, $abaikan = '') {
    $r = row("SELECT COUNT(*) AS c FROM record_sewa
              WHERE id_meja=? AND id_sewa<>? AND status_sewa IN ('Dipesan','Berlangsung')
                AND waktu_mulai_rencana < ?
                AND DATE_ADD(waktu_mulai_rencana, INTERVAL (" . DURASI_QUICKPLAY . " + jumlah_extend) HOUR) > ?",
        [$id_meja, $abaikan, $selesai, $mulai]);
    return $r['c'] > 0;
}
function pelanggan_id($nama, $telp) {
    $p = row("SELECT id_pelanggan FROM pelanggan WHERE no_telp_pelanggan=?", [$telp]);
    if ($p) return $p['id_pelanggan'];
    $id = next_id('PL', 'pelanggan', 'id_pelanggan', 4);
    run("INSERT INTO pelanggan (id_pelanggan,nama_pelanggan,no_telp_pelanggan) VALUES (?,?,?)", [$id, $nama, $telp]);
    return $id;
}
function desk_tipe($t) { return $t === 'VIP' ? 'Ruang private VIP, maks 6 orang per ruang' : 'Meja di ruang umum, maks 4 orang per meja'; }
/* ---------- login petugas (peran = petugas.jabatan) ---------- */
function staff() { return $_SESSION['staff'] ?? null; }
function halaman_peran($j) { return ['Admin' => 'admin.php', 'Kasir' => 'kasir.php', 'Game Master' => 'gm.php', 'Penjaga' => 'penjaga.php'][$j] ?? 'login.php'; }
function butuh($jabatan) {
    $s = staff();
    if (!$s || $s['jabatan'] !== $jabatan) { flash('warning', 'Silakan login sebagai ' . $jabatan . '.'); header('Location: login.php'); exit; }
    return $s;
}
// rincian biaya: tarif Quickplay + Extend x jumlah_extend ($s harus memuat tipe_meja)
function rincian($s) {
    $qp = row("SELECT harga FROM tarif WHERE id_tarif=?", [$s['id_tarif']])['harga'];
    $ex = get_tarif($s['tipe_meja'], substr($s['waktu_mulai_rencana'], 0, 10), 'Extend')['harga'] ?? 0;
    return ['qp' => $qp, 'ex' => $ex, 'total' => $qp + $ex * $s['jumlah_extend']];
}
function id_kasir() { return row("SELECT id_petugas FROM petugas WHERE jabatan='Kasir' LIMIT 1")['id_petugas'] ?? null; }

// Aturan: reservasi hangus jika terlambat > 15 menit dari jam mulai (stored procedure di sql/programmability.sql)
try {
    $conn->query("CALL sp_hanguskan_reservasi('" . date('Y-m-d H:i:s', time() - 15 * 60) . "')");
} catch (Throwable $e) {
    die('Objek database (view/function/procedure/trigger) belum terpasang. Jalankan sql/programmability.sql di phpMyAdmin '
        . '(urutan: DDL, seed, programmability).<br>Detail: ' . htmlspecialchars($e->getMessage()));
}
