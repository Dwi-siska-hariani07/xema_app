@extends('admin.layouts.app')

@section('title', 'Pengguna & Saldo')
@section('page_title', 'Pengguna & Dompet Xema')
@section('page_subtitle', 'Manajemen akun Firebase Auth, saldo dompet, poin loyalitas, dan investasi emas')

@section('content')
<div class="panel-card">
    <div class="panel-header">
        <div>
            <h6 class="fw-bold mb-0"><i class="bi bi-people-fill me-2" style="color: #7B1FA2;"></i>Daftar Akun &amp; Saldo</h6>
            <small class="text-muted">Menampilkan data dari tabel <code>users</code> &amp; <code>wallets</code></small>
        </div>
        <form method="GET" action="{{ route('admin.users') }}" class="d-flex gap-2">
            <div class="input-group input-group-sm" style="width: 260px;">
                <span class="input-group-text bg-light"><i class="bi bi-search"></i></span>
                <input type="text" name="q" value="{{ $search }}" class="form-control" placeholder="Cari nama, email, atau HP...">
            </div>
            <button class="btn btn-sm btn-xema rounded-3 px-3" type="submit">Cari</button>
        </form>
    </div>

    <div class="table-responsive">
        <table class="table table-hover align-middle mb-0">
            <thead>
                <tr>
                    <th>Pengguna</th>
                    <th>Kontak</th>
                    <th>Firebase Auth</th>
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
                                    <div class="fw-bold text-dark">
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
                            <div class="text-muted mono-num mt-1" style="font-size: 0.7rem;">
                                {{ $u->firebase_uid ? 'UID: ' . Str::limit($u->firebase_uid, 14) : 'UID: Belum sinkron' }}
                            </div>
                            @if ($u->face_verified_at)
                                <span class="badge rounded-pill bg-success-subtle text-success mt-1" style="font-size: 0.66rem;">
                                    <i class="bi bi-person-check-fill me-1"></i>Wajah Terverifikasi
                                </span>
                            @endif
                        </td>
                        <td class="text-end fw-bold text-success mono-num fs-6">
                            Rp {{ number_format($u->wallet?->balance ?? 0, 0, ',', '.') }}
                        </td>
                        <td class="text-end mono-num">
                            <div class="fw-semibold">{{ number_format($u->wallet?->xema_points ?? 0, 0, ',', '.') }} pts</div>
                            <div class="text-warning-emphasis" style="font-size: 0.75rem;">{{ number_format($u->wallet?->gold_grams ?? 0, 4) }} g emas</div>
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
                    <p class="small text-muted mb-3">Tambahkan saldo dompet Xema untuk: <strong class="text-dark" id="topupUserName">-</strong></p>
                    <label class="form-label small fw-semibold">Nominal Top Up (Rp)</label>
                    <input type="number" name="amount" class="form-control form-control-lg mono-num" min="1000" step="1000" value="100000" required>
                    <div class="form-text">Transaksi akan dicatat otomatis dan mengirim Push Notification FCM ke HP pengguna.</div>
                </div>
                <div class="modal-footer border-top">
                    <button type="button" class="btn btn-light rounded-3" data-bs-dismiss="modal">Batal</button>
                    <button type="submit" class="btn btn-success rounded-3 px-4 fw-semibold">Simpan &amp; Tambah Saldo</button>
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
