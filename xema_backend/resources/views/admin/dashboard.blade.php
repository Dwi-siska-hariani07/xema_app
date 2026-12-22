@extends('admin.layouts.app')

@section('title', 'Dashboard')
@section('page_title', 'Ringkasan Xema')
@section('page_subtitle', 'Klik setiap kartu untuk langsung membuka sumber datanya')

@push('styles')
<style>
    /* 1. 4 Kartu KPI Utama — bevel atas, kedalaman bayangan, dan motif lengkung halus */
    .kpi-primary-card {
        position: relative;
        overflow: hidden;
        display: block;
        text-decoration: none;
        border: 1px solid rgba(233, 213, 255, 0.22);
        border-radius: 18px;
        padding: 20px;
        color: #F6F0FC;
        height: 100%;
        box-shadow:
            inset 0 1px 0 rgba(255, 255, 255, 0.22),
            0 22px 42px -18px rgba(34, 8, 62, 0.54);
        transition: transform 0.16s ease, border-color 0.16s ease, box-shadow 0.16s ease;
    }
    .kpi-primary-card::before {
        content: '';
        position: absolute;
        top: -40px;
        right: -34px;
        width: 124px;
        height: 124px;
        border-radius: 999px;
        background: radial-gradient(circle, rgba(255, 255, 255, 0.14) 0%, transparent 70%);
        pointer-events: none;
    }
    .kpi-primary-card::after {
        content: '';
        position: absolute;
        bottom: -48px;
        right: -20px;
        width: 108px;
        height: 108px;
        border-radius: 999px;
        border: 1.5px solid rgba(255, 255, 255, 0.11);
        pointer-events: none;
    }
    .kpi-primary-card > * {
        position: relative;
        z-index: 1;
    }
    .kpi-primary-card:hover {
        transform: translateY(-4px);
        border-color: rgba(233, 213, 255, 0.48);
        box-shadow:
            inset 0 1px 0 rgba(255, 255, 255, 0.28),
            0 26px 46px -18px rgba(107, 33, 168, 0.48);
        color: #FFFFFF;
    }
    .kpi-tone-users {
        background: linear-gradient(135deg, #2D0F4B 0%, #481A74 55%, #341355 100%);
        border-top: 3px solid #C084FC;
    }
    .kpi-tone-balance {
        background: linear-gradient(135deg, #1B1846 0%, #1F2E5A 55%, #162244 100%);
        border-top: 3px solid #5EEAD4;
    }
    .kpi-tone-volume {
        background: linear-gradient(135deg, #261252 0%, #3E2178 55%, #2D185B 100%);
        border-top: 3px solid #93C5FD;
    }
    .kpi-tone-notif {
        background: linear-gradient(135deg, #351047 0%, #581D63 55%, #3D144D 100%);
        border-top: 3px solid #F0ABFC;
    }

    .kpi-primary-label {
        font-size: 0.82rem;
        font-weight: 500;
        color: #E2D4F2;
    }
    .kpi-primary-value {
        font-family: 'Unbounded', sans-serif;
        font-size: 1.48rem;
        font-weight: 700;
        letter-spacing: -0.02em;
        color: #FFFFFF;
        margin-top: 8px;
        margin-bottom: 10px;
    }
    .kpi-primary-link {
        font-size: 0.78rem;
        font-weight: 500;
        color: #E8C5FF;
    }

    /* 2. 4 Kartu Gateway & Fee — permukaan matte berdimensi dengan aksen pendar halus */
    .gateway-metric-card {
        position: relative;
        overflow: hidden;
        display: flex;
        align-items: center;
        justify-content: space-between;
        gap: 12px;
        text-decoration: none;
        background: linear-gradient(125deg, #170B27 0%, #24133D 100%);
        border: 1px solid rgba(216, 180, 254, 0.22);
        border-radius: 15px;
        padding: 15px 18px;
        color: #F2E8FC;
        height: 100%;
        box-shadow:
            inset 0 1px 0 rgba(255, 255, 255, 0.12),
            0 16px 32px -16px rgba(34, 8, 62, 0.5);
        transition: background 0.15s ease, border-color 0.15s ease, transform 0.15s ease, box-shadow 0.15s ease;
    }
    .gateway-metric-card::after {
        content: '';
        position: absolute;
        top: -28px;
        left: -24px;
        width: 88px;
        height: 88px;
        border-radius: 999px;
        background: radial-gradient(circle, rgba(216, 180, 254, 0.14) 0%, transparent 72%);
        pointer-events: none;
    }
    .gateway-metric-card > * {
        position: relative;
        z-index: 1;
    }
    .gateway-accent-amber::after {
        background: radial-gradient(circle, rgba(251, 191, 36, 0.18) 0%, transparent 72%);
    }
    .gateway-accent-emerald::after {
        background: radial-gradient(circle, rgba(52, 211, 153, 0.18) 0%, transparent 72%);
    }
    .gateway-accent-sky::after {
        background: radial-gradient(circle, rgba(56, 189, 248, 0.18) 0%, transparent 72%);
    }
    .gateway-accent-orchid::after {
        background: radial-gradient(circle, rgba(217, 70, 239, 0.2) 0%, transparent 72%);
    }
    .gateway-metric-card:hover {
        background: linear-gradient(125deg, #211036 0%, #2F1A50 100%);
        border-color: rgba(216, 180, 254, 0.44);
        transform: translateY(-2px);
        box-shadow:
            inset 0 1px 0 rgba(255, 255, 255, 0.16),
            0 20px 36px -16px rgba(34, 8, 62, 0.58);
        color: #FFFFFF;
    }
    .gateway-metric-value {
        font-family: 'Unbounded', sans-serif;
        font-size: 1.12rem;
        font-weight: 700;
        margin-top: 4px;
    }

    .section-caption {
        font-family: 'Unbounded', sans-serif;
        font-size: 0.76rem;
        font-weight: 600;
        letter-spacing: 0.03em;
        text-transform: uppercase;
        color: #431B6E;
        margin-bottom: 12px;
    }

    /* 3. Card Grafik dengan efek mengambang di atas latar */
    .floating-chart-card {
        background: linear-gradient(155deg, #211038 0%, #2B164A 52%, #1C0E31 100%);
        border: 1px solid rgba(233, 213, 255, 0.24);
        border-top: 1px solid rgba(255, 255, 255, 0.26);
        border-radius: 20px;
        overflow: hidden;
        height: 100%;
        transform: translateY(-3px);
        box-shadow:
            inset 0 1px 0 rgba(255, 255, 255, 0.2),
            0 28px 52px -16px rgba(34, 8, 62, 0.58),
            0 14px 28px -14px rgba(107, 33, 168, 0.34);
        transition: transform 0.2s ease, box-shadow 0.2s ease;
    }
    .floating-chart-card:hover {
        transform: translateY(-6px);
        box-shadow:
            inset 0 1px 0 rgba(255, 255, 255, 0.26),
            0 34px 60px -16px rgba(34, 8, 62, 0.64),
            0 18px 34px -14px rgba(126, 34, 206, 0.4);
    }
    .floating-chart-header {
        padding: 16px 22px;
        border-bottom: 1px solid rgba(216, 180, 254, 0.14);
        background: linear-gradient(90deg, rgba(255, 255, 255, 0.05) 0%, rgba(168, 85, 247, 0.08) 100%);
        display: flex;
        align-items: center;
        justify-content: space-between;
        flex-wrap: wrap;
        gap: 10px;
    }

    /* 4. Tabel Transaksi Terbaru dibedakan latar belakangnya (Slate Indigo) */
    .recent-tx-panel {
        background: linear-gradient(160deg, #13162D 0%, #171A36 100%);
        border: 1px solid rgba(165, 180, 252, 0.24);
        border-radius: 18px;
        box-shadow:
            inset 0 1px 0 rgba(199, 210, 254, 0.16),
            0 26px 50px -18px rgba(20, 14, 48, 0.56);
        overflow: hidden;
    }
    .recent-tx-panel .recent-tx-header {
        background: #1B1E3D;
        border-bottom: 1px solid rgba(165, 180, 252, 0.16);
        padding: 16px 20px;
        display: flex;
        align-items: center;
        justify-content: space-between;
        flex-wrap: wrap;
        gap: 10px;
    }
    .recent-tx-panel .table thead th {
        background-color: #161833;
        color: #A5B4FC;
        border-bottom-color: rgba(165, 180, 252, 0.18);
    }
    .recent-tx-panel .table tbody tr:nth-child(even) {
        background-color: rgba(255, 255, 255, 0.025);
    }
    .recent-tx-panel .table tbody tr:hover {
        background-color: rgba(129, 140, 248, 0.11);
    }
</style>
@endpush

@section('content')
<!-- 1. 4 Kartu KPI Utama (Gradasi beragam, clickable ke sumber data — termasuk tab Notifikasi) -->
<section class="mb-4">
    <div class="section-caption">Ringkasan Utama</div>
    <div class="row g-3">
        <div class="col-sm-6 col-xl-3">
            <a href="{{ route('admin.users') }}" class="kpi-primary-card kpi-tone-users">
                <div class="d-flex justify-content-between align-items-center">
                    <span class="kpi-primary-label">Total Pengguna</span>
                    <span class="badge badge-xema rounded-pill">Akun</span>
                </div>
                <div class="kpi-primary-value mono-num">{{ $stats['total_users'] }}</div>
                <div class="kpi-primary-link">Buka Pengguna &amp; Dompet &rarr;</div>
            </a>
        </div>

        <div class="col-sm-6 col-xl-3">
            <a href="{{ route('admin.users') }}" class="kpi-primary-card kpi-tone-balance">
                <div class="d-flex justify-content-between align-items-center">
                    <span class="kpi-primary-label">Total Saldo Dompet</span>
                    <span class="badge bg-success-subtle text-success rounded-pill">Wallet</span>
                </div>
                <div class="kpi-primary-value mono-num fs-5">Rp {{ number_format($stats['total_balance'], 0, ',', '.') }}</div>
                <div class="kpi-primary-link">Lihat Saldo Pengguna &rarr;</div>
            </a>
        </div>

        <div class="col-sm-6 col-xl-3">
            <a href="{{ route('admin.transactions', ['status' => 'success']) }}" class="kpi-primary-card kpi-tone-volume">
                <div class="d-flex justify-content-between align-items-center">
                    <span class="kpi-primary-label">Volume Sukses</span>
                    <span class="badge bg-primary-subtle text-primary rounded-pill">{{ $stats['total_transactions'] }} trx</span>
                </div>
                <div class="kpi-primary-value mono-num fs-5">Rp {{ number_format($stats['total_volume'], 0, ',', '.') }}</div>
                <div class="kpi-primary-link">Filter Transaksi Sukses &rarr;</div>
            </a>
        </div>

        <div class="col-sm-6 col-xl-3">
            <a href="{{ route('admin.notifications') }}" class="kpi-primary-card kpi-tone-notif">
                <div class="d-flex justify-content-between align-items-center">
                    <span class="kpi-primary-label">Push Notification</span>
                    <span class="badge bg-warning-subtle text-warning-emphasis rounded-pill">FCM</span>
                </div>
                <div class="kpi-primary-value mono-num">{{ $stats['total_notifications'] }}</div>
                <div class="kpi-primary-link">Masuk Tab Notifikasi &rarr;</div>
            </a>
        </div>
    </div>
</section>

<!-- 2. 4 Kartu Gateway & Fee (Tampilan berbeda & dapat diklik) -->
<section class="mb-4">
    <div class="section-caption">Gateway Midtrans &amp; Pendapatan Admin</div>
    <div class="row g-3">
        <div class="col-sm-6 col-xl-3">
            <a href="{{ route('admin.transactions', ['status' => 'pending']) }}" class="gateway-metric-card gateway-accent-amber">
                <div>
                    <div class="text-muted small">Menunggu Bayar (Pending)</div>
                    <div class="gateway-metric-value text-warning mono-num">{{ $stats['pending_transactions'] }}</div>
                </div>
                <span class="badge rounded-pill bg-warning-subtle text-warning-emphasis px-3 py-2">Cek Pending &rarr;</span>
            </a>
        </div>

        <div class="col-sm-6 col-xl-3">
            <a href="{{ route('admin.transactions') }}" class="gateway-metric-card gateway-accent-emerald">
                <div>
                    <div class="text-muted small">Transaksi Sukses / Gagal</div>
                    <div class="gateway-metric-value mono-num">
                        <span class="text-success">{{ $stats['success_transactions'] }}</span>
                        <span class="text-muted fs-6">/</span>
                        <span class="text-danger fs-6">{{ $stats['failed_transactions'] }}</span>
                    </div>
                </div>
                <span class="badge rounded-pill bg-success-subtle text-success px-3 py-2">Semua &rarr;</span>
            </a>
        </div>

        <div class="col-sm-6 col-xl-3">
            <a href="{{ route('admin.transactions', ['gateway' => 'midtrans']) }}" class="gateway-metric-card gateway-accent-sky">
                <div>
                    <div class="text-muted small">Via Link Midtrans</div>
                    <div class="gateway-metric-value text-info mono-num">{{ $stats['midtrans_transactions'] }} trx</div>
                </div>
                <span class="badge rounded-pill bg-info-subtle text-info-emphasis px-3 py-2">Midtrans &rarr;</span>
            </a>
        </div>

        <div class="col-sm-6 col-xl-3">
            <a href="{{ route('admin.transactions', ['status' => 'success']) }}" class="gateway-metric-card gateway-accent-orchid">
                <div>
                    <div class="text-muted small">Pendapatan Biaya Admin</div>
                    <div class="gateway-metric-value text-white mono-num fs-6">Rp {{ number_format($stats['total_admin_revenue'], 0, ',', '.') }}</div>
                </div>
                <span class="badge rounded-pill badge-xema px-3 py-2">Detail Fee &rarr;</span>
            </a>
        </div>
    </div>
</section>

<!-- 3. Statistik & Distribusi Layanan dalam Card Mengambang -->
<section class="row g-4 mb-4 pt-1">
    <div class="col-lg-8">
        <div class="floating-chart-card">
            <div class="floating-chart-header">
                <div>
                    <h6 class="fw-bold mb-0 text-white">Statistik Nominal Transaksi per Layanan</h6>
                    <small class="text-muted">Perbandingan nilai nominal antar layanan Xema</small>
                </div>
            </div>
            <div class="p-4" style="height: 300px;">
                <canvas id="volumeChart"></canvas>
            </div>
        </div>
    </div>

    <div class="col-lg-4">
        <div class="floating-chart-card">
            <div class="floating-chart-header">
                <div>
                    <h6 class="fw-bold mb-0 text-white">Distribusi Layanan</h6>
                    <small class="text-muted">Persentase jumlah transaksi</small>
                </div>
            </div>
            <div class="p-4 d-flex align-items-center justify-content-center" style="height: 300px;">
                <canvas id="typeDoughnut"></canvas>
            </div>
        </div>
    </div>
</section>

<!-- 4. Tabel Transaksi Terbaru (Latar belakang slate-indigo berbeda dari kartu latar plum) -->
<section>
    <div class="recent-tx-panel">
        <div class="recent-tx-header">
            <div>
                <h6 class="fw-bold mb-0 text-white">Transaksi Terbaru</h6>
                <small class="text-muted">8 transaksi terakhir yang tercatat di database</small>
            </div>
            <a href="{{ route('admin.transactions') }}" class="btn btn-sm btn-xema px-3">Lihat Semua &rarr;</a>
        </div>
        <div class="table-responsive">
            <table class="table table-hover align-middle mb-0">
                <thead>
                    <tr>
                        <th>Referensi</th>
                        <th>Pengguna</th>
                        <th>Layanan</th>
                        <th>Metode</th>
                        <th class="text-end">Total</th>
                        <th class="text-center">Status</th>
                    </tr>
                </thead>
                <tbody class="small">
                    @forelse ($recentTransactions as $tx)
                        <tr>
                            <td><span class="mono-num fw-semibold" style="font-size: 0.78rem; color: #A5B4FC;">{{ $tx->reference_no }}</span></td>
                            <td class="fw-medium text-white">{{ $tx->user?->name ?? '-' }}</td>
                            <td>
                                <div class="fw-semibold text-white">{{ $tx->title }}</div>
                                @if ($tx->type === 'jual_emas' && isset($tx->metadata['grams']))
                                    <div class="text-muted" style="font-size: 0.74rem;">{{ number_format($tx->metadata['grams'], 4, ',', '.') }} gram</div>
                                @endif
                                <div class="text-muted" style="font-size: 0.74rem;">{{ strtoupper($tx->type) }} {{ $tx->target_number ? '• '.$tx->target_number : '' }}</div>
                            </td>
                            <td><span class="badge bg-light border fw-normal">{{ $tx->payment_method }}</span></td>
                            <td class="text-end fw-bold mono-num text-white">Rp {{ number_format($tx->total_amount, 0, ',', '.') }}</td>
                            <td class="text-center">
                                <span class="badge rounded-pill {{ $tx->status === 'success' ? 'bg-success-subtle text-success' : ($tx->status === 'failed' ? 'bg-danger-subtle text-danger' : 'bg-warning-subtle text-warning-emphasis') }} px-3">
                                    {{ strtoupper($tx->status) }}
                                </span>
                            </td>
                        </tr>
                    @empty
                        <tr><td colspan="6" class="text-center py-4 text-muted">Belum ada transaksi tercatat.</td></tr>
                    @endforelse
                </tbody>
            </table>
        </div>
    </div>
</section>
@endsection

@push('scripts')
<script src="https://cdn.jsdelivr.net/npm/chart.js@4.4.4/dist/chart.umd.min.js"></script>
<script>
    const labels = @json($typeSummary->pluck('type')->map(fn($t) => strtoupper(str_replace('_', ' ', $t))));
    const totals = @json($typeSummary->pluck('total')->map(fn($v) => (int) $v));
    const counts = @json($typeSummary->pluck('count')->map(fn($v) => (int) $v));

    const palette = ['#A855F7', '#EC4899', '#60A5FA', '#34D399', '#FBBF24', '#818CF8', '#F472B6', '#2DD4BF'];

    Chart.defaults.color = '#D6C6EA';
    Chart.defaults.font.family = "'Onest', system-ui, sans-serif";

    new Chart(document.getElementById('volumeChart'), {
        type: 'bar',
        data: {
            labels: labels.length ? labels : ['Belum ada data'],
            datasets: [{
                label: 'Total Nominal (Rp)',
                data: totals.length ? totals : [0],
                backgroundColor: palette,
                borderRadius: 10,
                maxBarThickness: 44
            }]
        },
        options: {
            responsive: true,
            maintainAspectRatio: false,
            plugins: {
                legend: { display: false },
                tooltip: {
                    backgroundColor: '#160624',
                    borderColor: 'rgba(216, 180, 254, 0.3)',
                    borderWidth: 1,
                    padding: 10,
                    callbacks: {
                        label: (ctx) => ' Rp ' + Number(ctx.raw).toLocaleString('id-ID')
                    }
                }
            },
            scales: {
                y: {
                    beginAtZero: true,
                    grid: { color: 'rgba(216, 180, 254, 0.09)' },
                    border: { display: false },
                    ticks: {
                        color: '#C7B5DF',
                        callback: (val) => 'Rp ' + Number(val).toLocaleString('id-ID')
                    }
                },
                x: {
                    grid: { display: false },
                    border: { display: false },
                    ticks: { color: '#E9DDF8', font: { size: 11, weight: '500' } }
                }
            }
        }
    });

    new Chart(document.getElementById('typeDoughnut'), {
        type: 'doughnut',
        data: {
            labels: labels.length ? labels : ['Kosong'],
            datasets: [{
                data: counts.length ? counts : [1],
                backgroundColor: palette,
                borderColor: '#24113F',
                borderWidth: 3,
                hoverOffset: 6
            }]
        },
        options: {
            responsive: true,
            maintainAspectRatio: false,
            cutout: '66%',
            plugins: {
                legend: {
                    position: 'bottom',
                    labels: {
                        color: '#E9DDF8',
                        boxWidth: 10,
                        boxHeight: 10,
                        usePointStyle: true,
                        pointStyle: 'circle',
                        padding: 14,
                        font: { size: 11 }
                    }
                },
                tooltip: {
                    backgroundColor: '#160624',
                    borderColor: 'rgba(216, 180, 254, 0.3)',
                    borderWidth: 1,
                    padding: 10
                }
            }
        }
    });
</script>
@endpush
