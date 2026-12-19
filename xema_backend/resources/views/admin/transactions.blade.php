@extends('admin.layouts.app')

@section('title', 'Riwayat Transaksi')
@section('page_title', 'Riwayat Transaksi')
@section('page_subtitle', 'Log seluruh transaksi Pulsa, Kuota, PLN, Top Up, Tarik Tunai & Midtrans Sandbox')

@section('content')
<div class="panel-card">
    <div class="panel-header">
        <div>
            <h6 class="fw-bold mb-0"><i class="bi bi-receipt-cutoff me-2" style="color: #7B1FA2;"></i>Daftar Transaksi</h6>
            <small class="text-muted">Menampilkan data tabel <code>transactions</code></small>
        </div>
        <form method="GET" action="{{ route('admin.transactions') }}" class="d-flex flex-wrap gap-2">
            <select name="type" class="form-select form-select-sm" style="width: auto;">
                <option value="">Semua Layanan</option>
                @foreach (['pulsa','kuota','pln','topup','tarik_tunai','transfer','ewallet','jual_emas'] as $t)
                    <option value="{{ $t }}" {{ $type === $t ? 'selected' : '' }}>{{ strtoupper(str_replace('_', ' ', $t)) }}</option>
                @endforeach
            </select>
            <input type="text" name="q" value="{{ $search }}" class="form-control form-control-sm" style="width: 210px;" placeholder="Cari referensi / nomor / judul...">
            <button type="submit" class="btn btn-sm btn-xema rounded-3 px-3">Filter</button>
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
                                @if (! empty($tx->metadata['virtual_account']))
                                    <div class="mono-num text-muted mt-1" style="font-size: 0.72rem;">
                                        VA/Kode: {{ $tx->metadata['virtual_account'] }}
                                    </div>
                                @endif
                                <form method="POST" action="{{ route('admin.transactions.confirm', $tx) }}" class="mt-2">
                                    @csrf
                                    <button type="submit" class="btn btn-sm btn-success rounded-pill px-3" style="font-size: 0.74rem;">
                                        <i class="bi bi-check2-circle me-1"></i>Tandai Lunas
                                    </button>
                                </form>
                            @else
                                <span class="badge rounded-pill {{ $tx->status === 'success' ? 'bg-success-subtle text-success' : 'bg-danger-subtle text-danger' }} px-3">
                                    {{ strtoupper($tx->status) }}
                                </span>
                            @endif
                            @if ($tx->payment_gateway_url)
                                <div class="mt-1">
                                    <a href="{{ $tx->payment_gateway_url }}" target="_blank" class="badge bg-primary-subtle text-primary text-decoration-none">
                                        <i class="bi bi-box-arrow-up-right me-1"></i>Midtrans Snap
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
