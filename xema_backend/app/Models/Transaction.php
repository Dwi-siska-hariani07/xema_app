<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class Transaction extends Model
{
    protected $fillable = [
        'user_id',
        'reference_no',
        'type',
        'title',
        'target_number',
        'provider',
        'payment_method',
        'amount',
        'admin_fee',
        'total_amount',
        'status',
        'payment_gateway_url',
        'metadata',
    ];

    protected function casts(): array
    {
        return [
            'amount' => 'integer',
            'admin_fee' => 'integer',
            'total_amount' => 'integer',
            'metadata' => 'array',
        ];
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }
}
