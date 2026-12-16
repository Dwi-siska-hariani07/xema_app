<!DOCTYPE html>
<html lang="id">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>@yield('title', 'Dashboard') | Xema Wallet Admin</title>
    <link rel="preconnect" href="https://fonts.googleapis.com">
    <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
    <link href="https://fonts.googleapis.com/css2?family=JetBrains+Mono:wght@400;600&family=Plus+Jakarta+Sans:wght@400;500;600;700;800&display=swap" rel="stylesheet">
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css" rel="stylesheet">
    <link href="https://cdn.jsdelivr.net/npm/bootstrap-icons@1.11.3/font/bootstrap-icons.min.css" rel="stylesheet">
    <style>
        :root {
            --xema-purple: #52086B;
            --xema-accent: #7B1FA2;
            --xema-bright: #A82BFF;
            --xema-soft: #F5E8FF;
            --sidebar-width: 256px;
        }
        body {
            background-color: #f4f6fb;
            color: #0f172a;
            font-family: 'Plus Jakarta Sans', system-ui, -apple-system, sans-serif;
            min-height: 100vh;
        }
        .mono-num {
            font-family: 'JetBrains Mono', monospace;
            font-variant-numeric: tabular-nums;
        }
        .sidebar-desktop {
            width: var(--sidebar-width);
            height: 100vh;
            position: fixed;
            top: 0;
            left: 0;
            background: linear-gradient(180deg, #27043A 0%, #1C032B 100%);
            color: #e2e8f0;
            z-index: 1030;
            display: flex;
            flex-direction: column;
        }
        .sidebar-brand {
            padding: 20px 20px 16px;
        }
        .nav-section-label {
            font-size: 0.68rem;
            font-weight: 700;
            letter-spacing: 0.08em;
            text-transform: uppercase;
            color: #94a3b8;
            padding: 12px 20px 8px;
        }
        .sidebar-nav .nav-link {
            color: #cbd5e1;
            padding: 11px 16px;
            margin: 3px 14px;
            border-radius: 12px;
            display: flex;
            align-items: center;
            gap: 11px;
            font-size: 0.88rem;
            font-weight: 500;
            transition: all 0.16s ease;
        }
        .sidebar-nav .nav-link:hover {
            background: rgba(255,255,255,0.08);
            color: #ffffff;
        }
        .sidebar-nav .nav-link.active {
            background: linear-gradient(90deg, #9333ea 0%, #d946ef 100%);
            color: #ffffff;
            font-weight: 700;
            box-shadow: 0 8px 20px -6px rgba(217, 70, 239, 0.55);
        }
        .main-shell {
            margin-left: var(--sidebar-width);
            min-height: 100vh;
            display: flex;
            flex-direction: column;
        }
        .top-navbar {
            background: #ffffff;
            border-bottom: 1px solid #e2e8f0;
            padding: 14px 28px;
            position: sticky;
            top: 0;
            z-index: 1020;
        }
        .content-body {
            padding: 22px 28px 36px;
            flex: 1;
        }
        .kpi-card {
            background: #ffffff;
            border: 1px solid #eef2f7;
            border-radius: 16px;
            padding: 20px;
            box-shadow: 0 4px 16px -4px rgba(15, 23, 42, 0.05);
            transition: transform 0.16s ease;
            height: 100%;
        }
        .kpi-card:hover {
            transform: translateY(-2px);
        }
        .kpi-icon {
            width: 44px;
            height: 44px;
            border-radius: 12px;
            display: inline-flex;
            align-items: center;
            justify-content: center;
            font-size: 1.2rem;
            flex-shrink: 0;
        }
        .panel-card {
            background: #ffffff;
            border: 1px solid #eef2f7;
            border-radius: 16px;
            box-shadow: 0 4px 16px -4px rgba(15, 23, 42, 0.05);
            overflow: hidden;
        }
        .panel-header {
            padding: 16px 20px;
            border-bottom: 1px solid #f1f5f9;
            background: #ffffff;
            display: flex;
            align-items: center;
            justify-content: space-between;
            flex-wrap: wrap;
            gap: 10px;
        }
        .table > :not(caption) > * > * {
            padding: 0.85rem 1rem;
            border-bottom-color: #f1f5f9;
        }
        .table thead th {
            background-color: #f8fafc;
            color: #64748b;
            font-size: 0.75rem;
            font-weight: 700;
            text-transform: uppercase;
            letter-spacing: 0.04em;
        }
        .avatar-circle {
            width: 36px;
            height: 36px;
            border-radius: 10px;
            background: linear-gradient(135deg, #9333ea, #c026d3);
            color: #ffffff;
            font-weight: 700;
            font-size: 0.8rem;
            display: inline-flex;
            align-items: center;
            justify-content: center;
            flex-shrink: 0;
        }
        .badge-xema {
            background: var(--xema-soft);
            color: var(--xema-purple);
            font-weight: 600;
        }
        .btn-xema {
            background: linear-gradient(90deg, #9333ea 0%, #c026d3 100%);
            border: none;
            color: #ffffff;
            font-weight: 600;
        }
        .btn-xema:hover {
            color: #ffffff;
            opacity: 0.94;
        }
        @media (max-width: 991.98px) {
            .sidebar-desktop { display: none; }
            .main-shell { margin-left: 0; }
            .top-navbar { padding: 12px 16px; }
            .content-body { padding: 16px; }
        }
    </style>
</head>
<body>
    @php
        $navLinks = [
            ['route' => 'admin.dashboard', 'icon' => 'bi-grid-fill', 'label' => 'Dashboard'],
            ['route' => 'admin.users', 'icon' => 'bi-people-fill', 'label' => 'Pengguna & Dompet'],
            ['route' => 'admin.ewallets', 'icon' => 'bi-phone-vibrate-fill', 'label' => 'Direktori E-Wallet'],
            ['route' => 'admin.transactions', 'icon' => 'bi-receipt-cutoff', 'label' => 'Transaksi PPOB'],
            ['route' => 'admin.shipments', 'icon' => 'bi-truck', 'label' => 'Ekspedisi & Maps'],
            ['route' => 'admin.notifications', 'icon' => 'bi-bell-fill', 'label' => 'Push Notification FCM'],
        ];
    @endphp

    <!-- Desktop Sidebar -->
    <aside class="sidebar-desktop">
        <div class="sidebar-brand d-flex align-items-center gap-3">
            <div class="rounded-3 d-flex align-items-center justify-content-center" style="width: 40px; height: 40px; background: rgba(255,255,255,0.12); border: 1px solid rgba(255,255,255,0.2);">
                <i class="bi bi-wallet2 text-white fs-5"></i>
            </div>
            <div>
                <div class="fw-bold text-white fs-6 lh-1">Xema</div>
                <small style="color: #a78bfa; font-size: 0.72rem;">Fintech Admin Panel</small>
            </div>
        </div>

        <div class="flex-grow-1 overflow-y-auto sidebar-nav">
            <div class="nav-section-label">Menu Utama</div>
            <nav class="nav flex-column">
                @foreach ($navLinks as $item)
                    <a href="{{ route($item['route']) }}" class="nav-link {{ request()->routeIs($item['route']) ? 'active' : '' }}">
                        <i class="bi {{ $item['icon'] }}"></i>
                        <span>{{ $item['label'] }}</span>
                    </a>
                @endforeach
            </nav>
        </div>

        <div class="p-3">
            <div class="p-3 rounded-4 mb-2" style="background: rgba(255,255,255,0.06); border: 1px solid rgba(255,255,255,0.08);">
                <div class="d-flex align-items-center gap-2 mb-1">
                    <span class="rounded-circle bg-success d-inline-block" style="width: 8px; height: 8px;"></span>
                    <span class="small fw-semibold text-white">MySQL: db_xema</span>
                </div>
                <div class="text-white-50" style="font-size: 0.72rem;">1 Backend &bull; 1 Database &bull; 1 Firebase</div>
                <form action="{{ route('admin.logout') }}" method="POST" class="mt-3">
                    @csrf
                    <button type="submit" class="btn btn-sm btn-outline-light w-100 rounded-3 d-flex align-items-center justify-content-center gap-2" style="border-color: rgba(255,255,255,0.22);">
                        <i class="bi bi-box-arrow-left"></i> Keluar Admin
                    </button>
                </form>
            </div>
        </div>
    </aside>

    <!-- Mobile Drawer Sidebar -->
    <div class="offcanvas offcanvas-start text-bg-dark" tabindex="-1" id="mobileSidebar" style="background: #220434 !important;">
        <div class="offcanvas-header border-bottom border-white border-opacity-10">
            <h6 class="offcanvas-title fw-bold"><i class="bi bi-wallet2 me-2"></i>Xema Admin</h6>
            <button type="button" class="btn-close btn-close-white" data-bs-dismiss="offcanvas"></button>
        </div>
        <div class="offcanvas-body sidebar-nav p-2">
            <nav class="nav flex-column">
                @foreach ($navLinks as $item)
                    <a href="{{ route($item['route']) }}" class="nav-link {{ request()->routeIs($item['route']) ? 'active' : '' }}">
                        <i class="bi {{ $item['icon'] }}"></i>
                        <span>{{ $item['label'] }}</span>
                    </a>
                @endforeach
            </nav>
            <hr class="border-white border-opacity-10">
            <form action="{{ route('admin.logout') }}" method="POST" class="px-2">
                @csrf
                <button type="submit" class="btn btn-sm btn-outline-light w-100">Keluar Admin</button>
            </form>
        </div>
    </div>

    <!-- Main Workspace -->
    <div class="main-shell">
        <header class="top-navbar d-flex align-items-center justify-content-between gap-3">
            <div class="d-flex align-items-center gap-3">
                <button class="btn btn-light border d-lg-none rounded-3" type="button" data-bs-toggle="offcanvas" data-bs-target="#mobileSidebar">
                    <i class="bi bi-list fs-5"></i>
                </button>
                <div>
                    <h5 class="mb-0 fw-bold text-dark">@yield('page_title', 'Ringkasan Database Xema')</h5>
                    <div class="text-muted" style="font-size: 0.78rem;">@yield('page_subtitle', 'Statistik pengguna, saldo dompet, transaksi & integrasi pihak ketiga')</div>
                </div>
            </div>

            <div class="d-flex align-items-center gap-3">
                <span class="badge rounded-pill bg-success-subtle text-success border border-success-subtle px-3 py-2 d-none d-sm-inline-flex align-items-center gap-2">
                    <span class="rounded-circle bg-success d-inline-block" style="width: 7px; height: 7px;"></span>
                    REST API Online
                </span>
                <div class="dropdown">
                    <button class="btn btn-white border-0 d-flex align-items-center gap-2 p-0 dropdown-toggle" data-bs-toggle="dropdown">
                        <span class="avatar-circle">AX</span>
                        <div class="text-start d-none d-md-block">
                            <div class="small fw-bold lh-sm text-dark">{{ auth()->user()->name ?? 'Admin Xema' }}</div>
                            <div class="text-muted" style="font-size: 0.72rem;">Administrator</div>
                        </div>
                    </button>
                    <ul class="dropdown-menu dropdown-menu-end shadow-sm border rounded-3">
                        <li class="px-3 py-2 border-bottom">
                            <div class="small fw-bold">{{ auth()->user()->name ?? 'Admin Xema' }}</div>
                            <div class="text-muted" style="font-size: 0.75rem;">{{ auth()->user()->email ?? '' }}</div>
                        </li>
                        <li>
                            <form action="{{ route('admin.logout') }}" method="POST">
                                @csrf
                                <button type="submit" class="dropdown-item text-danger small py-2">
                                    <i class="bi bi-box-arrow-right me-2"></i>Keluar Admin
                                </button>
                            </form>
                        </li>
                    </ul>
                </div>
            </div>
        </header>

        <main class="content-body">
            @if (session('success'))
                <div class="alert alert-success alert-dismissible fade show border-0 shadow-sm rounded-3 mb-4" role="alert">
                    <i class="bi bi-check-circle-fill me-2"></i>{{ session('success') }}
                    <button type="button" class="btn-close" data-bs-dismiss="alert"></button>
                </div>
            @endif

            @if ($errors->any())
                <div class="alert alert-danger alert-dismissible fade show border-0 shadow-sm rounded-3 mb-4" role="alert">
                    <i class="bi bi-exclamation-triangle-fill me-2"></i>{{ $errors->first() }}
                    <button type="button" class="btn-close" data-bs-dismiss="alert"></button>
                </div>
            @endif

            @yield('content')
        </main>
    </div>

    <script src="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/js/bootstrap.bundle.min.js"></script>
    @stack('scripts')
</body>
</html>
