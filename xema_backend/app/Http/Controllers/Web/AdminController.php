<?php

namespace App\Http\Controllers\Web;

use App\Http\Controllers\Api\PlnController;
use App\Http\Controllers\Api\TransactionController;
use App\Http\Controllers\Controller;
use App\Models\EwalletAccount;
use App\Models\PlnTransaction;
use App\Models\PushNotification;
use App\Models\Transaction;
use App\Models\User;
use App\Models\Wallet;
use App\Services\FcmService;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Auth;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Str;
use Illuminate\Validation\Rule;
use Illuminate\View\View;
use Symfony\Component\HttpFoundation\StreamedResponse;

class AdminController extends Controller
{
    private function ensureAdmin(): void
    {
        abort_unless(Auth::check() && Auth::user()->role === 'admin', 403, 'Akses khusus Admin Xema.');
    }

    public function dashboard(): View
    {
        $this->ensureAdmin();

        $stats = [
            'total_users' => User::count(),
            'total_balance' => (int) Wallet::sum('balance'),
            'total_transactions' => Transaction::count(),
            'total_volume' => (int) Transaction::where('status', 'success')->sum('total_amount'),
            'total_notifications' => PushNotification::count(),
            'pending_transactions' => Transaction::where('status', 'pending')->count(),
            'success_transactions' => Transaction::where('status', 'success')->count(),
            'failed_transactions' => Transaction::where('status', 'failed')->count(),
            'midtrans_transactions' => Transaction::whereNotNull('payment_gateway_url')->count(),
            'total_admin_revenue' => (int) Transaction::where('status', 'success')->sum('admin_fee'),
        ];

        $recentTransactions = Transaction::with('user')->latest()->limit(8)->get();
        $recentNotifications = PushNotification::with('user')->latest()->limit(5)->get();

        $typeSummary = Transaction::select('type', DB::raw('COUNT(*) as count'), DB::raw('SUM(total_amount) as total'))
            ->groupBy('type')
            ->get();

        return view('admin.dashboard', compact('stats', 'recentTransactions', 'recentNotifications', 'typeSummary'));
    }

    public function users(Request $request): View
    {
        $this->ensureAdmin();

        $search = trim((string) $request->query('q', ''));
        $users = User::with('wallet')
            ->when($search !== '', function ($query) use ($search) {
                $query->where(function ($sub) use ($search) {
                    $sub->where('name', 'like', "%{$search}%")
                        ->orWhere('email', 'like', "%{$search}%")
                        ->orWhere('phone', 'like', "%{$search}%");
                });
            })
            ->latest()
            ->paginate(12)
            ->withQueryString();

        $userStats = [
            'total' => User::count(),
            'total_balance' => (int) Wallet::sum('balance'),
            'total_points' => (int) Wallet::sum('xema_points'),
            'total_gold' => (float) Wallet::sum('gold_grams'),
        ];

        return view('admin.users', compact('users', 'search', 'userStats'));
    }

    /**
     * Query transaksi admin yang dipakai bersama oleh halaman tabel dan ekspor CSV.
     *
     * @return array{query: \Illuminate\Database\Eloquent\Builder, type: string, status: string, gateway: string, search: string, dateFrom: string, dateTo: string, userId: string}
     */
    private function buildTransactionsQuery(Request $request): array
    {
        $type = trim((string) $request->query('type', ''));
        $status = trim((string) $request->query('status', ''));
        $gateway = trim((string) $request->query('gateway', ''));
        $search = trim((string) $request->query('q', ''));
        $dateFrom = trim((string) $request->query('date_from', ''));
        $dateTo = trim((string) $request->query('date_to', ''));
        $userId = trim((string) $request->query('user_id', ''));

        $query = Transaction::with('user')
            ->when($type !== '', fn ($q) => $q->where('type', $type))
            ->when($status !== '', fn ($q) => $q->where('status', $status))
            ->when($gateway === 'midtrans', fn ($q) => $q->whereNotNull('payment_gateway_url'))
            ->when($userId !== '' && ctype_digit($userId), fn ($q) => $q->where('user_id', (int) $userId))
            ->when($dateFrom !== '', fn ($q) => $q->whereDate('created_at', '>=', $dateFrom))
            ->when($dateTo !== '', fn ($q) => $q->whereDate('created_at', '<=', $dateTo))
            ->when($search !== '', function ($query) use ($search) {
                $query->where(function ($sub) use ($search) {
                    $sub->where('reference_no', 'like', "%{$search}%")
                        ->orWhere('title', 'like', "%{$search}%")
                        ->orWhere('target_number', 'like', "%{$search}%")
                        ->orWhereHas('user', fn ($u) => $u->where('name', 'like', "%{$search}%"));
                });
            });

        return compact('query', 'type', 'status', 'gateway', 'search', 'dateFrom', 'dateTo', 'userId');
    }

    public function transactions(Request $request): View
    {
        $this->ensureAdmin();

        $built = $this->buildTransactionsQuery($request);
        $transactions = $built['query']->latest()->paginate(15)->withQueryString();

        $txStats = [
            'total' => Transaction::count(),
            'success' => Transaction::where('status', 'success')->count(),
            'pending' => Transaction::where('status', 'pending')->count(),
            'failed' => Transaction::where('status', 'failed')->count(),
        ];

        return view('admin.transactions', [
            'transactions' => $transactions,
            'type' => $built['type'],
            'status' => $built['status'],
            'gateway' => $built['gateway'],
            'search' => $built['search'],
            'dateFrom' => $built['dateFrom'],
            'dateTo' => $built['dateTo'],
            'userId' => $built['userId'],
            'txStats' => $txStats,
        ]);
    }

    public function exportTransactions(Request $request): StreamedResponse
    {
        $this->ensureAdmin();

        $built = $this->buildTransactionsQuery($request);
        $filename = 'laporan-transaksi-xema-' . date('Ymd-His') . '.csv';

        return response()->streamDownload(function () use ($built) {
            $out = fopen('php://output', 'w');
            // UTF-8 BOM agar karakter & angka terbuka rapi di Microsoft Excel
            fwrite($out, "\xEF\xBB\xBF");
            fputcsv($out, [
                'Referensi',
                'Waktu',
                'Pengguna',
                'Email',
                'Layanan',
                'Judul',
                'Nomor Tujuan',
                'Provider',
                'Metode Bayar',
                'Nominal',
                'Biaya Admin',
                'Total',
                'Status',
            ]);

            $built['query']->latest()->chunk(200, function ($rows) use ($out) {
                foreach ($rows as $tx) {
                    fputcsv($out, [
                        $tx->reference_no,
                        $tx->created_at?->format('Y-m-d H:i:s') ?? '-',
                        $tx->user?->name ?? '-',
                        $tx->user?->email ?? '-',
                        strtoupper((string) $tx->type),
                        $tx->title,
                        $tx->target_number ?? '-',
                        $tx->provider ?? '-',
                        $tx->payment_method,
                        $tx->amount,
                        $tx->admin_fee,
                        $tx->total_amount,
                        strtoupper((string) $tx->status),
                    ]);
                }
            });

            fclose($out);
        }, $filename, [
            'Content-Type' => 'text/csv; charset=UTF-8',
        ]);
    }

    public function profile(): View
    {
        $this->ensureAdmin();

        $admin = Auth::user();

        return view('admin.profile', compact('admin'));
    }

    public function updateProfile(Request $request): RedirectResponse
    {
        $this->ensureAdmin();

        $admin = $request->user();
        $phoneInput = trim((string) $request->input('phone', ''));
        $request->merge([
            'phone' => $phoneInput !== '' ? $phoneInput : null,
        ]);

        $validated = $request->validate([
            'name' => ['required', 'string', 'max:120'],
            'phone' => ['nullable', 'string', 'max:25', Rule::unique('users', 'phone')->ignore($admin->id)],
            'password' => ['nullable', 'string', 'min:6', 'confirmed'],
        ], [
            'phone.unique' => 'Nomor handphone tersebut sudah terdaftar pada akun lain.',
        ]);

        $updates = [
            'name' => trim($validated['name']),
            'phone' => $validated['phone'] ?? null,
        ];

        if (! empty($validated['password'])) {
            $updates['password'] = Hash::make($validated['password']);
        }

        $admin->update($updates);

        return back()->with('success', 'Profil akun administrator berhasil diperbarui.');
    }

    public function confirmTransaction(Transaction $transaction, FcmService $fcmService): RedirectResponse
    {
        $this->ensureAdmin();

        if ($transaction->status !== 'pending') {
            return back()->with('success', "Transaksi {$transaction->reference_no} sudah berstatus {$transaction->status}.");
        }

        $settled = TransactionController::settlePending($transaction, $fcmService);
        if ($settled->status === 'failed') {
            $reason = $settled->metadata['failure_reason'] ?? 'Saldo tidak mencukupi atau token sudah hangus.';

            return back()->with('error', "Transaksi {$transaction->reference_no} gagal dikonfirmasi: {$reason}");
        }

        if ($transaction->type === 'pln') {
            $plnTx = PlnTransaction::where('order_id', $transaction->reference_no)->first();
            if ($plnTx && $plnTx->status === PlnTransaction::STATUS_PENDING) {
                PlnController::settleFromAdmin($plnTx, $fcmService);
            }
        }

        return back()->with('success', "Pembayaran {$transaction->reference_no} berhasil dikonfirmasi lunas. Aplikasi user otomatis diperbarui.");
    }

    public function syncTransaction(Transaction $transaction, FcmService $fcmService): RedirectResponse
    {
        $this->ensureAdmin();

        if ($transaction->status !== 'pending') {
            return back()->with('success', "Transaksi {$transaction->reference_no} sudah berstatus {$transaction->status}.");
        }

        if ($transaction->type === 'pln') {
            $plnTx = PlnTransaction::where('order_id', $transaction->reference_no)->first();
            if ($plnTx) {
                $updatedPln = PlnController::syncFromMidtrans($plnTx, $fcmService);
                if ($updatedPln->status === PlnTransaction::STATUS_SUCCESS) {
                    return back()->with('success', "Sync Midtrans berhasil: {$transaction->reference_no} sudah Settlement & Token PLN diterbitkan.");
                }
                if (in_array($updatedPln->status, [PlnTransaction::STATUS_FAILED, PlnTransaction::STATUS_EXPIRED], true)) {
                    $transaction->update(['status' => 'failed']);

                    return back()->withErrors(['sync' => "Midtrans melaporkan {$transaction->reference_no} {$updatedPln->status}."]);
                }

                return back()->with('success', "Status {$transaction->reference_no} di Midtrans masih PENDING (menunggu pembayaran).");
            }
        }

        $syncedStatus = TransactionController::syncPendingFromMidtrans($transaction, $fcmService);

        if ($syncedStatus === 'success') {
            return back()->with('success', "Sync Midtrans berhasil: {$transaction->reference_no} sudah Settlement & status diperbarui.");
        }
        if ($syncedStatus === 'failed') {
            return back()->withErrors(['sync' => "Transaksi {$transaction->reference_no} berstatus gagal/kedaluwarsa di Midtrans."]);
        }

        return back()->with('success', "Status {$transaction->reference_no} di Midtrans masih PENDING (menunggu pembayaran).");
    }

    public function notifications(): View
    {
        $this->ensureAdmin();

        $notifications = PushNotification::with('user')->latest()->paginate(15);
        $users = User::orderBy('name')->get(['id', 'name', 'email', 'fcm_token']);
        $notifStats = [
            'total' => PushNotification::count(),
            'sent' => PushNotification::where('fcm_status', 'sent')->count(),
            'inbox' => PushNotification::whereIn('fcm_status', ['inbox_only', 'simulated'])->count(),
        ];

        return view('admin.notifications', compact('notifications', 'users', 'notifStats'));
    }

    public function sendNotification(Request $request, FcmService $fcmService): RedirectResponse
    {
        $this->ensureAdmin();

        $validated = $request->validate([
            'user_id' => ['nullable', 'exists:users,id'],
            'title' => ['required', 'string', 'max:120'],
            'body' => ['required', 'string', 'max:500'],
            'type' => ['required', 'string', 'in:promo,transaction,system'],
        ]);

        if (! empty($validated['user_id'])) {
            $target = User::findOrFail($validated['user_id']);
            $notification = $fcmService->sendToUser($target, $validated['title'], $validated['body'], $validated['type']);

            return match ($notification->fcm_status) {
                'sent' => back()->with('success', 'Notifikasi berhasil dikirim ke perangkat dan kotak masuk pengguna.'),
                'simulated' => back()->with('success', 'Notifikasi berhasil disimpan ke kotak masuk pengguna.'),
                default => back()->withErrors(['notification' => 'Pengiriman notifikasi perangkat gagal. Pesan tetap tersimpan di kotak masuk.']),
            };
        }

        PushNotification::create([
            'user_id' => null,
            'title' => $validated['title'],
            'body' => $validated['body'],
            'type' => $validated['type'],
            'is_read' => false,
            'fcm_status' => 'inbox_only',
        ]);

        return back()->with('success', 'Notifikasi berhasil dikirim ke kotak masuk seluruh pengguna.');
    }

    public function ewallets(Request $request): View
    {
        $this->ensureAdmin();
        EwalletAccount::seedDefaultsIfEmpty();

        $merchantFilter = trim((string) $request->query('merchant', ''));
        $accounts = EwalletAccount::query()
            ->when($merchantFilter !== '', fn ($q) => $q->where('merchant', $merchantFilter))
            ->orderBy('merchant')
            ->orderBy('phone')
            ->get();

        $merchantStats = [
            'total' => EwalletAccount::count(),
            'active' => EwalletAccount::where('is_active', true)->count(),
            'dana' => EwalletAccount::where('merchant', 'DANA')->count(),
            'gopay' => EwalletAccount::where('merchant', 'GoPay')->count(),
            'shopeepay' => EwalletAccount::where('merchant', 'ShopeePay')->count(),
        ];

        return view('admin.ewallets', compact('accounts', 'merchantFilter', 'merchantStats'));
    }

    public function storeEwallet(Request $request): RedirectResponse
    {
        $this->ensureAdmin();

        $validated = $request->validate([
            'merchant' => ['required', 'string', 'in:DANA,GoPay,ShopeePay'],
            'phone' => ['required', 'string', 'max:20'],
            'account_name' => ['required', 'string', 'max:120'],
        ]);

        $phone = EwalletAccount::normalizePhone($validated['phone']);
        $spec = EwalletAccount::operatorSpecForPhone($phone);
        if ($spec === null || strlen($phone) < $spec['min'] || strlen($phone) > $spec['max']) {
            $maxHint = $spec !== null ? "{$spec['min']}–{$spec['max']} digit untuk {$spec['operator']}" : 'prefix operator Indonesia yang valid (misal 0812/0822/0851/0857/0878/0895)';
            return back()->withErrors([
                'phone' => "Nomor harus sesuai standar ({$maxHint}).",
            ])->withInput();
        }

        EwalletAccount::updateOrCreate(
            ['merchant' => $validated['merchant'], 'phone' => $phone],
            ['account_name' => trim($validated['account_name']), 'is_active' => true]
        );

        return back()->with('success', "Akun {$validated['merchant']} ({$phone}) berhasil ditambahkan ke direktori E-Wallet.");
    }

    public function toggleEwallet(EwalletAccount $ewallet): RedirectResponse
    {
        $this->ensureAdmin();
        $ewallet->update(['is_active' => ! $ewallet->is_active]);
        return back()->with('success', "Status akun {$ewallet->merchant} ({$ewallet->phone}) diperbarui.");
    }

    public function deleteEwallet(EwalletAccount $ewallet): RedirectResponse
    {
        $this->ensureAdmin();
        $ewallet->delete();
        return back()->with('success', "Akun {$ewallet->merchant} ({$ewallet->phone}) dihapus.");
    }
}
