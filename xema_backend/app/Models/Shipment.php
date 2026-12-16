<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class Shipment extends Model
{
    protected $fillable = [
        'user_id',
        'tracking_number',
        'item_name',
        'courier',
        'service',
        'origin_city',
        'destination_city',
        'destination_address',
        'latitude',
        'longitude',
        'weight_gram',
        'shipping_cost',
        'etd',
        'status',
    ];

    protected function casts(): array
    {
        return [
            'latitude' => 'float',
            'longitude' => 'float',
            'weight_gram' => 'integer',
            'shipping_cost' => 'integer',
        ];
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }
}
