@extends('admin.layouts.app')

@section('title', 'Dashboard')
@section('page_title', 'Ringkasan Database Xema')
@section('page_subtitle', 'Statistik pengguna, saldo dompet, transaksi & integrasi pihak ketiga')

@section('content')
<!-- Hero Monitoring Banner -->
<div class="rounded-4 p-4 mb-4 text-white d-flex flex-wrap align-items-center justify-content-between gap-3 shadow-sm"
     style="background: linear-gradient(125deg, #52057B 0%, #892CDC 58%, #C026D3 100%);">
    <div style="max-width: 600px;">
        <span class="badge bg-white text-dark rounded-pill px-3 py-1 mb-2 fw-semibold" style="font-size: 0.74rem; color: #52086B !important;">
            &#10024; Xema Fintech Monitoring
        </span>
        <h3 class="fw-bold mb-1">Halo, {{ auth()->user()->name ?? 'Admin Xema' }}!</h3>
        <p class="mb-0 text-white-50 small">Semua data pengguna, saldo wallet, transaksi PPOB, ekspedisi &amp; notifikasi FCM terpusat dalam 1 database MySQL.</p>
    </div>
    <div class="d-flex flex-column gap-2">
        <a href="{{ route('admin.notifications') }}" class="btn btn-light btn-sm fw-bold rounded-pill px-3 py-2 text-dark">
            <i class="bi bi-bell me-1"></i> Kirim Push FCM
        </a>
        <a href="{{ route('admin.transactions') }}" class="btn btn-outline-light btn-sm fw-semibold rounded-pill px-3 py-2" style="background: rgba(255,255,255,0.12); border-color: rgba(255,255,255,0.35);">
            <i class="bi bi-table me-1"></i> Semua Transaksi
        </a>
    </div>
</div>

<!-- 4 KPI Cards -->
<div class="row g-3 mb-4">
    <div class="col-sm-6 col-xl-3">
        <div class="kpi-card">
            <div class="d-flex justify-content-between align-items-start mb-3">
                <div class="kpi-icon" style="background: #f3e8ff; color: #7e22ce;">
                    <i class="bi bi-people-fill"></i>
                </div>
                <span class="badge bg-success-subtle text-success rounded-pill">+Aktif</span>
            </div>
            <div class="text-muted small fw-medium">Total Pengguna</div>
            <div class="fs-3 fw-bold text-dark mono-num mt-1">{{ $stats['total_users'] }}</div>
            <a href="{{ route('admin.users') }}" class="d-inline-block mt-2 small fw-semibold text-decoration-none" style="color: #7e22ce;">
                Kelola pengguna &rarr;
            </a>
        </div>
    </div>

    <div class="col-sm-6 col-xl-3">
        <div class="kpi-card">
            <div class="d-flex justify-content-between align-items-start mb-3">
                <div class="kpi-icon" style="background: #dcfce7; color: #16a34a;">
                    <i class="bi bi-wallet2"></i>
                </div>
                <span class="badge bg-info-subtle text-info-emphasis rounded-pill">Wallet</span>
            </div>
            <div class="text-muted small fw-medium">Total Saldo Dompet</div>
            <div class="fs-4 fw-bold text-dark mono-num mt-1">Rp {{ number_format($stats['total_balance'], 0, ',', '.') }}</div>
            <a href="{{ route('admin.users') }}" class="d-inline-block mt-2 small fw-semibold text-decoration-none text-success">
                Top up saldo &rarr;
            </a>
        </div>
    </div>

    <div class="col-sm-6 col-xl-3">
        <div class="kpi-card">
            <div class="d-flex justify-content-between align-items-start mb-3">
                <div class="kpi-icon" style="background: #dbeafe; color: #2563eb;">
                    <i class="bi bi-graph-up-arrow"></i>
                </div>
                <span class="badge bg-light text-dark border rounded-pill">{{ $stats['total_transactions'] }} trx</span>
            </div>
            <div class="text-muted small fw-medium">Volume Transaksi Sukses</div>
            <div class="fs-4 fw-bold text-dark mono-num mt-1">Rp {{ number_format($stats['total_volume'], 0, ',', '.') }}</div>
            <a href="{{ route('admin.transactions') }}" class="d-inline-block mt-2 small fw-semibold text-decoration-none text-primary">
                Detail transaksi &rarr;
            </a>
        </div>
    </div>

    <div class="col-sm-6 col-xl-3">
        <div class="kpi-card">
            <div class="d-flex justify-content-between align-items-start mb-3">
                <div class="kpi-icon" style="background: #ffedd5; color: #d97706;">
                    <i class="bi bi-truck"></i>
                </div>
                <span class="badge bg-light text-dark border rounded-pill">{{ $stats['total_notifications'] }} notif</span>
            </div>
            <div class="text-muted small fw-medium">Pengiriman &amp; Notif</div>
            <div class="fs-3 fw-bold text-dark mono-num mt-1">{{ $stats['total_shipments'] }} Resi</div>
            <a href="{{ route('admin.shipments') }}" class="d-inline-block mt-2 small fw-semibold text-decoration-none text-warning-emphasis">
                Lacak ekspedisi &rarr;
            </a>
        </div>
    </div>
</div>

<!-- Analytics Row -->
<div class="row g-4 mb-4">
    <div class="col-lg-8">
        <div class="panel-card h-100">
            <div class="panel-header">
                <div>
                    <h6 class="fw-bold mb-0">Statistik Nominal Transaksi per Layanan</h6>
                    <small class="text-muted">Data langsung dari tabel <code>transactions</code></small>
                </div>
                <span class="badge badge-xema rounded-pill px-3 py-2">Live MySQL</span>
            </div>
            <div class="p-4" style="height: 290px;">
                <canvas id="volumeChart"></canvas>
            </div>
        </div>
    </div>

    <div class="col-lg-4">
        <div class="panel-card h-100">
            <div class="panel-header">
                <div>
                    <h6 class="fw-bold mb-0">Distribusi Layanan</h6>
                    <small class="text-muted">Persentase jumlah transaksi</small>
                </div>
            </div>
            <div class="p-4 d-flex align-items-center justify-content-center" style="height: 290px;">
                <canvas id="typeDoughnut"></canvas>
            </div>
        </div>
    </div>
</div>

<!-- Tables Row -->
<div class="row g-4">
    <div class="col-lg-8">
        <div class="panel-card">
            <div class="panel-header">
                <div>
                    <h6 class="fw-bold mb-0"><i class="bi bi-clock-history me-2" style="color: #7B1FA2;"></i>Transaksi Terbaru</h6>
                    <small class="text-muted">8 transaksi terakhir dari aplikasi mobile</small>
                </div>
                <a href="{{ route('admin.transactions') }}" class="btn btn-sm btn-outline-secondary rounded-pill px-3">Lihat Semua</a>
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
                                <td><span class="mono-num fw-semibold text-primary" style="font-size: 0.78rem;">{{ $tx->reference_no }}</span></td>
                                <td>
                                    <div class="d-flex align-items-center gap-2">
                                        <span class="avatar-circle" style="width: 30px; height: 30px; font-size: 0.7rem;">
                                            {{ strtoupper(substr($tx->user?->name ?? 'U', 0, 2)) }}
                                        </span>
                                        <span class="fw-medium">{{ $tx->user?->name ?? '-' }}</span>
                                    </div>
                                </td>
                                <td>
                                    <div class="fw-semibold text-dark">{{ $tx->title }}</div>
                                    @if ($tx->type === 'jual_emas' && isset($tx->metadata['grams']))
                                        <div class="text-muted" style="font-size: 0.74rem;">{{ number_format($tx->metadata['grams'], 4, ',', '.') }} gram</div>
                                    @endif
                                    <div class="text-muted" style="font-size: 0.74rem;">{{ strtoupper($tx->type) }} {{ $tx->target_number ? '• '.$tx->target_number : '' }}</div>
                                </td>
                                <td><span class="badge bg-light text-dark border fw-normal">{{ $tx->payment_method }}</span></td>
                                <td class="text-end fw-bold mono-num">Rp {{ number_format($tx->total_amount, 0, ',', '.') }}</td>
                                <td class="text-center">
                                    <span class="badge rounded-pill {{ $tx->status === 'success' ? 'bg-success-subtle text-success' : 'bg-warning-subtle text-warning-emphasis' }} px-3">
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
    </div>

    <div class="col-lg-4">
        <div class="panel-card h-100">
            <div class="panel-header">
                <div>
                    <h6 class="fw-bold mb-0"><i class="bi bi-bell-fill me-2" style="color: #7B1FA2;"></i>Log Push Notification</h6>
                    <small class="text-muted">Aktivitas Firebase Cloud Messaging</small>
                </div>
                <a href="{{ route('admin.notifications') }}" class="btn btn-sm btn-outline-secondary rounded-pill px-3">Kelola</a>
            </div>
            <div class="list-group list-group-flush">
                @forelse ($recentNotifications as $notif)
                    <div class="list-group-item px-3 py-3 border-light">
                        <div class="d-flex justify-content-between align-items-start gap-2">
                            <div class="fw-semibold small text-dark">{{ $notif->title }}</div>
                            <span class="badge rounded-pill {{ $notif->fcm_status === 'sent' ? 'bg-success-subtle text-success' : 'bg-secondary-subtle text-secondary' }}">
                                {{ $notif->fcm_status }}
                            </span>
                        </div>
                        <p class="text-muted mb-1 mt-1" style="font-size: 0.8rem;">{{ $notif->body }}</p>
                        <div class="text-muted" style="font-size: 0.72rem;">
                            <i class="bi bi-person me-1"></i>{{ $notif->user?->name ?? 'Broadcast Semua User' }}
                        </div>
                    </div>
                @empty
                    <div class="p-4 text-center text-muted small">Belum ada log notifikasi.</div>
                @endforelse
            </div>
        </div>
    </div>
</div>
@endsection

@push('scripts')
<script src="https://cdn.jsdelivr.net/npm/chart.js@4.4.4/dist/chart.umd.min.js"></script>
<script>
    const labels = @json($typeSummary->pluck('type')->map(fn($t) => strtoupper(str_replace('_', ' ', $t))));
    const totals = @json($typeSummary->pluck('total')->map(fn($v) => (int) $v));
    const counts = @json($typeSummary->pluck('count')->map(fn($v) => (int) $v));

    new Chart(document.getElementById('volumeChart'), {
        type: 'bar',
        data: {
            labels: labels.length ? labels : ['Belum ada data'],
            datasets: [{
                label: 'Total Nominal (Rp)',
                data: totals.length ? totals : [0],
                backgroundColor: ['#9333ea', '#c026d3', '#2563eb', '#10b981', '#f59e0b'],
                borderRadius: 10,
                maxBarThickness: 48
            }]
        },
        options: {
            responsive: true,
            maintainAspectRatio: false,
            plugins: { legend: { display: false } },
            scales: {
                y: {
                    beginAtZero: true,
                    grid: { color: '#f1f5f9' },
                    ticks: {
                        callback: (val) => 'Rp ' + Number(val).toLocaleString('id-ID')
                    }
                },
                x: { grid: { display: false } }
            }
        }
    });

    new Chart(document.getElementById('typeDoughnut'), {
        type: 'doughnut',
        data: {
            labels: labels.length ? labels : ['Kosong'],
            datasets: [{
                data: counts.length ? counts : [1],
                backgroundColor: ['#9333ea', '#c026d3', '#2563eb', '#10b981', '#f59e0b'],
                borderWidth: 0
            }]
        },
        options: {
            responsive: true,
            maintainAspectRatio: false,
            cutout: '66%',
            plugins: {
                legend: { position: 'bottom', labels: { boxWidth: 12, padding: 14 } }
            }
        }
    });
</script>
@endpush
