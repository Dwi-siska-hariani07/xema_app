<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Database\Eloquent\Relations\HasOne;
use Illuminate\Foundation\Auth\User as Authenticatable;
use Illuminate\Notifications\Notifiable;
use Laravel\Sanctum\HasApiTokens;

class User extends Authenticatable
{
    use HasApiTokens, HasFactory, Notifiable;

    protected $fillable = [
        'name',
        'phone',
        'email',
        'birth_date',
        'pin_hash',
        'firebase_uid',
        'auth_provider',
        'fcm_token',
        'role',
        'avatar_url',
        'avatar_base64',
        'address',
        'ktp_number',
        'ktp_file_name',
        'ktp_photo_base64',
        'latitude',
        'longitude',
        'password',
    ];

    protected $hidden = [
        'password',
        'pin_hash',
        'remember_token',
    ];

    protected function casts(): array
    {
        return [
            'email_verified_at' => 'datetime',
            'birth_date' => 'date',
            'password' => 'hashed',
            'latitude' => 'float',
            'longitude' => 'float',
        ];
    }

    public function wallet(): HasOne
    {
        return $this->hasOne(Wallet::class);
    }

    public function transactions(): HasMany
    {
        return $this->hasMany(Transaction::class);
    }

    public function shipments(): HasMany
    {
        return $this->hasMany(Shipment::class);
    }

    public function pushNotifications(): HasMany
    {
        return $this->hasMany(PushNotification::class);
    }

    public static function findByNormalizedPhone(string $rawPhone): ?self
    {
        $digits = preg_replace('/\D+/', '', $rawPhone) ?? '';
        if ($digits === '') {
            return null;
        }

        $localDigits = str_starts_with($digits, '62')
            ? '0' . substr($digits, 2)
            : $digits;
        $intlDigits = str_starts_with($localDigits, '0')
            ? '62' . substr($localDigits, 1)
            : $localDigits;

        return self::query()
            ->whereNotNull('phone')
            ->get()
            ->first(function (self $u) use ($localDigits, $intlDigits) {
                $userDigits = preg_replace('/\D+/', '', (string) $u->phone) ?? '';
                if (str_starts_with($userDigits, '62')) {
                    $userDigits = '0' . substr($userDigits, 2);
                }

                return $userDigits === $localDigits || $userDigits === $intlDigits;
            });
    }
}
