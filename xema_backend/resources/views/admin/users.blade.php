@extends('admin.layouts.app')

@section('title', 'Pengguna & Saldo')
@section('page_title', 'Pengguna & Dompet Xema')
@section('page_subtitle', 'Kelola akun pengguna, saldo dompet, poin loyalitas, dan investasi emas')

@section('content')
<!-- Kartu Ringkasan Pengguna & Dompet -->
<section class="row g-3 mb-4">
    <div class="col-md-4">
        <div class="subpage-stat-card stat-tone-purple">
            <div class="subpage-stat-label">Total Pengguna Terdaftar</div>
            <div class="subpage-stat-value mono-num">{{ $userStats['total'] }}</div>
            <div class="subpage-stat-meta">Akun aktif di aplikasi &amp; admin</div>
        </div>
    </div>
    <div class="col-md-4">
        <div class="subpage-stat-card stat-tone-teal">
            <div class="subpage-stat-label">Total Saldo Dompet</div>
            <div class="subpage-stat-value mono-num">Rp {{ number_format($userStats['total_balance'], 0, ',', '.') }}</div>
            <div class="subpage-stat-meta">Akumulasi seluruh dompet pengguna</div>
        </div>
    </div>
    <div class="col-md-4">
        <div class="subpage-stat-card stat-tone-indigo">
            <div class="subpage-stat-label">Total Emas &amp; Xema Poin</div>
            <div class="subpage-stat-value mono-num">{{ number_format($userStats['total_gold'], 4, ',', '.') }} g</div>
            <div class="subpage-stat-meta">{{ number_format($userStats['total_points'], 0, ',', '.') }} poin loyalitas</div>
        </div>
    </div>
</section>

<div class="panel-card">
    <div class="panel-header">
        <div>
            <h6 class="fw-bold mb-0 text-white">Daftar Akun &amp; Saldo</h6>
            <small class="text-muted">Pilih pengguna untuk melihat detail saldo atau menambahkan saldo langsung</small>
        </div>
        <form method="GET" action="{{ route('admin.users') }}" class="d-flex gap-2">
            <div class="input-group input-group-sm" style="width: 260px;">
                <span class="input-group-text bg-light"><i class="bi bi-search"></i></span>
                <input type="text" name="q" value="{{ $search }}" class="form-control" placeholder="Cari nama, email, atau nomor HP...">
            </div>
            <button class="btn btn-sm btn-xema px-3" type="submit">Cari</button>
            @if ($search !== '')
                <a href="{{ route('admin.users') }}" class="btn btn-sm btn-outline-light rounded-4 px-3">Reset</a>
            @endif
        </form>
    </div>

    <div class="table-responsive">
        <table class="table table-hover align-middle mb-0">
            <thead>
                <tr>
                    <th>Pengguna</th>
                    <th>Kontak</th>
                    <th>Metode Masuk</th>
                    <th class="text-end">Saldo Dompet</th>
                    <th class="text-end">Poin &amp; Emas</th>
                    <th class="text-center">Aksi</th>
                </tr>
            </thead>
            <tbody class="small">
                @forelse ($users as $u)
                    <tr>
                        <td>
                            <div class="d-flex align-items-center gap-3">
                                <span class="avatar-circle">{{ strtoupper(substr($u->name, 0, 2)) }}</span>
                                <div>
                                    <div class="fw-bold text-white">
                                        {{ $u->name }}
                                        <span class="badge rounded-pill {{ $u->role === 'admin' ? 'bg-dark text-white' : 'badge-xema' }} ms-1" style="font-size: 0.68rem;">
                                            {{ strtoupper($u->role) }}
                                        </span>
                                    </div>
                                    <div class="text-muted" style="font-size: 0.78rem;">ID #{{ $u->id }} &bull; {{ $u->email }}</div>
                                </div>
                            </div>
                        </td>
                        <td>
                            <div class="mono-num">{{ $u->phone ?? '-' }}</div>
                            <div class="text-muted text-truncate" style="max-width: 190px; font-size: 0.74rem;">{{ $u->address ?? 'Alamat belum diisi' }}</div>
                        </td>
                        <td>
                            <span class="badge rounded-pill {{ $u->auth_provider === 'google' ? 'bg-danger-subtle text-danger' : 'bg-info-subtle text-info-emphasis' }}">
                                <i class="bi {{ $u->auth_provider === 'google' ? 'bi-google' : 'bi-envelope-fill' }} me-1"></i>
                                {{ strtoupper($u->auth_provider) }}
                            </span>
                            <div class="text-muted mt-1" style="font-size: 0.72rem;">
                                {{ $u->firebase_uid ? 'Akun Terhubung' : 'Terdaftar Lokal' }}
                            </div>
                        </td>
                        <td class="text-end fw-bold text-success mono-num fs-6">
                            Rp {{ number_format($u->wallet?->balance ?? 0, 0, ',', '.') }}
                        </td>
                        <td class="text-end mono-num">
                            <div class="fw-semibold">{{ number_format($u->wallet?->xema_points ?? 0, 0, ',', '.') }} pts</div>
                            <div class="text-warning" style="font-size: 0.75rem;">{{ number_format($u->wallet?->gold_grams ?? 0, 4) }} g emas</div>
                        </td>
                        <td class="text-center">
                            <button type="button"
                                    class="btn btn-sm btn-outline-success rounded-pill px-3 fw-semibold"
                                    data-bs-toggle="modal"
                                    data-bs-target="#topupModal"
                                    data-user-name="{{ $u->name }}"
                                    data-action="{{ route('admin.users.topup', $u) }}">
                                <i class="bi bi-plus-circle me-1"></i> Top Up
                            </button>
                        </td>
                    </tr>
                @empty
                    <tr><td colspan="6" class="text-center py-5 text-muted">Belum ada data pengguna ditemukan.</td></tr>
                @endforelse
            </tbody>
        </table>
    </div>

    @if ($users->hasPages())
        <div class="p-3 border-top">{{ $users->links() }}</div>
    @endif
</div>

<!-- Bootstrap Modal Top Up Saldo Admin -->
<div class="modal fade" id="topupModal" tabindex="-1" aria-hidden="true">
    <div class="modal-dialog modal-dialog-centered">
        <div class="modal-content border-0 rounded-4 shadow">
            <div class="modal-header border-bottom">
                <h6 class="modal-title fw-bold"><i class="bi bi-cash-coin text-success me-2"></i>Top Up Saldo Pengguna</h6>
                <button type="button" class="btn-close" data-bs-dismiss="modal"></button>
            </div>
            <form method="POST" id="topupForm">
                @csrf
                <div class="modal-body">
                    <p class="small text-muted mb-3">Tambahkan saldo dompet Xema untuk: <strong class="text-white" id="topupUserName">-</strong></p>
                    <label class="form-label small fw-semibold text-white">Nominal Top Up (Rp)</label>
                    <input type="number" name="amount" class="form-control form-control-lg mono-num" min="1000" step="1000" value="100000" required>
                    <div class="form-text text-muted">Saldo langsung bertambah, tercatat sebagai riwayat top up, dan dikirim ke kotak masuk pengguna.</div>
                </div>
                <div class="modal-footer border-top">
                    <button type="button" class="btn btn-outline-light btn-sm rounded-4 px-3" data-bs-dismiss="modal">Batal</button>
                    <button type="submit" class="btn btn-xema px-4">Simpan &amp; Tambah Saldo</button>
                </div>
            </form>
        </div>
    </div>
</div>
@endsection

@push('scripts')
<script>
    const topupModal = document.getElementById('topupModal');
    topupModal.addEventListener('show.bs.modal', (event) => {
        const btn = event.relatedTarget;
        document.getElementById('topupUserName').textContent = btn.getAttribute('data-user-name');
        document.getElementById('topupForm').action = btn.getAttribute('data-action');
    });
</script>
@endpush
