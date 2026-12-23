@extends('admin.layouts.app')

@section('title', 'Riwayat Notifikasi')
@section('page_title', 'Riwayat Notifikasi')
@section('page_subtitle', 'Pantau seluruh riwayat notifikasi dan kelola pengiriman pesan ke kotak masuk pengguna')

@section('content')
<!-- Kartu Ringkasan Pengiriman Notifikasi -->
<section class="row g-3 mb-4">
    <div class="col-md-4">
        <div class="subpage-stat-card stat-tone-purple">
            <div class="subpage-stat-label">Total Riwayat Notifikasi</div>
            <div class="subpage-stat-value mono-num">{{ $notifStats['total'] }}</div>
            <div class="subpage-stat-meta">Seluruh pesan yang pernah dicatat</div>
        </div>
    </div>
    <div class="col-md-4">
        <div class="subpage-stat-card stat-tone-teal">
            <div class="subpage-stat-label">Terkirim ke Perangkat</div>
            <div class="subpage-stat-value mono-num">{{ $notifStats['sent'] }}</div>
            <div class="subpage-stat-meta">Pemberitahuan aktif ke pengguna</div>
        </div>
    </div>
    <div class="col-md-4">
        <div class="subpage-stat-card stat-tone-berry">
            <div class="subpage-stat-label">Kotak Masuk &amp; Broadcast</div>
            <div class="subpage-stat-value mono-num">{{ $notifStats['inbox'] }}</div>
            <div class="subpage-stat-meta">Tersedia di kotak masuk aplikasi</div>
        </div>
    </div>
</section>

<div class="panel-card">
    <div class="panel-header">
        <div>
            <h6 class="fw-bold mb-0 text-white">Daftar Riwayat Notifikasi</h6>
            <small class="text-muted">Seluruh pesan dan pemberitahuan yang telah dikirim ke pengguna</small>
        </div>
        <button
            type="button"
            class="btn btn-xema d-inline-flex align-items-center gap-2 px-3"
            data-bs-toggle="modal"
            data-bs-target="#createNotificationModal"
            title="Buat Notifikasi Baru"
            aria-label="Buat Notifikasi Baru"
        >
            <i class="bi bi-plus-lg"></i>
            <span>Buat Notifikasi</span>
        </button>
    </div>

    <div class="table-responsive">
        <table class="table table-hover align-middle mb-0">
            <thead>
                <tr>
                    <th>Target</th>
                    <th>Judul &amp; Pesan</th>
                    <th>Kategori</th>
                    <th class="text-center">Pengiriman</th>
                    <th class="text-center">Status Baca</th>
                    <th>Waktu</th>
                </tr>
            </thead>
            <tbody class="small">
                @forelse ($notifications as $n)
                    @php
                        $statusLabel = match ($n->fcm_status) {
                            'sent' => 'Terkirim',
                            'inbox_only' => 'Kotak Masuk',
                            'simulated' => 'Tersimpan',
                            default => 'Gagal',
                        };
                        $statusClass = match ($n->fcm_status) {
                            'sent' => 'bg-success-subtle text-success',
                            'inbox_only' => 'badge-xema',
                            'simulated' => 'bg-info-subtle text-info-emphasis',
                            default => 'bg-danger-subtle text-danger',
                        };
                    @endphp
                    <tr>
                        <td class="fw-medium">{{ $n->user?->name ?? 'Semua Pengguna' }}</td>
                        <td>
                            <div class="fw-bold text-white">{{ $n->title }}</div>
                            <div class="text-muted" style="font-size: 0.78rem;">{{ $n->body }}</div>
                        </td>
                        <td><span class="badge badge-xema rounded-pill">{{ strtoupper($n->type) }}</span></td>
                        <td class="text-center">
                            <span class="badge rounded-pill {{ $statusClass }} px-3">
                                {{ $statusLabel }}
                            </span>
                        </td>
                        <td class="text-center">
                            <span class="badge rounded-pill {{ $n->is_read ? 'bg-success-subtle text-success' : 'bg-warning-subtle text-warning-emphasis' }} px-3">
                                {{ $n->is_read ? 'Sudah Dibaca' : 'Belum Dibaca' }}
                            </span>
                        </td>
                        <td class="text-muted mono-num" style="font-size: 0.74rem;">{{ $n->created_at?->format('d M Y, H:i') }}</td>
                    </tr>
                @empty
                    <tr><td colspan="6" class="text-center py-5 text-muted">Belum ada riwayat notifikasi.</td></tr>
                @endforelse
            </tbody>
        </table>
    </div>

    @if ($notifications->hasPages())
        <div class="p-3 border-top">{{ $notifications->links() }}</div>
    @endif
</div>

<!-- Jendela Modal Buat Notifikasi -->
<div class="modal fade" id="createNotificationModal" tabindex="-1" aria-labelledby="createNotificationModalLabel" aria-hidden="true">
    <div class="modal-dialog modal-dialog-centered">
        <div class="modal-content rounded-4 shadow">
            <div class="modal-header">
                <div>
                    <h6 class="modal-title fw-bold text-white mb-0" id="createNotificationModalLabel">Buat Notifikasi Baru</h6>
                    <small class="text-muted">Kirim pemberitahuan ke kotak masuk pengguna</small>
                </div>
                <button type="button" class="btn-close" data-bs-dismiss="modal" aria-label="Tutup"></button>
            </div>
            <form method="POST" action="{{ route('admin.notifications.send') }}">
                @csrf
                <div class="modal-body p-4">
                    <div class="mb-3">
                        <label for="notifUserId" class="form-label small fw-semibold text-white">Target Pengguna</label>
                        <select id="notifUserId" name="user_id" class="form-select">
                            <option value="">Semua Pengguna (Kotak Masuk)</option>
                            @foreach ($users as $u)
                                <option value="{{ $u->id }}" @selected(old('user_id') == $u->id)>
                                    {{ $u->name }} &mdash; {{ $u->email }}
                                </option>
                            @endforeach
                        </select>
                    </div>
                    <div class="mb-3">
                        <label for="notifType" class="form-label small fw-semibold text-white">Kategori</label>
                        <select id="notifType" name="type" class="form-select">
                            <option value="promo" @selected(old('type') === 'promo')>Promo</option>
                            <option value="transaction" @selected(old('type') === 'transaction')>Transaksi</option>
                            <option value="system" @selected(old('type') === 'system')>Sistem</option>
                        </select>
                    </div>
                    <div class="mb-3">
                        <label for="notifTitle" class="form-label small fw-semibold text-white">Judul Notifikasi</label>
                        <input id="notifTitle" type="text" name="title" value="{{ old('title') }}" class="form-control" placeholder="Masukkan judul notifikasi" required maxlength="120">
                    </div>
                    <div class="mb-1">
                        <label for="notifBody" class="form-label small fw-semibold text-white">Isi Pesan</label>
                        <textarea id="notifBody" name="body" rows="4" class="form-control" placeholder="Tulis isi pesan notifikasi untuk pengguna..." required maxlength="500">{{ old('body') }}</textarea>
                    </div>
                </div>
                <div class="modal-footer">
                    <button type="button" class="btn btn-outline-light btn-sm rounded-4 px-3" data-bs-dismiss="modal">Batal</button>
                    <button type="submit" class="btn btn-xema px-4">Kirim Notifikasi</button>
                </div>
            </form>
        </div>
    </div>
</div>
@endsection

@if ($errors->hasAny(['user_id', 'type', 'title', 'body']))
@push('scripts')
<script>
    document.addEventListener('DOMContentLoaded', () => {
        const modalEl = document.getElementById('createNotificationModal');
        if (modalEl && window.bootstrap) {
            bootstrap.Modal.getOrCreateInstance(modalEl).show();
        }
    });
</script>
@endpush
@endif
