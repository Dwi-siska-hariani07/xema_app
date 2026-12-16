<!DOCTYPE html>
<html lang="id">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Login Admin | Xema Wallet</title>
    <link rel="preconnect" href="https://fonts.googleapis.com">
    <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
    <link href="https://fonts.googleapis.com/css2?family=Plus+Jakarta+Sans:wght@400;500;600;700;800&display=swap" rel="stylesheet">
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css" rel="stylesheet">
    <link href="https://cdn.jsdelivr.net/npm/bootstrap-icons@1.11.3/font/bootstrap-icons.min.css" rel="stylesheet">
    <style>
        body {
            font-family: 'Plus Jakarta Sans', system-ui, -apple-system, sans-serif;
            min-height: 100vh;
            margin: 0;
            background: linear-gradient(135deg, #52057B 0%, #892CDC 52%, #BC13FE 100%);
            display: flex;
            align-items: center;
            justify-content: center;
            padding: 24px;
        }
        .login-container {
            width: 100%;
            max-width: 940px;
            border-radius: 26px;
            overflow: hidden;
            box-shadow: 0 30px 70px -15px rgba(25, 2, 42, 0.55);
            background: #ffffff;
        }
        .left-brand {
            background: radial-gradient(circle at 80% 18%, rgba(202, 49, 255, 0.35), transparent 48%),
                        linear-gradient(160deg, #34044D 0%, #58097A 58%, #7712A3 100%);
            color: #ffffff;
            padding: 40px 36px;
            display: flex;
            flex-direction: column;
            justify-content: space-between;
            min-height: 100%;
        }
        .brand-badge-icon {
            width: 48px;
            height: 48px;
            border-radius: 14px;
            background: rgba(255, 255, 255, 0.14);
            border: 1px solid rgba(255, 255, 255, 0.25);
            display: inline-flex;
            align-items: center;
            justify-content: center;
            font-size: 1.4rem;
        }
        .info-pill {
            background: rgba(255, 255, 255, 0.08);
            border: 1px solid rgba(255, 255, 255, 0.14);
            border-radius: 12px;
            padding: 11px 15px;
            font-size: 0.84rem;
            color: #f3e8ff;
            display: flex;
            align-items: center;
            gap: 10px;
        }
        .right-form {
            padding: 42px 40px;
            background: #ffffff;
        }
        .portal-chip {
            display: inline-flex;
            align-items: center;
            gap: 6px;
            background: #f3e8ff;
            color: #7e22ce;
            font-size: 0.78rem;
            font-weight: 700;
            padding: 6px 14px;
            border-radius: 999px;
            margin-bottom: 14px;
        }
        .form-control {
            border-radius: 12px;
            border-color: #e2e8f0;
            padding: 0.72rem 0.95rem;
            font-size: 0.92rem;
        }
        .form-control:focus {
            border-color: #9333ea;
            box-shadow: 0 0 0 0.2rem rgba(147, 51, 234, 0.15);
        }
        .input-group-text {
            background: #f8fafc;
            border-color: #e2e8f0;
            color: #64748b;
            border-radius: 12px 0 0 12px;
        }
        .btn-xema-login {
            background: linear-gradient(90deg, #9333ea 0%, #c026d3 100%);
            border: none;
            color: #ffffff;
            font-weight: 700;
            padding: 0.8rem 1.25rem;
            border-radius: 14px;
            box-shadow: 0 10px 22px -6px rgba(168, 43, 255, 0.55);
            transition: transform 0.15s ease, opacity 0.15s ease;
        }
        .btn-xema-login:hover {
            color: #ffffff;
            transform: translateY(-1px);
            opacity: 0.95;
        }
        .demo-box {
            background: #faf5ff;
            border: 1px dashed #d8b4fe;
            border-radius: 14px;
            padding: 12px 16px;
            display: flex;
            align-items: center;
            justify-content: space-between;
            gap: 12px;
        }
        .btn-autofill {
            background: #58097A;
            color: #ffffff;
            border: none;
            font-weight: 600;
            font-size: 0.8rem;
            padding: 7px 14px;
            border-radius: 999px;
            white-space: nowrap;
        }
        .btn-autofill:hover {
            background: #7e22ce;
            color: #ffffff;
        }
    </style>
</head>
<body>
    <div class="login-container">
        <div class="row g-0">
            <!-- Panel Kiri -->
            <div class="col-lg-6 left-brand">
                <div>
                    <div class="d-flex align-items-center gap-3 mb-4">
                        <div class="brand-badge-icon">
                            <i class="bi bi-wallet2 text-white"></i>
                        </div>
                        <div>
                            <div class="fw-bold fs-5 lh-sm">Xema Wallet</div>
                            <div class="text-white-50 small">Admin Control &amp; API Center</div>
                        </div>
                    </div>

                    <h2 class="fw-extrabold lh-sm mb-3" style="font-size: 1.75rem;">
                        Kelola Ekosistem Dompet Digital dalam Satu Portal.
                    </h2>
                    <p class="text-white-50 small mb-4" style="line-height: 1.6;">
                        Terintegrasi langsung dengan database MySQL, REST API Flutter, Firebase FCM, Payment Gateway, Maps &amp; Ekspedisi.
                    </p>
                </div>

                <div class="d-flex flex-column gap-2 mt-2">
                    <div class="info-pill">
                        <i class="bi bi-database-check text-info"></i>
                        <span>1 Database MySQL Terpusat (<code class="text-warning">db_xema</code>)</span>
                    </div>
                    <div class="info-pill">
                        <i class="bi bi-lightning-charge-fill text-warning"></i>
                        <span>Laravel REST API + Sanctum Auth</span>
                    </div>
                    <div class="info-pill">
                        <i class="bi bi-fire text-danger"></i>
                        <span>Firebase Auth, Push Notification &amp; Web Ke-3</span>
                    </div>
                </div>
            </div>

            <!-- Panel Kanan -->
            <div class="col-lg-6 right-form d-flex flex-column justify-content-center">
                <div>
                    <span class="portal-chip">
                        <i class="bi bi-shield-check"></i> Portal Administrator
                    </span>
                    <h3 class="fw-extrabold text-dark mb-1">Selamat Datang Kembali</h3>
                    <p class="text-muted small mb-4">Masuk untuk memantau pengguna, saldo dompet, transaksi &amp; ekspedisi.</p>

                    @if ($errors->any())
                        <div class="alert alert-danger py-2 px-3 small rounded-3 mb-3">
                            <i class="bi bi-exclamation-circle-fill me-1"></i> {{ $errors->first() }}
                        </div>
                    @endif

                    <form method="POST" action="{{ route('admin.login.submit') }}">
                        @csrf
                        <div class="mb-3">
                            <label for="email" class="form-label fw-semibold small text-dark">Email Administrator</label>
                            <div class="input-group">
                                <span class="input-group-text"><i class="bi bi-envelope"></i></span>
                                <input id="email" type="email" name="email" value="{{ old('email', 'admin@xema.id') }}" class="form-control" placeholder="admin@xema.id" required autofocus>
                            </div>
                        </div>

                        <div class="mb-4">
                            <label for="password" class="form-label fw-semibold small text-dark">Password</label>
                            <div class="input-group">
                                <span class="input-group-text"><i class="bi bi-lock"></i></span>
                                <input id="password" type="password" name="password" class="form-control border-end-0" placeholder="Masukkan password admin" required>
                                <button class="btn btn-outline-secondary border-start-0" type="button" id="togglePassword" style="border-color: #e2e8f0; border-radius: 0 12px 12px 0;">
                                    <i class="bi bi-eye" id="toggleIcon"></i>
                                </button>
                            </div>
                        </div>

                        <button type="submit" class="btn btn-xema-login w-100 mb-3">
                            Masuk Dashboard &rarr;
                        </button>
                    </form>

                    <div class="demo-box">
                        <div class="small">
                            <div class="text-muted" style="font-size: 0.74rem;">Akun Demo Dosen / Admin:</div>
                            <strong class="text-dark">admin@xema.id</strong> / <code style="color: #9333ea;">AdminXema123</code>
                        </div>
                        <button type="button" class="btn-autofill" id="autoFillBtn">Isi Otomatis</button>
                    </div>
                </div>
            </div>
        </div>
    </div>

    <script>
        document.getElementById('togglePassword').addEventListener('click', function () {
            const input = document.getElementById('password');
            const icon = document.getElementById('toggleIcon');
            if (input.type === 'password') {
                input.type = 'text';
                icon.classList.replace('bi-eye', 'bi-eye-slash');
            } else {
                input.type = 'password';
                icon.classList.replace('bi-eye-slash', 'bi-eye');
            }
        });

        document.getElementById('autoFillBtn').addEventListener('click', function () {
            document.getElementById('email').value = 'admin@xema.id';
            document.getElementById('password').value = 'AdminXema123';
        });
    </script>
</body>
</html>
