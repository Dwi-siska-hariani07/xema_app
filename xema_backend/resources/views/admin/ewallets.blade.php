@extends('admin.layouts.app')

@section('title', 'Direktori E-Wallet')
@section('page_title', 'Direktori E-Wallet')
@section('page_subtitle', 'Kelola daftar akun DANA, GoPay, dan ShopeePay yang digunakan untuk pengecekan nama tujuan di aplikasi')

@section('content')
<!-- Kartu Ringkasan & Filter Cepat per Merchant -->
<section class="row g-3 mb-4">
    <div class="col-sm-6 col-xl-3">
        <a href="{{ route('admin.ewallets') }}" class="subpage-stat-card stat-tone-purple {{ $merchantFilter === '' ? 'is-selected' : '' }}">
            <div class="subpage-stat-label">Total Akun Terdaftar</div>
            <div class="subpage-stat-value mono-num">{{ $merchantStats['total'] }}</div>
            <div class="subpage-stat-meta">{{ $merchantStats['active'] }} status aktif</div>
        </a>
    </div>
    <div class="col-sm-6 col-xl-3">
        <a href="{{ route('admin.ewallets', ['merchant' => 'DANA']) }}" class="subpage-stat-card stat-tone-teal {{ $merchantFilter === 'DANA' ? 'is-selected' : '' }}">
            <div class="subpage-stat-label">Direktori DANA</div>
            <div class="subpage-stat-value mono-num">{{ $merchantStats['dana'] }}</div>
            <div class="subpage-stat-meta">Klik untuk filter DANA &rarr;</div>
        </a>
    </div>
    <div class="col-sm-6 col-xl-3">
        <a href="{{ route('admin.ewallets', ['merchant' => 'GoPay']) }}" class="subpage-stat-card stat-tone-indigo {{ $merchantFilter === 'GoPay' ? 'is-selected' : '' }}">
            <div class="subpage-stat-label">Direktori GoPay</div>
            <div class="subpage-stat-value mono-num">{{ $merchantStats['gopay'] }}</div>
            <div class="subpage-stat-meta">Klik untuk filter GoPay &rarr;</div>
        </a>
    </div>
    <div class="col-sm-6 col-xl-3">
        <a href="{{ route('admin.ewallets', ['merchant' => 'ShopeePay']) }}" class="subpage-stat-card stat-tone-berry {{ $merchantFilter === 'ShopeePay' ? 'is-selected' : '' }}">
            <div class="subpage-stat-label">Direktori ShopeePay</div>
            <div class="subpage-stat-value mono-num">{{ $merchantStats['shopeepay'] }}</div>
            <div class="subpage-stat-meta">Klik untuk filter ShopeePay &rarr;</div>
        </a>
    </div>
</section>

<div class="panel-card">
    <div class="panel-header">
        <div>
            <h6 class="fw-bold mb-0 text-white">Daftar Akun E-Wallet</h6>
            <small class="text-muted">Nomor aktif di daftar ini akan menampilkan nama pemilik sesuai data admin saat diverifikasi di aplikasi</small>
        </div>
        <div class="d-flex flex-wrap align-items-center gap-2">
            <form method="GET" action="{{ route('admin.ewallets') }}" class="d-flex gap-2">
                <select name="merchant" class="form-select form-select-sm" style="width: 155px;" onchange="this.form.submit()">
                    <option value="">Semua Merchant</option>
                    @foreach (['DANA', 'GoPay', 'ShopeePay'] as $m)
                        <option value="{{ $m }}" {{ $merchantFilter === $m ? 'selected' : '' }}>{{ $m }}</option>
                    @endforeach
                </select>
            </form>
            <button
                type="button"
                class="btn btn-xema d-inline-flex align-items-center gap-2 px-3"
                data-bs-toggle="modal"
                data-bs-target="#createEwalletModal"
                title="Tambah Akun E-Wallet"
                aria-label="Tambah Akun E-Wallet"
            >
                <i class="bi bi-plus-lg"></i>
                <span>Tambah Akun</span>
            </button>
        </div>
    </div>

    <div class="table-responsive">
        <table class="table table-hover align-middle mb-0">
            <thead>
                <tr>
                    <th>Merchant</th>
                    <th>Nomor Handphone</th>
                    <th>Nama Pemilik</th>
                    <th class="text-center">Status</th>
                    <th class="text-center">Aksi</th>
                </tr>
            </thead>
            <tbody class="small">
                @forelse ($accounts as $acct)
                    @php
                        $merchantBadgeClass = match ($acct->merchant) {
                            'DANA' => 'bg-info-subtle text-info-emphasis',
                            'GoPay' => 'bg-success-subtle text-success',
                            'ShopeePay' => 'bg-warning-subtle text-warning-emphasis',
                            default => 'badge-xema',
                        };
                    @endphp
                    <tr>
                        <td><span class="badge rounded-pill {{ $merchantBadgeClass }} px-3">{{ $acct->merchant }}</span></td>
                        <td class="mono-num fw-semibold">{{ $acct->phone }}</td>
                        <td class="fw-semibold text-white">{{ $acct->account_name }}</td>
                        <td class="text-center">
                            <form method="POST" action="{{ route('admin.ewallets.toggle', $acct) }}" class="d-inline">
                                @csrf
                                <button type="submit" class="btn btn-sm rounded-pill px-3 {{ $acct->is_active ? 'btn-success' : 'btn-outline-secondary' }}">
                                    {{ $acct->is_active ? 'Aktif' : 'Nonaktif' }}
                                </button>
                            </form>
                        </td>
                        <td class="text-center">
                            <form method="POST" action="{{ route('admin.ewallets.delete', $acct) }}" class="d-inline" onsubmit="return confirm('Hapus akun ini dari direktori E-Wallet?');">
                                @csrf
                                @method('DELETE')
                                <button type="submit" class="btn btn-sm btn-outline-danger rounded-pill px-3" title="Hapus akun">
                                    <i class="bi bi-trash"></i>
                                </button>
                            </form>
                        </td>
                    </tr>
                @empty
                    <tr><td colspan="5" class="text-center py-5 text-muted">Belum ada akun E-Wallet terdaftar.</td></tr>
                @endforelse
            </tbody>
        </table>
    </div>
</div>

<!-- Jendela Modal Tambah Akun E-Wallet -->
<div class="modal fade" id="createEwalletModal" tabindex="-1" aria-labelledby="createEwalletModalLabel" aria-hidden="true">
    <div class="modal-dialog modal-dialog-centered">
        <div class="modal-content rounded-4 shadow">
            <div class="modal-header">
                <div>
                    <h6 class="modal-title fw-bold text-white mb-0" id="createEwalletModalLabel">Tambah Akun E-Wallet</h6>
                    <small class="text-muted">Daftarkan nomor tujuan DANA, GoPay, atau ShopeePay baru</small>
                </div>
                <button type="button" class="btn-close" data-bs-dismiss="modal" aria-label="Tutup"></button>
            </div>
            <form method="POST" action="{{ route('admin.ewallets.store') }}">
                @csrf
                <div class="modal-body p-4">
                    <div class="mb-3">
                        <label for="ewalletMerchant" class="form-label small fw-semibold text-white">Merchant</label>
                        <select id="ewalletMerchant" name="merchant" class="form-select" required>
                            <option value="DANA" @selected(old('merchant') === 'DANA')>DANA</option>
                            <option value="GoPay" @selected(old('merchant') === 'GoPay')>GoPay</option>
                            <option value="ShopeePay" @selected(old('merchant') === 'ShopeePay')>ShopeePay</option>
                        </select>
                    </div>
                    <div class="mb-3">
                        <label for="ewalletPhone" class="form-label small fw-semibold text-white">Nomor Handphone (10&ndash;13 digit)</label>
                        <input id="ewalletPhone" type="text" name="phone" value="{{ old('phone') }}" class="form-control mono-num" placeholder="08xxxxxxxxxx" required maxlength="15">
                    </div>
                    <div class="mb-1">
                        <label for="ewalletAccountName" class="form-label small fw-semibold text-white">Nama Pemilik Akun</label>
                        <input id="ewalletAccountName" type="text" name="account_name" value="{{ old('account_name') }}" class="form-control" placeholder="Masukkan nama lengkap pemilik" required maxlength="120">
                        <div class="form-text text-muted mt-1">Nama akan disamarkan otomatis saat ditampilkan di aplikasi pengguna.</div>
                    </div>
                </div>
                <div class="modal-footer">
                    <button type="button" class="btn btn-outline-light btn-sm rounded-4 px-3" data-bs-dismiss="modal">Batal</button>
                    <button type="submit" class="btn btn-xema px-4">Simpan Akun</button>
                </div>
            </form>
        </div>
    </div>
</div>
@endsection

@if ($errors->hasAny(['merchant', 'phone', 'account_name']))
@push('scripts')
<script>
    document.addEventListener('DOMContentLoaded', () => {
        const modalEl = document.getElementById('createEwalletModal');
        if (modalEl && window.bootstrap) {
            bootstrap.Modal.getOrCreateInstance(modalEl).show();
        }
    });
</script>
@endpush
@endif
