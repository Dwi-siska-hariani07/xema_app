@extends('admin.layouts.app')

@section('title', 'Push Notification')
@section('page_title', 'Push Notification (Firebase FCM)')
@section('page_subtitle', 'Kirim notifikasi real-time ke perangkat HP pengguna dan pantau riwayat pengiriman')

@section('content')
<div class="row g-4">
    <div class="col-lg-4">
        <div class="panel-card">
            <div class="panel-header">
                <div>
                    <h6 class="fw-bold mb-0"><i class="bi bi-send-fill me-2" style="color: #7B1FA2;"></i>Kirim Push Notification</h6>
                    <small class="text-muted">Mengirim via Firebase Cloud Messaging HTTP v1</small>
                </div>
            </div>
            <div class="p-4">
                <form method="POST" action="{{ route('admin.notifications.send') }}">
                    @csrf
                    <div class="mb-3">
                        <label class="form-label small fw-semibold">Target Pengguna</label>
                        <select name="user_id" class="form-select form-select-sm rounded-3">
                            <option value="">Inbox Semua Pengguna</option>
                            @foreach ($users as $u)
                                <option value="{{ $u->id }}">
                                    {{ $u->name }} ({{ $u->fcm_token ? 'Token FCM tersedia' : 'Inbox saja' }})
                                </option>
                            @endforeach
                        </select>
                    </div>
                    <div class="mb-3">
                        <label class="form-label small fw-semibold">Kategori</label>
                        <select name="type" class="form-select form-select-sm rounded-3">
                            <option value="promo">Promo</option>
                            <option value="transaction">Transaksi</option>
                            <option value="system">Sistem</option>
                        </select>
                    </div>
                    <div class="mb-3">
                        <label class="form-label small fw-semibold">Judul Notifikasi</label>
                        <input type="text" name="title" class="form-control form-control-sm rounded-3" placeholder="Contoh: Promo Cashback Pulsa 10%!" required>
                    </div>
                    <div class="mb-3">
                        <label class="form-label small fw-semibold">Isi Pesan</label>
                        <textarea name="body" rows="4" class="form-control form-control-sm rounded-3" placeholder="Tulis pesan singkat yang muncul di layar HP..." required></textarea>
                    </div>
                    <button type="submit" class="btn btn-xema btn-sm w-100 rounded-3 py-2">
                        <i class="bi bi-bell-fill me-1"></i> Kirim Sekarang
                    </button>
                </form>
            </div>
        </div>
    </div>

    <div class="col-lg-8">
        <div class="panel-card">
            <div class="panel-header">
                <div>
                    <h6 class="fw-bold mb-0"><i class="bi bi-list-ul me-2" style="color: #7B1FA2;"></i>Riwayat Pengiriman Notifikasi</h6>
                    <small class="text-muted">Data log dari tabel <code>push_notifications</code></small>
                </div>
            </div>
            <div class="table-responsive">
                <table class="table table-hover align-middle mb-0">
                    <thead>
                        <tr>
                            <th>Target</th>
                            <th>Judul &amp; Pesan</th>
                            <th>Tipe</th>
                            <th class="text-center">Status FCM</th>
                            <th>Waktu</th>
                        </tr>
                    </thead>
                    <tbody class="small">
                        @forelse ($notifications as $n)
                            <tr>
                                <td class="fw-medium">{{ $n->user?->name ?? 'Broadcast' }}</td>
                                <td>
                                    <div class="fw-bold text-dark">{{ $n->title }}</div>
                                    <div class="text-muted" style="font-size: 0.78rem;">{{ $n->body }}</div>
                                </td>
                                <td><span class="badge badge-xema rounded-pill">{{ strtoupper($n->type) }}</span></td>
                                <td class="text-center">
                                    <span class="badge rounded-pill {{ $n->fcm_status === 'sent' ? 'bg-success-subtle text-success' : 'bg-secondary-subtle text-secondary' }} px-3">
                                        {{ strtoupper($n->fcm_status) }}
                                    </span>
                                </td>
                                <td class="text-muted mono-num" style="font-size: 0.74rem;">{{ $n->created_at?->format('d M Y, H:i') }}</td>
                            </tr>
                        @empty
                            <tr><td colspan="5" class="text-center py-5 text-muted">Belum ada notifikasi.</td></tr>
                        @endforelse
                    </tbody>
                </table>
            </div>
            @if ($notifications->hasPages())
                <div class="p-3 border-top">{{ $notifications->links() }}</div>
            @endif
        </div>
    </div>
</div>
@endsection
