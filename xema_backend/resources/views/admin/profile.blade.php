@extends('admin.layouts.app')

@section('title', 'Akun Profil Admin')
@section('page_title', 'Akun Profil Admin Xema')
@section('page_subtitle', 'Informasi akun administrator dan akses pengaturan keamanan')

@section('content')
<div class="row justify-content-center">
    <div class="col-lg-7 col-xl-6">
        <div class="panel-card">
            <div style="height: 92px; background: radial-gradient(circle at 85% 20%, rgba(216, 180, 254, 0.28), transparent 55%), linear-gradient(125deg, #4B157A 0%, #7E22CE 60%, #3B185A 100%); border-bottom: 1px solid rgba(233, 213, 255, 0.16); position: relative; overflow: hidden;">
                <div style="position: absolute; top: -24px; right: -18px; width: 108px; height: 108px; border-radius: 999px; border: 1.5px solid rgba(255,255,255,0.14);"></div>
                <div style="position: absolute; bottom: -36px; left: 24px; width: 90px; height: 90px; border-radius: 999px; border: 1px solid rgba(255,255,255,0.1);"></div>
            </div>

            <div class="px-4 pb-4">
                <div class="d-flex align-items-end justify-content-between gap-3 mb-4" style="margin-top: -32px; position: relative; z-index: 2;">
                    <div class="d-flex align-items-end gap-3 min-w-0">
                        <span class="avatar-circle" style="width: 64px; height: 64px; font-size: 1.18rem; border-radius: 18px; border: 3px solid #1B092D; box-shadow: 0 12px 24px -8px rgba(8, 2, 18, 0.65);">
                            {{ strtoupper(substr($admin->name ?? 'AX', 0, 2)) }}
                        </span>
                        <div class="min-w-0 pb-1">
                            <h6 class="fw-bold mb-1 text-white text-truncate">{{ $admin->name }}</h6>
                            <span class="badge badge-xema rounded-pill px-3">{{ strtoupper($admin->role ?? 'ADMIN') }}</span>
                        </div>
                    </div>

                    <button
                        type="button"
                        class="btn btn-xema d-inline-flex align-items-center justify-content-center flex-shrink-0 p-0"
                        style="width: 42px; height: 42px; border-radius: 14px !important;"
                        data-bs-toggle="modal"
                        data-bs-target="#editProfileModal"
                        title="Perbarui Profil & Kata Sandi"
                        aria-label="Perbarui Profil & Kata Sandi"
                    >
                        <i class="bi bi-pencil-square fs-5"></i>
                    </button>
                </div>

                <div class="row g-3 small mb-4">
                    <div class="col-sm-6">
                        <div class="p-3 rounded-3 h-100" style="background: rgba(255,255,255,0.035); border: 1px solid rgba(216,180,254,0.14);">
                            <div class="text-muted" style="font-size: 0.74rem;">Email Login</div>
                            <div class="text-white fw-medium mt-1 text-break">{{ $admin->email }}</div>
                        </div>
                    </div>
                    <div class="col-sm-6">
                        <div class="p-3 rounded-3 h-100" style="background: rgba(255,255,255,0.035); border: 1px solid rgba(216,180,254,0.14);">
                            <div class="text-muted" style="font-size: 0.74rem;">Nomor Handphone</div>
                            <div class="text-white mono-num mt-1">{{ $admin->phone ?? 'Belum diisi' }}</div>
                        </div>
                    </div>
                    <div class="col-12">
                        <div class="p-3 rounded-3 d-flex align-items-center justify-content-between gap-2" style="background: rgba(255,255,255,0.035); border: 1px solid rgba(216,180,254,0.14);">
                            <div>
                                <div class="text-muted" style="font-size: 0.74rem;">Keamanan Kata Sandi</div>
                                <div class="text-white mono-num mt-1">&bull;&bull;&bull;&bull;&bull;&bull;&bull;&bull;&bull;&bull;</div>
                            </div>
                            <button
                                type="button"
                                class="btn btn-sm btn-outline-light rounded-pill px-3"
                                data-bs-toggle="modal"
                                data-bs-target="#editProfileModal"
                                title="Ubah Profil & Kata Sandi"
                            >
                                <i class="bi bi-key me-1"></i> Ubah
                            </button>
                        </div>
                    </div>
                </div>

                <form action="{{ route('admin.logout') }}" method="POST">
                    @csrf
                    <button type="submit" class="btn btn-outline-danger w-100 rounded-4">
                        Keluar dari Akun Admin
                    </button>
                </form>
            </div>
        </div>
    </div>
</div>

<!-- Jendela Modal Perbarui Profil & Kata Sandi -->
<div class="modal fade" id="editProfileModal" tabindex="-1" aria-labelledby="editProfileModalLabel" aria-hidden="true">
    <div class="modal-dialog modal-dialog-centered modal-lg">
        <div class="modal-content rounded-4 shadow">
            <div class="modal-header">
                <div>
                    <h6 class="modal-title fw-bold text-white mb-0" id="editProfileModalLabel">Perbarui Profil &amp; Kata Sandi</h6>
                    <small class="text-muted">Biarkan kolom kata sandi kosong jika tidak ingin mengubahnya</small>
                </div>
                <button type="button" class="btn-close" data-bs-dismiss="modal" aria-label="Tutup"></button>
            </div>
            <form method="POST" action="{{ route('admin.profile.update') }}">
                @csrf
                <div class="modal-body p-4">
                    <div class="row g-3">
                        <div class="col-md-6">
                            <label for="profileName" class="form-label small fw-semibold text-white">Nama Lengkap</label>
                            <input id="profileName" type="text" name="name" value="{{ old('name', $admin->name) }}" class="form-control" required maxlength="120">
                        </div>
                        <div class="col-md-6">
                            <label for="profilePhone" class="form-label small fw-semibold text-white">Nomor Handphone</label>
                            <input id="profilePhone" type="text" name="phone" value="{{ old('phone', $admin->phone) }}" class="form-control mono-num" placeholder="08..." maxlength="25">
                        </div>
                        <div class="col-md-6">
                            <label for="profilePassword" class="form-label small fw-semibold text-white">Kata Sandi Baru (Opsional)</label>
                            <input id="profilePassword" type="password" name="password" class="form-control" placeholder="Minimal 6 karakter">
                        </div>
                        <div class="col-md-6">
                            <label for="profilePasswordConfirm" class="form-label small fw-semibold text-white">Ulangi Kata Sandi Baru</label>
                            <input id="profilePasswordConfirm" type="password" name="password_confirmation" class="form-control" placeholder="Ulangi kata sandi baru">
                        </div>
                    </div>
                </div>
                <div class="modal-footer">
                    <button type="button" class="btn btn-outline-light btn-sm rounded-4 px-3" data-bs-dismiss="modal">Batal</button>
                    <button type="submit" class="btn btn-xema px-4">Simpan Perubahan</button>
                </div>
            </form>
        </div>
    </div>
</div>
@endsection

@if ($errors->hasAny(['name', 'phone', 'password']))
@push('scripts')
<script>
    document.addEventListener('DOMContentLoaded', () => {
        const modalEl = document.getElementById('editProfileModal');
        if (modalEl && window.bootstrap) {
            bootstrap.Modal.getOrCreateInstance(modalEl).show();
        }
    });
</script>
@endpush
@endif
