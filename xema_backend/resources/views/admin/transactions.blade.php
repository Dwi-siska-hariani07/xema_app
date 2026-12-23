@extends('admin.layouts.app')

@section('title', 'Riwayat Transaksi')
@section('page_title', 'Riwayat Transaksi')
@section('page_subtitle', 'Pantau transaksi Pulsa, Kuota, PLN, Top Up, Tarik Tunai, dan status pembayaran Midtrans')

@section('content')
<!-- Kartu Ringkasan & Filter Cepat Status Transaksi -->
<section class="row g-3 mb-4">
    <div class="col-sm-6 col-xl-3">
        <a href="{{ route('admin.transactions') }}" class="subpage-stat-card stat-tone-purple {{ ($status ?? '') === '' ? 'is-selected' : '' }}">
            <div class="subpage-stat-label">Semua Transaksi</div>
            <div class="subpage-stat-value mono-num">{{ $txStats['total'] }}</div>
            <div class="subpage-stat-meta">Tampilkan seluruh riwayat &rarr;</div>
        </a>
    </div>
    <div class="col-sm-6 col-xl-3">
        <a href="{{ route('admin.transactions', ['status' => 'success']) }}" class="subpage-stat-card stat-tone-teal {{ ($status ?? '') === 'success' ? 'is-selected' : '' }}">
            <div class="subpage-stat-label">Transaksi Berhasil</div>
            <div class="subpage-stat-value mono-num">{{ $txStats['success'] }}</div>
            <div class="subpage-stat-meta">Filter status sukses &rarr;</div>
        </a>
    </div>
    <div class="col-sm-6 col-xl-3">
        <a href="{{ route('admin.transactions', ['status' => 'pending']) }}" class="subpage-stat-card stat-tone-indigo {{ ($status ?? '') === 'pending' ? 'is-selected' : '' }}">
            <div class="subpage-stat-label">Menunggu Pembayaran</div>
            <div class="subpage-stat-value mono-num">{{ $txStats['pending'] }}</div>
            <div class="subpage-stat-meta">Filter transaksi pending &rarr;</div>
        </a>
    </div>
    <div class="col-sm-6 col-xl-3">
        <a href="{{ route('admin.transactions', ['status' => 'failed']) }}" class="subpage-stat-card stat-tone-berry {{ ($status ?? '') === 'failed' ? 'is-selected' : '' }}">
            <div class="subpage-stat-label">Transaksi Gagal</div>
            <div class="subpage-stat-value mono-num">{{ $txStats['failed'] }}</div>
            <div class="subpage-stat-meta">Filter transaksi gagal &rarr;</div>
        </a>
    </div>
</section>

<div class="panel-card">
    <div class="panel-header">
        <div>
            <h6 class="fw-bold mb-0 text-white">Daftar Transaksi</h6>
            <small class="text-muted">Seluruh riwayat pembayaran layanan dan sinkronisasi status gateway</small>
        </div>
        <form method="GET" action="{{ route('admin.transactions') }}" class="d-flex flex-wrap align-items-center gap-2">
            @if (! empty($userId))
                <input type="hidden" name="user_id" value="{{ $userId }}">
            @endif
            <select name="type" class="form-select form-select-sm" style="width: auto;">
                <option value="">Semua Layanan</option>
                @foreach (['pulsa','kuota','pln','game','topup','tarik_tunai','transfer','ewallet','beli_emas','jual_emas'] as $t)
                    <option value="{{ $t }}" {{ $type === $t ? 'selected' : '' }}>{{ strtoupper(str_replace('_', ' ', $t)) }}</option>
                @endforeach
            </select>
            <select name="status" class="form-select form-select-sm" style="width: auto;">
                <option value="">Semua Status</option>
                @foreach (['pending' => 'Pending', 'success' => 'Success', 'failed' => 'Failed'] as $sVal => $sLabel)
                    <option value="{{ $sVal }}" {{ ($status ?? '') === $sVal ? 'selected' : '' }}>{{ $sLabel }}</option>
                @endforeach
            </select>
            <select name="gateway" class="form-select form-select-sm" style="width: auto;">
                <option value="">Semua Jalur</option>
                <option value="midtrans" {{ ($gateway ?? '') === 'midtrans' ? 'selected' : '' }}>Via Midtrans</option>
            </select>
            <input type="date" name="date_from" value="{{ $dateFrom ?? '' }}" class="form-control form-control-sm" style="width: auto;" title="Dari Tanggal" aria-label="Dari Tanggal">
            <input type="date" name="date_to" value="{{ $dateTo ?? '' }}" class="form-control form-control-sm" style="width: auto;" title="Sampai Tanggal" aria-label="Sampai Tanggal">
            <input type="text" name="q" value="{{ $search }}" class="form-control form-control-sm" style="width: 190px;" placeholder="Cari referensi / nomor / judul...">
            <button type="submit" class="btn btn-sm btn-xema px-3">Filter</button>
            @if ($type !== '' || ($status ?? '') !== '' || ($gateway ?? '') !== '' || ($dateFrom ?? '') !== '' || ($dateTo ?? '') !== '' || ($userId ?? '') !== '' || $search !== '')
                <a href="{{ route('admin.transactions') }}" class="btn btn-sm btn-outline-light rounded-4 px-3">Reset</a>
            @endif
            <a href="{{ route('admin.transactions.export', request()->query()) }}" class="btn btn-sm btn-outline-success rounded-4 px-3" title="Unduh Laporan CSV">
                <i class="bi bi-download me-1"></i>Unduh CSV
            </a>
        </form>
    </div>

    <div class="table-responsive">
        <table class="table table-hover align-middle mb-0">
            <thead>
                <tr>
                    <th>Referensi &amp; Waktu</th>
                    <th>Pengguna</th>
                    <th>Detail Layanan</th>
                    <th>Tujuan / Provider</th>
                    <th>Metode Bayar</th>
                    <th class="text-end">Total</th>
                    <th class="text-center">Status &amp; Gateway</th>
                </tr>
            </thead>
            <tbody class="small">
                @forelse ($transactions as $tx)
                    <tr>
                        <td>
                            <div class="mono-num fw-semibold text-primary" style="font-size: 0.78rem;">{{ $tx->reference_no }}</div>
                            <div class="text-muted" style="font-size: 0.72rem;">{{ $tx->created_at?->format('d M Y, H:i') }}</div>
                        </td>
                        <td class="fw-medium">{{ $tx->user?->name ?? '-' }}</td>
                        <td>
                            <span class="badge badge-xema rounded-pill mb-1">{{ strtoupper(str_replace('_', ' ', $tx->type)) }}</span>
                            <div class="fw-semibold text-dark">{{ $tx->title }}</div>
                            @if ($tx->type === 'jual_emas' && isset($tx->metadata['grams']))
                                <div class="text-muted">{{ number_format($tx->metadata['grams'], 4, ',', '.') }} gram</div>
                            @endif
                            @if (! empty($tx->metadata['token_stroom']))
                                <div class="mono-num text-primary fw-semibold mt-1" style="font-size: 0.74rem;">Token: {{ $tx->metadata['token_stroom'] }}</div>
                            @endif
                            @if (! empty($tx->metadata['nomor_referensi']))
                                <div class="mono-num text-muted" style="font-size: 0.72rem;">Ref PLN: {{ $tx->metadata['nomor_referensi'] }}</div>
                            @endif
                        </td>
                        <td>
                            <div class="mono-num">{{ $tx->target_number ?? '-' }}</div>
                            <div class="text-muted" style="font-size: 0.74rem;">{{ $tx->provider ?? '-' }}</div>
                        </td>
                        <td><span class="badge bg-light text-dark border fw-normal">{{ $tx->payment_method }}</span></td>
                        <td class="text-end mono-num">
                            <div class="fw-bold text-dark">Rp {{ number_format($tx->total_amount, 0, ',', '.') }}</div>
                            @if ($tx->admin_fee > 0)
                                <div class="text-muted" style="font-size: 0.7rem;">Admin: Rp {{ number_format($tx->admin_fee, 0, ',', '.') }}</div>
                            @endif
                        </td>
                        <td class="text-center">
                            @if ($tx->status === 'pending')
                                <span class="badge rounded-pill bg-warning-subtle text-warning-emphasis px-3">
                                    MENUNGGU PEMBAYARAN
                                </span>
                                @if (! $tx->payment_gateway_url && ! empty($tx->metadata['virtual_account']))
                                    <div class="mono-num text-muted mt-1" style="font-size: 0.72rem;">
                                        VA/Kode: {{ $tx->metadata['virtual_account'] }}
                                    </div>
                                @endif
                                <div class="d-flex flex-wrap justify-content-center gap-1 mt-2">
                                    @if ($tx->payment_gateway_url)
                                        <form method="POST" action="{{ route('admin.transactions.sync', $tx) }}" class="d-inline">
                                            @csrf
                                            <button type="submit" class="btn btn-sm btn-outline-primary rounded-pill px-3" style="font-size: 0.74rem;">
                                                <i class="bi bi-arrow-repeat me-1"></i>Sync Midtrans
                                            </button>
                                        </form>
                                    @endif
                                    <form method="POST" action="{{ route('admin.transactions.confirm', $tx) }}" class="d-inline" onsubmit="return confirm('Tandai transaksi ini lunas secara manual?');">
                                        @csrf
                                        <button type="submit" class="btn btn-sm btn-success rounded-pill px-3" style="font-size: 0.74rem;">
                                            <i class="bi bi-check2-circle me-1"></i>Tandai Lunas
                                        </button>
                                    </form>
                                </div>
                            @else
                                <span class="badge rounded-pill {{ $tx->status === 'success' ? 'bg-success-subtle text-success' : 'bg-danger-subtle text-danger' }} px-3">
                                    {{ strtoupper($tx->status) }}
                                </span>
                            @endif
                            @if ($tx->payment_gateway_url)
                                <div class="mt-1">
                                    <a href="{{ $tx->payment_gateway_url }}" target="_blank" class="badge bg-primary-subtle text-primary text-decoration-none">
                                        <i class="bi bi-box-arrow-up-right me-1"></i>Link Pembayaran
                                    </a>
                                </div>
                            @endif
                        </td>
                    </tr>
                @empty
                    <tr><td colspan="7" class="text-center py-5 text-muted">Belum ada transaksi sesuai filter.</td></tr>
                @endforelse
            </tbody>
        </table>
    </div>

    @if ($transactions->hasPages())
        <div class="p-3 border-top">{{ $transactions->links() }}</div>
    @endif
</div>
@endsection
