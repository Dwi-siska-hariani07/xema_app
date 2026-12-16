<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class EwalletAccount extends Model
{
    protected $fillable = [
        'merchant',
        'phone',
        'account_name',
        'is_active',
    ];

    protected $casts = [
        'is_active' => 'boolean',
    ];

    public static function normalizePhone(string $raw): string
    {
        $digits = preg_replace('/[^0-9]/', '', $raw) ?? '';
        if (str_starts_with($digits, '62')) {
            $digits = '0' . substr($digits, 2);
        }
        return $digits;
    }

    /**
     * Mengembalikan standar panjang digit berdasarkan jenis provider/operator di Indonesia.
     * Contoh: Telkomsel (0812) maks 12 digit, by.U (0851) / Tri / Axis maks 13 digit.
     *
     * @return array{operator: string, min: int, max: int}|null
     */
    public static function operatorSpecForPhone(string $digits): ?array
    {
        if (strlen($digits) < 4) {
            return null;
        }
        $prefix4 = substr($digits, 0, 4);

        $map = [
            // Telkomsel (Halo/Simpati/AS/Loop: standar 10-12 digit; by.U 0851: sampai 13 digit)
            '0811' => ['operator' => 'Telkomsel', 'min' => 10, 'max' => 12],
            '0812' => ['operator' => 'Telkomsel', 'min' => 10, 'max' => 12],
            '0813' => ['operator' => 'Telkomsel', 'min' => 10, 'max' => 12],
            '0821' => ['operator' => 'Telkomsel', 'min' => 10, 'max' => 12],
            '0822' => ['operator' => 'Telkomsel', 'min' => 10, 'max' => 12],
            '0823' => ['operator' => 'Telkomsel', 'min' => 10, 'max' => 12],
            '0852' => ['operator' => 'Telkomsel', 'min' => 10, 'max' => 12],
            '0853' => ['operator' => 'Telkomsel', 'min' => 10, 'max' => 12],
            '0851' => ['operator' => 'by.U / Telkomsel', 'min' => 10, 'max' => 13],
            // Indosat Ooredoo (standar 10-12 digit)
            '0814' => ['operator' => 'Indosat', 'min' => 10, 'max' => 12],
            '0815' => ['operator' => 'Indosat', 'min' => 10, 'max' => 12],
            '0816' => ['operator' => 'Indosat', 'min' => 10, 'max' => 12],
            '0855' => ['operator' => 'Indosat', 'min' => 10, 'max' => 12],
            '0856' => ['operator' => 'Indosat', 'min' => 10, 'max' => 12],
            '0857' => ['operator' => 'Indosat', 'min' => 10, 'max' => 12],
            '0858' => ['operator' => 'Indosat', 'min' => 10, 'max' => 12],
            // XL Axiata (standar 10-12 digit)
            '0817' => ['operator' => 'XL', 'min' => 10, 'max' => 12],
            '0818' => ['operator' => 'XL', 'min' => 10, 'max' => 12],
            '0819' => ['operator' => 'XL', 'min' => 10, 'max' => 12],
            '0859' => ['operator' => 'XL', 'min' => 10, 'max' => 12],
            '0877' => ['operator' => 'XL', 'min' => 10, 'max' => 12],
            '0878' => ['operator' => 'XL', 'min' => 10, 'max' => 12],
            // AXIS (standar sampai 13 digit)
            '0831' => ['operator' => 'AXIS', 'min' => 10, 'max' => 13],
            '0832' => ['operator' => 'AXIS', 'min' => 10, 'max' => 13],
            '0833' => ['operator' => 'AXIS', 'min' => 10, 'max' => 13],
            '0838' => ['operator' => 'AXIS', 'min' => 10, 'max' => 13],
            // Tri / 3 (standar sampai 13 digit)
            '0895' => ['operator' => 'Tri', 'min' => 10, 'max' => 13],
            '0896' => ['operator' => 'Tri', 'min' => 10, 'max' => 13],
            '0897' => ['operator' => 'Tri', 'min' => 10, 'max' => 13],
            '0898' => ['operator' => 'Tri', 'min' => 10, 'max' => 13],
            '0899' => ['operator' => 'Tri', 'min' => 10, 'max' => 13],
            // Smartfren (standar 10-12 digit)
            '0881' => ['operator' => 'Smartfren', 'min' => 10, 'max' => 12],
            '0882' => ['operator' => 'Smartfren', 'min' => 10, 'max' => 12],
            '0883' => ['operator' => 'Smartfren', 'min' => 10, 'max' => 12],
            '0884' => ['operator' => 'Smartfren', 'min' => 10, 'max' => 12],
            '0885' => ['operator' => 'Smartfren', 'min' => 10, 'max' => 12],
            '0886' => ['operator' => 'Smartfren', 'min' => 10, 'max' => 12],
            '0887' => ['operator' => 'Smartfren', 'min' => 10, 'max' => 12],
            '0888' => ['operator' => 'Smartfren', 'min' => 10, 'max' => 12],
            '0889' => ['operator' => 'Smartfren', 'min' => 10, 'max' => 12],
        ];

        return $map[$prefix4] ?? null;
    }

    public static function isValidIndonesianMobilePrefix(string $digits): bool
    {
        return static::operatorSpecForPhone($digits) !== null;
    }

    public static function fallbackNameForPhone(string $digits): string
    {
        $names = [
            'Annisa Rahma',
            'Dewi Lestari',
            'Nadia Pratama',
            'Bagas Saputra',
            'Fajar Nugroho',
            'Tasya Amanda',
            'Rizky Maulana',
            'Putri Wulandari',
        ];
        $sum = array_sum(array_map('ord', str_split($digits)));
        return $names[$sum % count($names)];
    }

    public static function seedDefaultsIfEmpty(): void
    {
        if (static::query()->exists()) {
            return;
        }

        $defaults = [
            ['merchant' => 'DANA', 'phone' => '082273013438', 'account_name' => 'Annisa Liandes'],
            ['merchant' => 'DANA', 'phone' => '085189898989', 'account_name' => 'Annisa Liandes'],
            ['merchant' => 'DANA', 'phone' => '081234567890', 'account_name' => 'Rina Putri'],
            ['merchant' => 'DANA', 'phone' => '085711223344', 'account_name' => 'Budi Santoso'],
            ['merchant' => 'GoPay', 'phone' => '082273013438', 'account_name' => 'Annisa Liandes'],
            ['merchant' => 'GoPay', 'phone' => '085189898989', 'account_name' => 'Annisa Liandes'],
            ['merchant' => 'GoPay', 'phone' => '081234567890', 'account_name' => 'Rina Putri'],
            ['merchant' => 'ShopeePay', 'phone' => '082273013438', 'account_name' => 'Annisa Liandes'],
            ['merchant' => 'ShopeePay', 'phone' => '085189898989', 'account_name' => 'Annisa Liandes'],
            ['merchant' => 'ShopeePay', 'phone' => '085711223344', 'account_name' => 'Budi Santoso'],
        ];

        foreach ($defaults as $row) {
            static::firstOrCreate(
                ['merchant' => $row['merchant'], 'phone' => $row['phone']],
                ['account_name' => $row['account_name'], 'is_active' => true]
            );
        }
    }
}
