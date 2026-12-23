<!DOCTYPE html>
<html lang="id">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>@yield('title', 'Dashboard') | Xema Admin</title>
    <link rel="preconnect" href="https://fonts.googleapis.com">
    <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
    <link href="https://fonts.googleapis.com/css2?family=JetBrains+Mono:wght@400;600&family=Onest:wght@400;500;600&family=Unbounded:wght@600;700&display=swap" rel="stylesheet">
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css" rel="stylesheet">
    <link href="https://cdn.jsdelivr.net/npm/bootstrap-icons@1.11.3/font/bootstrap-icons.min.css" rel="stylesheet">
    <style>
        :root {
            --xema-bg: #DFD1F3;
            --xema-surface: #1B092D;
            --xema-surface-soft: #240D3B;
            --xema-border: rgba(216, 180, 254, 0.16);
            --xema-ink: #F4EFFA;
            --xema-muted: #B8A5CD;
            --xema-accent: #B44CEB;
            --xema-primary: #8B29C2;
        }

        ::selection {
            background: #8B29C2;
            color: #FFFFFF;
        }

        body {
            background:
                radial-gradient(rgba(107, 33, 168, 0.055) 1.25px, transparent 1.25px),
                radial-gradient(circle at 12% 14%, rgba(168, 85, 247, 0.2), transparent 40%),
                radial-gradient(circle at 88% 82%, rgba(99, 102, 241, 0.14), transparent 42%),
                radial-gradient(circle at 52% 46%, rgba(239, 230, 253, 0.65), transparent 56%),
                linear-gradient(155deg, #DFD1F3 0%, #E7DCF7 52%, #D7C8EE 100%);
            background-size: 26px 26px, 100% 100%, 100% 100%, 100% 100%, 100% 100%;
            color: var(--xema-ink);
            font-family: 'Onest', system-ui, -apple-system, sans-serif;
            min-height: 100vh;
            display: flex;
            flex-direction: column;
            position: relative;
        }

        /* Lapisan motif timbul halus di latar belakang (serasi dengan halaman login) */
        .xema-bg-motifs {
            position: fixed;
            inset: 0;
            pointer-events: none;
            overflow: hidden;
            z-index: 0;
        }

        .bg-motif-star-tr {
            position: absolute;
            top: 46px;
            right: -36px;
            width: 240px;
            opacity: 0.065;
            filter: brightness(0.4) saturate(1.5);
            transform: rotate(14deg);
            user-select: none;
        }

        .bg-motif-star-bl {
            position: absolute;
            bottom: -52px;
            left: -42px;
            width: 280px;
            opacity: 0.055;
            filter: brightness(0.42) saturate(1.4);
            transform: rotate(-18deg);
            user-select: none;
        }

        .bg-motif-ring-1 {
            position: absolute;
            top: -120px;
            left: 14%;
            width: 380px;
            height: 380px;
            border-radius: 999px;
            border: 1.5px solid rgba(107, 33, 168, 0.075);
            box-shadow: inset 0 0 60px rgba(168, 85, 247, 0.05);
        }

        .bg-motif-ring-2 {
            position: absolute;
            bottom: -140px;
            right: 12%;
            width: 440px;
            height: 440px;
            border-radius: 999px;
            border: 1.5px solid rgba(91, 25, 153, 0.07);
            box-shadow: inset 0 0 70px rgba(139, 41, 194, 0.045);
        }

        h1, h2, h3, h4, h5, h6, .font-display, .btn-xema, .nav-pill-xema.active {
            font-family: 'Unbounded', sans-serif;
        }

        .mono-num {
            font-family: 'JetBrains Mono', monospace;
            font-variant-numeric: tabular-nums;
        }

        /* Header atas: kiri logo+admin (link ke profil), kanan tab menu + ikon notifikasi pojok kanan */
        .top-header {
            background: linear-gradient(95deg, rgba(22, 5, 37, 0.95) 0%, rgba(34, 11, 56, 0.96) 55%, rgba(43, 16, 69, 0.95) 100%);
            backdrop-filter: blur(12px);
            border-bottom: 1px solid rgba(216, 180, 254, 0.2);
            box-shadow:
                inset 0 -1px 0 rgba(233, 213, 255, 0.14),
                0 14px 32px -14px rgba(34, 8, 62, 0.56);
            position: sticky;
            top: 0;
            z-index: 1030;
        }

        .brand-profile-link {
            text-decoration: none;
            display: inline-flex;
            align-items: center;
            gap: 11px;
            padding: 4px 10px 4px 0;
            border-radius: 14px;
            transition: opacity 0.15s ease;
        }

        .brand-profile-link:hover {
            opacity: 0.9;
        }

        .brand-logo-wrap {
            width: 40px;
            height: 40px;
            border-radius: 12px;
            background: linear-gradient(135deg, rgba(168, 85, 247, 0.28), rgba(139, 41, 194, 0.18));
            border: 1px solid rgba(216, 180, 254, 0.24);
            display: inline-flex;
            align-items: center;
            justify-content: center;
            padding: 7px;
            flex-shrink: 0;
        }

        .brand-logo-wrap img {
            width: 100%;
            height: 100%;
            object-fit: contain;
        }

        .brand-title {
            font-family: 'Unbounded', sans-serif;
            font-size: 1.25rem;
            font-weight: 700;
            letter-spacing: -0.02em;
            line-height: 1.05;
            color: #FBF8FE;
            display: block;
        }

        .brand-role {
            font-family: 'Onest', sans-serif;
            font-size: 0.72rem;
            font-weight: 500;
            color: #CFBAE5;
            margin-top: 2px;
            display: block;
        }

        .notif-bell-btn {
            position: relative;
            width: 39px;
            height: 39px;
            border-radius: 13px;
            border: 1px solid rgba(216, 180, 254, 0.24);
            background: rgba(255, 255, 255, 0.06);
            color: #EFE2FC;
            display: inline-flex;
            align-items: center;
            justify-content: center;
            transition: background-color 0.15s ease, border-color 0.15s ease, color 0.15s ease;
        }

        .notif-bell-btn:hover,
        .notif-bell-btn:focus-visible {
            background: rgba(168, 85, 247, 0.24);
            border-color: rgba(216, 180, 254, 0.48);
            color: #FFFFFF;
        }

        .notif-bell-dot {
            position: absolute;
            top: 8px;
            right: 8px;
            min-width: 8px;
            height: 8px;
            border-radius: 999px;
            background: #D966FF;
            box-shadow: 0 0 0 2px #260E3C;
        }

        .notif-dropdown-menu {
            width: 340px;
            max-width: 90vw;
            background: #1E0931;
            border: 1px solid rgba(216, 180, 254, 0.24);
            border-radius: 16px;
            padding: 0;
            overflow: hidden;
            box-shadow: 0 24px 48px -16px rgba(5, 1, 10, 0.9);
        }

        .notif-dropdown-head {
            padding: 12px 16px;
            border-bottom: 1px solid rgba(216, 180, 254, 0.12);
            background: rgba(255, 255, 255, 0.03);
            display: flex;
            align-items: center;
            justify-content: space-between;
        }

        .notif-dropdown-item {
            display: block;
            padding: 10px 16px;
            border-bottom: 1px solid rgba(216, 180, 254, 0.08);
            text-decoration: none;
            color: #F4EFFA;
            transition: background-color 0.14s ease;
        }

        .notif-dropdown-item:hover {
            background: rgba(180, 76, 235, 0.12);
            color: #FFFFFF;
        }

        .nav-pill-xema {
            color: #D2C0E6;
            padding: 8px 14px;
            border-radius: 14px;
            font-size: 0.82rem;
            font-weight: 500;
            text-decoration: none;
            transition: background-color 0.15s ease, color 0.15s ease;
            white-space: nowrap;
        }

        .nav-pill-xema:hover {
            background: rgba(255, 255, 255, 0.08);
            color: #FFFFFF;
        }

        .nav-pill-xema.active {
            background: linear-gradient(95deg, #7E22CE 0%, #A855F7 100%);
            color: #FFFFFF;
            font-size: 0.75rem;
            font-weight: 600;
            box-shadow: 0 6px 16px -8px rgba(168, 85, 247, 0.65);
        }

        .avatar-circle {
            width: 34px;
            height: 34px;
            border-radius: 11px;
            background: linear-gradient(135deg, #7E22CE, #A855F7);
            color: #FFFFFF;
            font-family: 'Unbounded', sans-serif;
            font-weight: 700;
            font-size: 0.72rem;
            display: inline-flex;
            align-items: center;
            justify-content: center;
            flex-shrink: 0;
        }

        .content-body {
            width: 100%;
            max-width: 1320px;
            margin: 0 auto;
            padding: 24px 24px 44px;
            flex: 1;
        }

        .content-body > :not(.modal) {
            position: relative;
            z-index: 1;
        }

        .page-title-bar {
            margin-bottom: 22px;
            padding-bottom: 14px;
            border-bottom: 1px solid rgba(91, 25, 153, 0.16);
        }

        .page-title-accent {
            padding-left: 0;
        }

        .page-title-bar h5 {
            color: #210A3A;
        }

        .page-title-bar .text-muted {
            color: #4D2F70 !important;
        }

        .panel-card {
            background: linear-gradient(155deg, #1B092D 0%, #240D3B 100%);
            border: 1px solid rgba(233, 213, 255, 0.2);
            border-radius: 18px;
            box-shadow:
                inset 0 1px 0 rgba(255, 255, 255, 0.14),
                0 24px 46px -18px rgba(34, 8, 62, 0.56);
            overflow: hidden;
        }

        .panel-header {
            padding: 16px 20px;
            border-bottom: 1px solid rgba(216, 180, 254, 0.14);
            background: linear-gradient(90deg, rgba(255, 255, 255, 0.045) 0%, rgba(168, 85, 247, 0.05) 100%);
            display: flex;
            align-items: center;
            justify-content: space-between;
            flex-wrap: wrap;
            gap: 10px;
        }

        .text-dark {
            color: #F4EFFA !important;
        }

        .text-muted {
            color: var(--xema-muted) !important;
        }

        .bg-light {
            background-color: rgba(255, 255, 255, 0.08) !important;
            color: #EFE5FA !important;
            border-color: rgba(216, 180, 254, 0.2) !important;
        }

        .table {
            --bs-table-bg: transparent;
            --bs-table-color: #EFE7FA;
            --bs-table-border-color: rgba(216, 180, 254, 0.11);
            --bs-table-hover-bg: rgba(168, 85, 247, 0.09);
            --bs-table-hover-color: #FFFFFF;
            color: #EFE7FA;
        }

        .table > :not(caption) > * > * {
            padding: 0.85rem 1rem;
        }

        .table thead th {
            background-color: rgba(14, 4, 24, 0.6);
            color: #C9B6DF;
            font-family: 'Unbounded', sans-serif;
            font-size: 0.68rem;
            font-weight: 600;
            text-transform: uppercase;
            letter-spacing: 0.04em;
            border-bottom: 1px solid rgba(216, 180, 254, 0.16);
        }

        .form-control,
        .form-select {
            background-color: rgba(14, 4, 24, 0.76);
            border: 1px solid rgba(216, 180, 254, 0.22);
            color: #F4EFFA;
            border-radius: 14px;
        }

        .form-control::placeholder {
            color: #9A84B4;
        }

        .form-control:focus,
        .form-select:focus {
            background-color: rgba(14, 4, 24, 0.94);
            border-color: #B854EE;
            color: #FFFFFF;
            box-shadow: 0 0 0 3px rgba(184, 84, 238, 0.18);
        }

        .form-select option {
            background: #1C082E;
            color: #F4EFFA;
        }

        .modal-content {
            background: #210A35;
            color: #F4EFFA;
            border: 1px solid rgba(216, 180, 254, 0.2);
        }

        .modal-header,
        .modal-footer {
            border-color: rgba(216, 180, 254, 0.14) !important;
        }

        .btn-close {
            filter: invert(1) grayscale(100%) brightness(180%);
        }

        .badge-xema {
            background: rgba(168, 85, 247, 0.2);
            color: #EAD2FF;
            border: 1px solid rgba(216, 180, 254, 0.22);
            font-weight: 600;
        }

        .btn-xema {
            background: linear-gradient(95deg, #7E22CE 0%, #A855F7 100%);
            border: none;
            color: #FFFFFF;
            font-weight: 600;
            font-size: 0.8rem;
            border-radius: 18px !important;
            padding-top: 0.5rem;
            padding-bottom: 0.5rem;
            box-shadow: 0 8px 18px -10px rgba(168, 85, 247, 0.65);
        }

        .btn-xema:hover {
            color: #FFFFFF;
            filter: brightness(1.06);
        }

        .pagination .page-link {
            background: rgba(255, 255, 255, 0.05);
            border-color: rgba(216, 180, 254, 0.16);
            color: #E2D2F5;
        }

        .pagination .page-item.active .page-link {
            background: #8B29C2;
            border-color: #8B29C2;
            color: #FFFFFF;
        }

        /* Kartu ringkasan ringkas di subhalaman dengan aksen bevel & motif lengkung halus */
        .subpage-stat-card {
            position: relative;
            overflow: hidden;
            display: block;
            text-decoration: none;
            border: 1px solid rgba(233, 213, 255, 0.22);
            border-radius: 16px;
            padding: 16px 18px;
            color: #F6F0FC;
            height: 100%;
            box-shadow:
                inset 0 1px 0 rgba(255, 255, 255, 0.22),
                0 20px 38px -18px rgba(34, 8, 62, 0.52);
            transition: transform 0.16s ease, border-color 0.16s ease, box-shadow 0.16s ease;
        }

        .subpage-stat-card::before {
            content: '';
            position: absolute;
            top: -36px;
            right: -30px;
            width: 110px;
            height: 110px;
            border-radius: 999px;
            background: radial-gradient(circle, rgba(255, 255, 255, 0.13) 0%, transparent 70%);
            pointer-events: none;
        }

        .subpage-stat-card::after {
            content: '';
            position: absolute;
            bottom: -44px;
            right: -18px;
            width: 96px;
            height: 96px;
            border-radius: 999px;
            border: 1.5px solid rgba(255, 255, 255, 0.1);
            pointer-events: none;
        }

        .subpage-stat-card > * {
            position: relative;
            z-index: 1;
        }

        .subpage-stat-card:hover {
            transform: translateY(-3px);
            border-color: rgba(233, 213, 255, 0.48);
            box-shadow:
                inset 0 1px 0 rgba(255, 255, 255, 0.28),
                0 24px 42px -18px rgba(107, 33, 168, 0.48);
            color: #FFFFFF;
        }

        .subpage-stat-card.is-selected {
            border-color: rgba(233, 213, 255, 0.72);
            box-shadow: 0 0 0 2px rgba(192, 132, 252, 0.45), 0 22px 38px -18px rgba(107, 33, 168, 0.48);
        }

        .stat-tone-purple {
            background: linear-gradient(135deg, #2D0F4B 0%, #481A74 55%, #341355 100%);
            border-top: 3px solid #C084FC;
        }

        .stat-tone-teal {
            background: linear-gradient(135deg, #1B1846 0%, #1F2E5A 55%, #162244 100%);
            border-top: 3px solid #5EEAD4;
        }

        .stat-tone-indigo {
            background: linear-gradient(135deg, #261252 0%, #3E2178 55%, #2D185B 100%);
            border-top: 3px solid #93C5FD;
        }

        .stat-tone-berry {
            background: linear-gradient(135deg, #351047 0%, #581D63 55%, #3D144D 100%);
            border-top: 3px solid #F0ABFC;
        }

        .subpage-stat-label {
            font-size: 0.78rem;
            font-weight: 500;
            color: #DFD0F2;
        }

        .subpage-stat-value {
            font-family: 'Unbounded', sans-serif;
            font-size: 1.32rem;
            font-weight: 700;
            color: #FFFFFF;
            margin-top: 6px;
            margin-bottom: 2px;
        }

        .subpage-stat-meta {
            font-size: 0.74rem;
            color: #E8C5FF;
        }
    </style>
    @stack('styles')
</head>
<body>
    @php
        $adminUser = auth()->user();
        $roleLabel = match ($adminUser?->role) {
            'admin' => 'Administrator',
            null => 'Admin',
            default => ucfirst((string) $adminUser->role),
        };
        $navLinks = [
            ['route' => 'admin.dashboard', 'label' => 'Dashboard'],
            ['route' => 'admin.users', 'label' => 'Pengguna & Dompet'],
            ['route' => 'admin.ewallets', 'label' => 'Direktori E-Wallet'],
            ['route' => 'admin.transactions', 'label' => 'Transaksi PPOB'],
        ];
    @endphp

    <!-- Lapisan motif halus di latar belakang -->
    <div class="xema-bg-motifs" aria-hidden="true">
        <div class="bg-motif-ring-1"></div>
        <div class="bg-motif-ring-2"></div>
        <img src="{{ asset('images/star-blob.png') }}" alt="" class="bg-motif-star-tr">
        <img src="{{ asset('images/star-blob.png') }}" alt="" class="bg-motif-star-bl">
    </div>

    <!-- Top Navigation Header -->
    <header class="top-header">
        <nav class="navbar navbar-expand-lg py-2 px-3 px-lg-4" style="max-width: 1320px; margin: 0 auto;">
            <div class="d-flex align-items-center justify-content-between w-100 flex-wrap gap-2">
                <!-- Kiri: Logo Xema + Nama & Role Admin (menyatu, klik langsung ke Akun Profil Admin) -->
                <a href="{{ route('admin.profile') }}" class="brand-profile-link" title="Buka Akun Profil Admin Xema">
                    <span class="brand-logo-wrap">
                        <img src="{{ asset('images/xema-logo.png') }}" alt="Logo Xema">
                    </span>
                    <span>
                        <span class="brand-title">xema</span>
                        <span class="brand-role">{{ $adminUser?->name ?? 'Admin Xema' }} &bull; {{ $roleLabel }}</span>
                    </span>
                </a>

                <div class="d-flex align-items-center gap-2 d-lg-none">
                    <button class="navbar-toggler border-0 text-white" type="button" data-bs-toggle="collapse" data-bs-target="#topAdminNav" aria-label="Toggle navigasi">
                        <i class="bi bi-list fs-4"></i>
                    </button>
                </div>

                <!-- Kanan: Tab Menu (tanpa Notifikasi & tanpa Akun Profil) + Ikon Lonceng di Pojok Kanan -->
                <div class="collapse navbar-collapse" id="topAdminNav">
                    <ul class="navbar-nav ms-lg-auto me-lg-3 my-2 my-lg-0 d-flex flex-wrap gap-1 align-items-lg-center">
                        @foreach ($navLinks as $item)
                            <li class="nav-item">
                                <a href="{{ route($item['route']) }}" class="nav-link nav-pill-xema {{ request()->routeIs($item['route']) ? 'active' : '' }}">
                                    {{ $item['label'] }}
                                </a>
                            </li>
                        @endforeach
                    </ul>

                    <!-- Ikon Notifikasi Terbaru di Pojok Kanan -->
                    <div class="dropdown pb-2 pb-lg-0">
                        <button
                            type="button"
                            class="notif-bell-btn"
                            data-bs-toggle="dropdown"
                            aria-expanded="false"
                            aria-label="Notifikasi Terbaru"
                            title="Notifikasi Terbaru"
                        >
                            <i class="bi bi-bell"></i>
                            @if (($headerNotifCount ?? 0) > 0 || ($headerNotifications ?? collect())->isNotEmpty())
                                <span class="notif-bell-dot" aria-hidden="true"></span>
                            @endif
                        </button>
                        <div class="dropdown-menu dropdown-menu-end notif-dropdown-menu mt-2">
                            <div class="notif-dropdown-head">
                                <span class="font-display small fw-bold text-white" style="font-size: 0.78rem;">Notifikasi Terbaru</span>
                                <a href="{{ route('admin.notifications') }}" class="small text-decoration-none" style="color: #D89BFF; font-size: 0.76rem;">
                                    Semua &rarr;
                                </a>
                            </div>
                            <div style="max-height: 280px; overflow-y: auto;">
                                @forelse (($headerNotifications ?? collect()) as $notif)
                                    <a href="{{ route('admin.notifications') }}" class="notif-dropdown-item">
                                        <div class="d-flex justify-content-between align-items-center gap-2 mb-0.5">
                                            <span class="small fw-semibold text-truncate">{{ $notif->title }}</span>
                                            <span class="badge badge-xema rounded-pill" style="font-size: 0.64rem;">{{ strtoupper($notif->fcm_status) }}</span>
                                        </div>
                                        <div class="text-muted text-truncate" style="font-size: 0.74rem;">
                                            {{ $notif->user?->name ?? 'Semua Pengguna' }} &bull; {{ $notif->body }}
                                        </div>
                                    </a>
                                @empty
                                    <div class="p-3 text-center text-muted small">Belum ada log notifikasi.</div>
                                @endforelse
                            </div>
                            <a href="{{ route('admin.notifications') }}" class="d-block text-center py-2 text-decoration-none small fw-semibold" style="background: rgba(255,255,255,0.03); color: #E4B8FF;">
                                Buka Halaman Notifikasi &rarr;
                            </a>
                        </div>
                    </div>
                </div>
            </div>
        </nav>
    </header>

    <main class="content-body">
        <div class="page-title-bar d-flex flex-wrap align-items-end justify-content-between gap-2">
            <div class="page-title-accent">
                <h5 class="mb-1 fw-bold" style="color: #210A3A;">@yield('page_title', 'Ringkasan Xema')</h5>
                <div class="text-muted" style="font-size: 0.84rem;">@yield('page_subtitle', 'Pantau pengguna, saldo dompet, transaksi, dan notifikasi')</div>
            </div>
            @yield('page_actions')
        </div>

        @if (session('success'))
            <div class="alert alert-success alert-dismissible fade show border-0 shadow-sm rounded-4 mb-4" role="alert">
                {{ session('success') }}
                <button type="button" class="btn-close" data-bs-dismiss="alert"></button>
            </div>
        @endif

        @if ($errors->any())
            <div class="alert alert-danger alert-dismissible fade show border-0 shadow-sm rounded-4 mb-4" role="alert">
                {{ $errors->first() }}
                <button type="button" class="btn-close" data-bs-dismiss="alert"></button>
            </div>
        @endif

        @yield('content')
    </main>

    <script src="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/js/bootstrap.bundle.min.js"></script>
    @stack('scripts')
</body>
</html>
