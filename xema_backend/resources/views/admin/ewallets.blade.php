@extends('admin.layouts.app')

@section('title', 'Direktori E-Wallet Uji')
@section('page_title', 'Direktori E-Wallet Sandbox')
@section('page_subtitle', 'Daftar nomor DANA, GoPay & ShopeePay uji coba yang diizinkan untuk validasi real-time di aplikasi')

@section('content')
<div class="row g-4">
    <div class="col-lg-4">
        <div class="panel-card p-4">
            <h6 class="fw-bold mb-1"><i class="bi bi-plus-circle-fill me-2" style="color: #7B1FA2;"></i>Tambah Akun E-Wallet Uji</h6>
            <p class="text-muted small mb-3">Nomor yang didaftarkan di sini akan terbaca sebagai akun aktif saat dicek dari aplikasi Xema. Nomor lain akan ditolak.</p>

            <form method="POST" action="{{ route('admin.ewallets.store') }}">
                @csrf
                <div class="mb-3">
                    <label class="form-label small fw-semibold">Merchant</label>
                    <select name="merchant" class="form-select" required>
                        <option value="DANA">DANA</option>
                        <option value="GoPay">GoPay</option>
                        <option value="ShopeePay">ShopeePay</option>
                    </select>
                </div>
                <div class="mb-3">
                    <label class="form-label small fw-semibold">Nomor HP (10–13 digit, awalan 08)</label>
                    <input type="text" name="phone" class="form-control" placeholder="082273013438" required maxlength="15">
                </div>
                <div class="mb-3">
                    <label class="form-label small fw-semibold">Nama Pemilik Akun</label>
                    <input type="text" name="account_name" class="form-control" placeholder="Contoh: Annisa Liandes" required maxlength="120">
                    <div class="form-text">Akan otomatis disamarkan memakai <code>xxx</code> di HP (mis. <code>Annxxx Liaxxxx</code>).</div>
                </div>
                <button type="submit" class="btn btn-xema w-100 rounded-3">
                    <i class="bi bi-save2 me-1"></i> Simpan ke Direktori Sandbox
                </button>
            </form>
        </div>
    </div>

    <div class="col-lg-8">
        <div class="panel-card">
            <div class="panel-header">
                <div>
                    <h6 class="fw-bold mb-0"><i class="bi bi-wallet2 me-2" style="color: #7B1FA2;"></i>Daftar Akun Terdaftar</h6>
                    <small class="text-muted">Untuk merchant <strong>Xema</strong>, aplikasi mengecek langsung ke tabel <code>users &amp; wallets</code>.</small>
                </div>
                <form method="GET" action="{{ route('admin.ewallets') }}" class="d-flex gap-2">
                    <select name="merchant" class="form-select form-select-sm" style="width: 140px;" onchange="this.form.submit()">
                        <option value="">Semua Merchant</option>
                        @foreach (['DANA', 'GoPay', 'ShopeePay'] as $m)
                            <option value="{{ $m }}" {{ $merchantFilter === $m ? 'selected' : '' }}>{{ $m }}</option>
                        @endforeach
                    </select>
                </form>
            </div>

            <div class="table-responsive">
                <table class="table table-hover align-middle mb-0">
                    <thead>
                        <tr>
                            <th>Merchant</th>
                            <th>Nomor HP</th>
                            <th>Nama Pemilik</th>
                            <th class="text-center">Status</th>
                            <th class="text-center">Aksi</th>
                        </tr>
                    </thead>
                    <tbody class="small">
                        @forelse ($accounts as $acct)
                            <tr>
                                <td><span class="badge badge-xema rounded-pill px-3">{{ $acct->merchant }}</span></td>
                                <td class="mono-num fw-semibold">{{ $acct->phone }}</td>
                                <td class="fw-semibold text-dark">{{ $acct->account_name }}</td>
                                <td class="text-center">
                                    <form method="POST" action="{{ route('admin.ewallets.toggle', $acct) }}" class="d-inline">
                                        @csrf
                                        <button type="submit" class="btn btn-sm rounded-pill {{ $acct->is_active ? 'btn-success' : 'btn-outline-secondary' }}">
                                            {{ $acct->is_active ? 'Aktif' : 'Nonaktif' }}
                                        </button>
                                    </form>
                                </td>
                                <td class="text-center">
                                    <form method="POST" action="{{ route('admin.ewallets.delete', $acct) }}" class="d-inline" onsubmit="return confirm('Hapus nomor ini dari direktori uji?');">
                                        @csrf
                                        @method('DELETE')
                                        <button type="submit" class="btn btn-sm btn-outline-danger rounded-pill px-3">
                                            <i class="bi bi-trash"></i>
                                        </button>
                                    </form>
                                </td>
                            </tr>
                        @empty
                            <tr><td colspan="5" class="text-center py-5 text-muted">Belum ada akun E-Wallet uji coba.</td></tr>
                        @endforelse
                    </tbody>
                </table>
            </div>
        </div>
    </div>
</div>
@endsection
