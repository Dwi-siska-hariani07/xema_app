<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class Wallet extends Model
{
    protected $fillable = [
        'user_id',
        'balance',
        'xema_points',
        'gold_grams',
    ];

    protected function casts(): array
    {
        return [
            'balance' => 'integer',
            'xema_points' => 'integer',
            'gold_grams' => 'float',
        ];
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }
}
