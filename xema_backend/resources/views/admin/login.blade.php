<!DOCTYPE html>
<html lang="id">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Masuk Admin | Xema Wallet</title>
    <link rel="preconnect" href="https://fonts.googleapis.com">
    <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
    <link href="https://fonts.googleapis.com/css2?family=Onest:wght@400;500&family=Unbounded:wght@600;700&display=swap" rel="stylesheet">
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css" rel="stylesheet">
    <link href="https://cdn.jsdelivr.net/npm/bootstrap-icons@1.11.3/font/bootstrap-icons.min.css" rel="stylesheet">
    <style>
        :root {
            --xema-bg: #11041B;
            --xema-plum: #1A062A;
            --xema-amethyst: #3B185A;
            --xema-primary: #A233EA;
            --xema-primary-hover: #B44CF5;
            --xema-ink: #F7F2FC;
            --xema-muted: #C6B4D9;
            --xema-input-bg: #1D092E;
            --xema-border: rgba(216, 180, 254, 0.22);
        }

        ::selection {
            background: #9333EA;
            color: #FFFFFF;
        }

        * {
            box-sizing: border-box;
        }

        body {
            font-family: 'Onest', system-ui, -apple-system, sans-serif;
            font-weight: 400;
            min-height: 100vh;
            margin: 0;
            background:
                radial-gradient(circle at 18% 20%, rgba(168, 43, 255, 0.16), transparent 44%),
                radial-gradient(circle at 84% 82%, rgba(126, 34, 206, 0.18), transparent 46%),
                var(--xema-bg);
            color: var(--xema-ink);
            display: flex;
            align-items: center;
            justify-content: center;
            padding: 24px 16px;
        }

        .login-shell {
            position: relative;
            width: 100%;
            max-width: 910px;
            background:
                radial-gradient(circle at 22% 42%, rgba(202, 49, 255, 0.18) 0%, transparent 48%),
                radial-gradient(circle at 85% 24%, rgba(168, 85, 247, 0.16) 0%, transparent 50%),
                linear-gradient(
                    112deg,
                    #180526 0%,
                    #1E0730 22%,
                    #260C3D 42%,
                    #2F114C 62%,
                    #38165A 82%,
                    #411B68 100%
                );
            border: 1px solid rgba(233, 213, 255, 0.11);
            border-radius: 24px;
            overflow: hidden;
            box-shadow: 0 28px 64px -20px rgba(6, 1, 12, 0.78);
        }

        /* Panel visual kiri menyatu halus dalam satu gradasi plum-amethyst */
        .visual-panel {
            position: relative;
            background: transparent;
            color: #F8F4FC;
            padding: 42px 32px 42px 38px;
            display: flex;
            flex-direction: column;
            align-items: center;
            justify-content: center;
            text-align: center;
            overflow: visible;
            min-height: 495px;
        }

        .visual-star-top {
            position: absolute;
            top: -28px;
            right: -12px;
            width: 165px;
            opacity: 0.06;
            pointer-events: none;
            user-select: none;
        }

        .visual-star-bottom {
            position: absolute;
            bottom: -44px;
            left: -34px;
            width: 205px;
            opacity: 0.05;
            pointer-events: none;
            user-select: none;
            transform: rotate(-16deg);
        }

        .hands-stage {
            position: relative;
            z-index: 2;
            width: 100%;
            max-width: 238px;
            margin-bottom: 16px;
            display: flex;
            align-items: center;
            justify-content: center;
        }

        .hands-glow {
            position: absolute;
            bottom: 12px;
            width: 140px;
            height: 28px;
            border-radius: 999px;
            background: radial-gradient(ellipse at center, rgba(10, 1, 18, 0.62) 0%, transparent 72%);
            filter: blur(6px);
            animation: shadowPulse 4.6s ease-in-out infinite;
            pointer-events: none;
        }

        .visual-illustration {
            position: relative;
            z-index: 2;
            width: 100%;
            height: auto;
            transform-origin: 55% 65%;
            animation: handFloat 4.6s ease-in-out infinite;
            filter: drop-shadow(0 16px 26px rgba(10, 1, 20, 0.48));
            will-change: transform;
        }

        @keyframes handFloat {
            0%, 100% {
                transform: translate3d(0, 0, 0) rotate(-1.5deg);
            }
            35% {
                transform: translate3d(3px, -11px, 0) rotate(2deg);
            }
            70% {
                transform: translate3d(-2px, -6px, 0) rotate(-0.5deg);
            }
        }

        @keyframes shadowPulse {
            0%, 100% {
                transform: scaleX(1);
                opacity: 0.65;
            }
            35% {
                transform: scaleX(0.84);
                opacity: 0.42;
            }
            70% {
                transform: scaleX(0.92);
                opacity: 0.54;
            }
        }

        @media (prefers-reduced-motion: reduce) {
            .visual-illustration,
            .hands-glow {
                animation: none;
            }
        }

        .visual-wordmark {
            font-family: 'Unbounded', sans-serif;
            position: relative;
            z-index: 2;
            font-size: 1.95rem;
            font-weight: 700;
            letter-spacing: -0.02em;
            line-height: 1.1;
            margin-bottom: 10px;
            color: #FBF8FE;
            text-shadow: 0 2px 12px rgba(15, 2, 26, 0.35);
        }

        .visual-caption {
            position: relative;
            z-index: 2;
            max-width: 280px;
            font-size: 0.875rem;
            line-height: 1.55;
            color: #D9C6EA;
            margin: 0;
        }

        /* Panel form kanan: tetap menyatu dalam gradasi amethyst + motif timbul velvet halus */
        .form-panel {
            position: relative;
            padding: 46px 44px 46px 46px;
            display: flex;
            flex-direction: column;
            justify-content: center;
            background: transparent;
            overflow: hidden;
        }

        .form-content {
            position: relative;
            z-index: 2;
        }

        /* Motif timbul halus bernuansa ungu velvet (tidak silau) */
        .emboss-layer {
            position: absolute;
            inset: 0;
            pointer-events: none;
            z-index: 1;
            overflow: hidden;
        }

        .emboss-shape {
            position: absolute;
            border-radius: 50%;
            background: linear-gradient(145deg, rgba(96, 42, 146, 0.24), rgba(32, 10, 52, 0.22));
            box-shadow:
                10px 14px 26px rgba(12, 2, 22, 0.34),
                -6px -6px 18px rgba(168, 85, 247, 0.08),
                inset 1px 1px 2px rgba(233, 213, 255, 0.1);
        }

        .emboss-shape.s1 {
            width: 190px;
            height: 190px;
            top: -54px;
            right: -46px;
        }

        .emboss-shape.s2 {
            width: 112px;
            height: 112px;
            top: 96px;
            right: 42px;
            opacity: 0.72;
        }

        .emboss-shape.s3 {
            width: 165px;
            height: 165px;
            bottom: -58px;
            right: 54px;
        }

        .emboss-shape.s4 {
            width: 78px;
            height: 78px;
            bottom: 42px;
            left: 34px;
            opacity: 0.55;
        }

        .emboss-ring {
            position: absolute;
            width: 240px;
            height: 240px;
            bottom: -95px;
            right: -75px;
            border-radius: 50%;
            border: 14px solid rgba(118, 56, 176, 0.12);
            box-shadow:
                6px 8px 18px rgba(10, 2, 20, 0.25),
                inset 4px 4px 12px rgba(233, 213, 255, 0.06);
        }

        .form-heading {
            font-family: 'Unbounded', sans-serif;
            font-size: 1.48rem;
            font-weight: 700;
            letter-spacing: -0.02em;
            color: #FBF8FE;
            margin-bottom: 6px;
        }

        .form-sub {
            font-family: 'Onest', sans-serif;
            font-weight: 400;
            font-size: 0.92rem;
            color: var(--xema-muted);
            margin-bottom: 26px;
        }

        .field-label {
            font-family: 'Unbounded', sans-serif;
            display: block;
            font-size: 0.78rem;
            font-weight: 600;
            letter-spacing: 0.01em;
            color: #E7DAF4;
            margin-bottom: 8px;
        }

        .field-wrap {
            position: relative;
        }

        .field-icon {
            position: absolute;
            left: 15px;
            top: 50%;
            transform: translateY(-50%);
            z-index: 3;
            color: #DFC8F6;
            font-size: 1.08rem;
            pointer-events: none;
            transition: color 0.16s ease;
        }

        .field-input {
            font-family: 'Onest', sans-serif;
            font-weight: 400;
            width: 100%;
            height: 47px;
            border: 1px solid var(--xema-border);
            border-radius: 15px;
            padding: 10px 15px 10px 42px;
            font-size: 0.93rem;
            color: #F8F4FC;
            background: rgba(24, 7, 39, 0.72);
            box-shadow: inset 0 1px 3px rgba(8, 1, 16, 0.32);
            transition: border-color 0.16s ease, box-shadow 0.16s ease, background-color 0.16s ease;
        }

        .field-input:-webkit-autofill,
        .field-input:-webkit-autofill:hover,
        .field-input:-webkit-autofill:focus {
            -webkit-text-fill-color: #F8F4FC;
            -webkit-box-shadow: 0 0 0 1000px #1D092E inset;
            transition: background-color 5000s ease-in-out 0s;
            caret-color: #F8F4FC;
        }

        .field-input.has-toggle {
            padding-right: 44px;
        }

        .field-input::placeholder {
            color: #9D85B8;
        }

        .field-input:hover {
            border-color: rgba(216, 180, 254, 0.42);
        }

        .field-input:focus {
            outline: none;
            border-color: #C064FF;
            background: rgba(22, 6, 36, 0.92);
            box-shadow: 0 0 0 3.5px rgba(192, 100, 255, 0.2);
        }

        .field-wrap:focus-within .field-icon {
            color: #F6EBFF;
        }

        .password-toggle {
            position: absolute;
            right: 8px;
            top: 50%;
            transform: translateY(-50%);
            z-index: 3;
            width: 36px;
            height: 36px;
            border: none;
            background: transparent;
            color: #E3CEFA;
            font-size: 1.08rem;
            border-radius: 10px;
            display: inline-flex;
            align-items: center;
            justify-content: center;
            cursor: pointer;
            transition: background-color 0.15s ease, color 0.15s ease;
        }

        .password-toggle:hover {
            background: rgba(192, 100, 255, 0.2);
            color: #FFFFFF;
        }

        .password-toggle:focus-visible {
            outline: 2px solid #D596FF;
            outline-offset: 1px;
        }

        .remember-check {
            display: inline-flex;
            align-items: center;
            gap: 8px;
            font-size: 0.85rem;
            color: var(--xema-muted);
            cursor: pointer;
            user-select: none;
        }

        .remember-check input {
            width: 16px;
            height: 16px;
            accent-color: #B84DF7;
            border-radius: 4px;
            cursor: pointer;
        }

        .btn-submit {
            font-family: 'Unbounded', sans-serif;
            width: 100%;
            height: 48px;
            border: none;
            border-radius: 18px;
            background: linear-gradient(95deg, #8E24AA 0%, #B437EC 100%);
            color: #FFFFFF;
            font-size: 0.9rem;
            font-weight: 600;
            letter-spacing: 0.01em;
            cursor: pointer;
            transition: filter 0.16s ease, transform 0.12s ease, box-shadow 0.16s ease;
            box-shadow: 0 12px 24px -10px rgba(180, 55, 236, 0.65);
        }

        .btn-submit:hover {
            filter: brightness(1.09);
        }

        .btn-submit:active {
            transform: scale(0.99);
        }

        .btn-submit:focus-visible {
            outline: 2px solid #E9D5FF;
            outline-offset: 3px;
        }

        .error-box {
            display: flex;
            align-items: center;
            gap: 9px;
            background: rgba(185, 28, 28, 0.22);
            border: 1px solid rgba(252, 165, 165, 0.35);
            color: #FECACA;
            border-radius: 12px;
            padding: 11px 14px;
            font-size: 0.85rem;
            margin-bottom: 18px;
        }

        @media (max-width: 767.98px) {
            body {
                padding: 16px 12px;
            }

            .login-shell {
                background: linear-gradient(
                    180deg,
                    #180526 0%,
                    #240B38 40%,
                    #34134F 74%,
                    #411B68 100%
                );
            }

            .visual-panel {
                min-height: auto;
                padding: 28px 24px 22px;
            }

            .hands-stage {
                max-width: 150px;
                margin-bottom: 12px;
            }

            .visual-wordmark {
                font-size: 1.6rem;
                margin-bottom: 6px;
            }

            .form-panel {
                padding: 24px 24px 32px;
                background: transparent;
            }
        }
    </style>
</head>
<body>
    <main class="login-shell">
        <div class="row g-0">
            <div class="col-md-5 visual-panel">
                <img src="{{ asset('images/star-blob.png') }}" alt="" class="visual-star-top" aria-hidden="true">
                <img src="{{ asset('images/star-blob.png') }}" alt="" class="visual-star-bottom" aria-hidden="true">

                <div class="hands-stage">
                    <div class="hands-glow" aria-hidden="true"></div>
                    <img src="{{ asset('images/xema-hands.png') }}" alt="Ilustrasi Xema Wallet" class="visual-illustration">
                </div>
                <div class="visual-wordmark">xema</div>
                <p class="visual-caption">
                    Pantau transaksi, saldo pengguna, dan laporan dompet dari satu halaman.
                </p>
            </div>

            <div class="col-md-7 form-panel">
                <div class="emboss-layer" aria-hidden="true">
                    <span class="emboss-shape s1"></span>
                    <span class="emboss-shape s2"></span>
                    <span class="emboss-shape s3"></span>
                    <span class="emboss-shape s4"></span>
                    <span class="emboss-ring"></span>
                </div>

                <div class="form-content">
                    <h1 class="form-heading">Masuk Admin</h1>
                    <p class="form-sub">Gunakan email dan kata sandi pengelola Xema.</p>

                    @if ($errors->any())
                        <div class="error-box" role="alert">
                            <i class="bi bi-exclamation-circle-fill shrink-0"></i>
                            <span>{{ $errors->first() }}</span>
                        </div>
                    @endif

                    <form method="POST" action="{{ route('admin.login.submit') }}" id="adminLoginForm">
                        @csrf

                        <div class="mb-3">
                            <label for="email" class="field-label">Email</label>
                            <div class="field-wrap">
                                <i class="bi bi-envelope field-icon" aria-hidden="true"></i>
                                <input
                                    id="email"
                                    type="email"
                                    name="email"
                                    value="{{ old('email') }}"
                                    class="field-input"
                                    placeholder="admin@xema.id"
                                    autocomplete="email"
                                    required
                                    autofocus
                                >
                            </div>
                        </div>

                        <div class="mb-3">
                            <label for="password" class="field-label">Kata Sandi</label>
                            <div class="field-wrap">
                                <i class="bi bi-lock field-icon" aria-hidden="true"></i>
                                <input
                                    id="password"
                                    type="password"
                                    name="password"
                                    class="field-input has-toggle"
                                    placeholder="Masukkan kata sandi"
                                    autocomplete="current-password"
                                    required
                                >
                                <button
                                    type="button"
                                    class="password-toggle"
                                    id="togglePassword"
                                    aria-label="Tampilkan atau sembunyikan kata sandi"
                                >
                                    <i class="bi bi-eye" id="toggleIcon" aria-hidden="true"></i>
                                </button>
                            </div>
                        </div>

                        <div class="mb-4">
                            <label class="remember-check">
                                <input type="checkbox" name="remember" value="1" {{ old('remember') ? 'checked' : '' }}>
                                <span>Ingat sesi masuk</span>
                            </label>
                        </div>

                        <button type="submit" class="btn-submit" id="submitBtn">Masuk</button>
                    </form>
                </div>
            </div>
        </div>
    </main>

    <script>
        const toggleBtn = document.getElementById('togglePassword');
        const passwordInput = document.getElementById('password');
        const toggleIcon = document.getElementById('toggleIcon');

        toggleBtn.addEventListener('click', () => {
            const isHidden = passwordInput.type === 'password';
            passwordInput.type = isHidden ? 'text' : 'password';
            toggleIcon.classList.toggle('bi-eye', !isHidden);
            toggleIcon.classList.toggle('bi-eye-slash', isHidden);
        });

        document.getElementById('adminLoginForm').addEventListener('submit', () => {
            const btn = document.getElementById('submitBtn');
            btn.disabled = true;
            btn.textContent = 'Memeriksa...';
        });
    </script>
</body>
</html>
