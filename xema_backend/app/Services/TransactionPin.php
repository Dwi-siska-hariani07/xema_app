<?php

namespace App\Services;

use App\Models\User;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\RateLimiter;

class TransactionPin
{
    public function verify(User $user, string $pin): void
    {
        $key = 'transaction-pin:'.$user->id;
        abort_if(RateLimiter::tooManyAttempts($key, 5), 429, 'Terlalu banyak percobaan PIN. Coba lagi dalam satu menit.');

        if (! $user->pin_hash || ! Hash::check($pin, $user->pin_hash)) {
            RateLimiter::hit($key, 60);
            abort(422, 'PIN transaksi salah.');
        }

        RateLimiter::clear($key);
    }
}
