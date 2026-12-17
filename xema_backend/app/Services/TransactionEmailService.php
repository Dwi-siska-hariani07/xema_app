<?php

namespace App\Services;

use App\Mail\OutgoingTransactionNotificationMail;
use App\Models\Transaction;
use App\Models\User;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Facades\Mail;

class TransactionEmailService
{
    public const OUTGOING_TYPES = [
        'pulsa',
        'kuota',
        'pln',
        'transfer',
        'tarik_tunai',
        'beli_emas',
        'ewallet',
        'game',
    ];

    /**
     * Mengirim email notifikasi pengeluaran ke Gmail/email pengguna
     * ketika transaksi pengeluaran berhasil diselesaikan.
     */
    public function sendIfOutgoing(User $user, Transaction $transaction): bool
    {
        if ($transaction->status !== 'success') {
            return false;
        }

        if (! in_array($transaction->type, self::OUTGOING_TYPES, true)) {
            return false;
        }

        $recipient = trim((string) $user->email);
        if ($recipient === '' || ! filter_var($recipient, FILTER_VALIDATE_EMAIL)) {
            return false;
        }

        try {
            Mail::to($recipient)->send(
                new OutgoingTransactionNotificationMail($user, $transaction)
            );

            return true;
        } catch (\Throwable $e) {
            Log::warning('Gagal mengirim email notifikasi transaksi pengeluaran: '.$e->getMessage(), [
                'user_id' => $user->id,
                'email' => $recipient,
                'reference_no' => $transaction->reference_no,
            ]);

            return false;
        }
    }
}

