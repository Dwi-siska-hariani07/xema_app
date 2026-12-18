<?php

namespace App\Mail;

use App\Models\Transaction;
use App\Models\User;
use Illuminate\Bus\Queueable;
use Illuminate\Mail\Mailable;
use Illuminate\Mail\Mailables\Content;
use Illuminate\Mail\Mailables\Envelope;
use Illuminate\Queue\SerializesModels;

class OutgoingTransactionNotificationMail extends Mailable
{
    use Queueable, SerializesModels;

    public function __construct(
        public User $user,
        public Transaction $transaction,
    ) {}

    public function envelope(): Envelope
    {
        $formattedTotal = number_format((int) $this->transaction->total_amount, 0, ',', '.');

        return new Envelope(
            subject: "[Xema] Notifikasi Pengeluaran: {$this->transaction->title} (Rp {$formattedTotal})",
        );
    }

    public function content(): Content
    {
        return new Content(
            view: 'emails.outgoing_transaction',
        );
    }

    public static function labelForType(string $type): string
    {
        return match ($type) {
            'game' => 'Top Up Game',
            'pulsa' => 'Pulsa Seluler',
            'kuota' => 'Paket Data / Kuota',
            'pln' => 'Listrik PLN',
            'transfer' => 'Transfer Bank',
            'ewallet' => 'Top Up E-Wallet',
            'tarik_tunai' => 'Tarik Tunai',
            'beli_emas' => 'Pembelian Emas',
            default => strtoupper($type),
        };
    }
}

