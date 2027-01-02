<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Transaction;
use App\Models\User;
use App\Models\Wallet;
use App\Services\FcmService;
use App\Services\TransactionEmailService;
use App\Services\TransactionPin;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;
use Symfony\Component\HttpKernel\Exception\HttpException;

class GoldController extends Controller
{
    private const SCALE = 10000;

    private const MINIMUM_SELL_AMOUNT = 100000;

    private const PRICES = ['buy' => 2300000, 'sell' => 2250000];

    private const LIMITS = ['buy' => 2500000, 'sell' => 1000000];

    public function __construct(private TransactionPin $pin) {}

    public function summary(Request $request): JsonResponse
    {
        return DB::transaction(function () use ($request) {
            $wallet = Wallet::where('user_id', $request->user()->id)->sharedLock()->firstOrFail();

            return response()->json($this->snapshot($wallet, now('Asia/Jakarta')->toDateString()));
        });
    }

    public function buy(Request $request): JsonResponse
    {
        return $this->trade($request, 'buy');
    }

    public function sell(Request $request): JsonResponse
    {
        return $this->trade($request, 'sell');
    }

    public function sellQuote(Request $request): JsonResponse
    {
        $input = $request->validate([
            'amount' => 'required_without:units|prohibits:units|integer|min:1|max:1000000000',
            'units' => 'required_without:amount|prohibits:amount|integer|min:1|max:1000000',
        ]);

        return DB::transaction(function () use ($request, $input) {
            $wallet = Wallet::where('user_id', $request->user()->id)->sharedLock()->firstOrFail();
            $summary = $this->snapshot($wallet, now('Asia/Jakarta')->toDateString());
            $amount = isset($input['amount']) ? (int) $input['amount'] : null;
            $price = self::PRICES['sell'];
            $units = isset($input['units']) ? (int) $input['units'] : intdiv($amount * self::SCALE + $price - 1, $price);
            $payment = $this->saleAmounts($units, $amount);
            $this->validateSale($wallet, $units, (int) $summary['sell_left'], $payment['amount']);

            return response()->json($summary + ['quote' => $payment]);
        });
    }

    private function validateSale(Wallet $wallet, int $units, int $unitsLeft, int $amount): void
    {
        abort_if($amount < self::MINIMUM_SELL_AMOUNT, 422, 'Minimal jual Rp100.000.');
        abort_if($units > $unitsLeft, 422, 'Limit jual 100 gram per hari terlampaui.');
        abort_if($units > (int) round($wallet->gold_grams * self::SCALE), 422, 'Saldo emas tidak cukup.');
    }

    /** @return array{units: int, price: int, amount: int, admin_fee: int, tax: int, total_amount: int} */
    private function saleAmounts(int $units, ?int $legacyAmount = null): array
    {
        $price = self::PRICES['sell'];
        $amount = $legacyAmount ?? intdiv($units * $price, self::SCALE);
        $adminFee = 0;
        $tax = $amount > 10000000 ? intdiv($amount + 200, 400) : 0;

        return [
            'units' => $units,
            'price' => $price,
            'amount' => $amount,
            'admin_fee' => $adminFee,
            'tax' => $tax,
            'total_amount' => $amount - $adminFee - $tax,
        ];
    }

    private function snapshot(Wallet $wallet, string $day): array
    {
        $history = DB::table('gold_trades')->where('user_id', $wallet->user_id);
        $cost = $wallet->gold_grams > 0 ? (clone $history)->latest('id')->value('cost_after') : 0;
        $used = $history->where('trade_day', $day)->groupBy('side')
            ->selectRaw('side, SUM(units) AS used')->pluck('used', 'side');

        return [
            'balance' => $wallet->balance,
            'gold_grams' => $wallet->gold_grams,
            // Legacy holdings may have no recorded purchase price.
            'cost' => $cost === null ? null : (int) $cost,
            'prices' => self::PRICES,
            'minimum_sell_amount' => self::MINIMUM_SELL_AMOUNT,
            'day' => $day,
            'buy_left' => self::LIMITS['buy'] - ($used['buy'] ?? 0),
            'sell_left' => self::LIMITS['sell'] - ($used['sell'] ?? 0),
        ];
    }

    private function trade(Request $request, string $side): JsonResponse
    {
        $buy = $side === 'buy';
        $input = $request->validate([
            'amount' => $buy ? 'required|integer|min:1|max:1000000000' : 'required_without:units|prohibits:units|integer|min:1|max:1000000000',
            'units' => $buy ? 'prohibited' : 'sometimes|required|integer|min:1|max:1000000',
            'pin' => 'required|string|digits:6',
            'request_id' => 'required|string|alpha_dash:ascii|max:64',
            'expected_price' => 'required_with:units|integer|min:1',
            'expected_total' => 'required_with:units|integer|min:0',
        ]);

        return DB::transaction(function () use ($request, $input, $side, $buy) {
            $user = User::lockForUpdate()->findOrFail($request->user()->id);
            try {
                $this->pin->verify($user, $input['pin']);
            } catch (HttpException $error) {
                // Commit failed attempts even with the database cache driver.
                return response()->json(['message' => $error->getMessage()], $error->getStatusCode());
            }

            $wallet = Wallet::where('user_id', $user->id)->lockForUpdate()->firstOrFail();
            $now = now('Asia/Jakarta');
            $day = $now->toDateString();
            $amount = isset($input['amount']) ? (int) $input['amount'] : null;
            $price = self::PRICES[$side];
            $scaled = ($amount ?? 0) * self::SCALE;
            $units = isset($input['units']) ? (int) $input['units'] : intdiv($scaled + ($buy ? 0 : $price - 1), $price);
            $payment = $buy
                ? ['units' => $units, 'price' => $price, 'amount' => $amount, 'admin_fee' => 0, 'tax' => 0, 'total_amount' => $amount]
                : $this->saleAmounts($units, $amount);
            $previous = DB::table('gold_trades')->where('user_id', $user->id)
                ->where('request_id', $input['request_id'])->first();
            $summary = $this->snapshot($wallet, $day);
            if ($previous) {
                $matches = isset($input['units'])
                    ? (int) $previous->units === $units
                        && (int) $previous->price === (int) $input['expected_price']
                        && (int) $previous->total_amount === (int) $input['expected_total']
                    : (int) $previous->amount === $amount
                        && (! isset($input['expected_price']) || (int) $previous->price === (int) $input['expected_price'])
                        && (! isset($input['expected_total']) || (int) $previous->total_amount === (int) $input['expected_total']);
                abort_if($previous->side !== $side || ! $matches, 409, 'ID transaksi sudah dipakai.');

                return response()->json($summary + ['trade' => $previous]);
            }

            abort_if((int) ($input['expected_price'] ?? $price) !== $price, 409, 'Harga berubah. Buka kembali halaman emas.');
            $net = $payment['total_amount'];
            abort_if(isset($input['expected_total']) && (int) $input['expected_total'] !== $net, 409, 'Total berubah. Konfirmasi kembali pencairan.');
            $held = (int) round($wallet->gold_grams * self::SCALE);
            if ($buy) {
                abort_if($amount < 50000 && $units < 1000, 422, 'Minimal beli Rp50.000 atau 0,1 gram.');
                abort_if($scaled > $summary['buy_left'] * $price, 422, 'Limit emas harian terlampaui.');
                abort_if($amount > $wallet->balance, 422, 'Saldo Xema tidak cukup.');
            } else {
                $this->validateSale($wallet, $units, (int) $summary['sell_left'], $payment['amount']);
            }

            $remaining = $held + ($buy ? $units : -$units);
            $cost = $summary['cost'];
            if ($cost !== null) {
                $cost = $buy ? $cost + $amount : (int) round($cost * ($remaining / $held));
            }
            $wallet->gold_grams = $remaining / self::SCALE;
            $wallet->balance += $buy ? -$amount : $net;
            $wallet->save();

            $trade = $payment + [
                'user_id' => $user->id,
                'request_id' => $input['request_id'],
                'reference_no' => 'EM-'.Str::upper(Str::random(12)),
                'trade_day' => $day,
                'side' => $side,
                'status' => 'success',
                'cost_after' => $remaining === 0 ? 0 : $cost,
                'executed_at' => $now->toIso8601String(),
            ];
            DB::table('gold_trades')->insert($trade);
            $transaction = Transaction::create([
                'user_id' => $user->id,
                'reference_no' => $trade['reference_no'],
                'type' => $buy ? 'beli_emas' : 'jual_emas',
                'title' => $buy ? 'Beli Tabungan Emas' : 'Jual Tabungan Emas',
                'payment_method' => 'Saldo Xema Wallet',
                'provider' => 'Xema Gold',
                'amount' => $payment['amount'],
                'admin_fee' => $payment['admin_fee'],
                'total_amount' => $net,
                'status' => 'success',
                'metadata' => ['grams' => $units / self::SCALE, 'price' => $price, 'pph22' => $payment['tax']],
            ]);

            DB::afterCommit(function () use ($user, $transaction, $trade, $net, $units, $buy) {
                if ($buy) {
                    app(TransactionEmailService::class)->sendIfOutgoing($user, $transaction);
                }

                try {
                    $formatted = number_format($net, 0, ',', '.');
                    if ($buy) {
                        $gramsFormatted = number_format($units / self::SCALE, 4, ',', '.');
                        $title = 'Pembelian emas berhasil';
                        $body = "Pembelian {$gramsFormatted} g emas (Rp {$formatted}) berhasil. Referensi: {$trade['reference_no']}.";
                    } else {
                        $title = 'Penjualan emas berhasil';
                        $body = "Rp {$formatted} masuk ke saldo XEMA. Referensi: {$trade['reference_no']}.";
                    }

                    app(FcmService::class)->sendToUser($user, $title, $body, 'transaction');
                } catch (\Throwable $error) {
                    report($error);
                }
            });

            return response()->json($this->snapshot($wallet, $day) + ['trade' => $trade], 201);
        }, 3);
    }
}
