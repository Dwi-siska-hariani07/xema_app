<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class PlnTransaction extends Model
{
    public const STATUS_PENDING = 'PENDING';
    public const STATUS_SUCCESS = 'SUCCESS';
    public const STATUS_FAILED = 'FAILED';
    public const STATUS_EXPIRED = 'EXPIRED';

    protected $fillable = [
        'order_id',
        'user_id',
        'idpel',
        'tipe_layanan',
        'nominal',
        'admin_bank',
        'total_bayar',
        'status',
        'token_stroom',
        'nomor_referensi',
        'midtrans_snap_token',
        'midtrans_redirect_url',
    ];

    protected function casts(): array
    {
        return [
            'nominal' => 'integer',
            'admin_bank' => 'integer',
            'total_bayar' => 'integer',
        ];
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    public function customer(): BelongsTo
    {
        return $this->belongsTo(PlnCustomer::class, 'idpel', 'idpel');
    }

    /**
     * Menghasilkan 20 digit token stroom acak dengan format "XXXX XXXX XXXX XXXX XXXX".
     */
    public static function generateTokenStroom(): string
    {
        $groups = [];
        for ($i = 0; $i < 5; $i++) {
            $groups[] = str_pad((string) random_int(0, 9999), 4, '0', STR_PAD_LEFT);
        }
        return implode(' ', $groups);
    }
}
