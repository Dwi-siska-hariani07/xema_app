<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class PlnCustomer extends Model
{
    public const SERVICE_PRABAYAR = 'PRABAYAR';
    public const SERVICE_PASCABAYAR = 'PASCABAYAR';

    protected $fillable = [
        'idpel',
        'nama_pelanggan',
        'tarif_daya',
        'tipe_layanan',
        'periode_tagihan',
        'jumlah_lembar',
        'nominal_tagihan',
        'denda',
        'status_lunas',
    ];

    protected function casts(): array
    {
        return [
            'jumlah_lembar' => 'integer',
            'nominal_tagihan' => 'integer',
            'denda' => 'integer',
            'status_lunas' => 'boolean',
        ];
    }

    /**
     * Menyamarkan nama pelanggan PLN seperti "LISA ARUNIA" -> "LI** AR****" atau "L*** A*****".
     */
    public static function maskName(string $rawName): string
    {
        $words = preg_split('/\s+/', trim($rawName)) ?: [];
        if (empty($words)) {
            return 'X***';
        }

        $maskedWords = array_map(function (string $word) {
            $len = mb_strlen($word);
            if ($len <= 1) {
                return '*';
            }
            if ($len <= 2) {
                return mb_substr($word, 0, 1) . '*';
            }
            $keep = $len >= 5 ? 2 : 1;
            return mb_substr($word, 0, $keep) . str_repeat('*', max(3, $len - $keep));
        }, $words);

        return implode(' ', $maskedWords);
    }

    public static function seedDefaultsIfEmpty(): void
    {
        if (static::query()->exists()) {
            return;
        }

        $defaults = [
            [
                'idpel' => '45994543223',
                'nama_pelanggan' => 'LISA ARUNIA',
                'tarif_daya' => 'R1/900',
                'tipe_layanan' => self::SERVICE_PRABAYAR,
                'periode_tagihan' => null,
                'jumlah_lembar' => 0,
                'nominal_tagihan' => 0,
                'denda' => 0,
                'status_lunas' => false,
            ],
            [
                'idpel' => '531234567890',
                'nama_pelanggan' => 'ANNISA LIANDES',
                'tarif_daya' => 'R1/1300',
                'tipe_layanan' => self::SERVICE_PRABAYAR,
                'periode_tagihan' => null,
                'jumlah_lembar' => 0,
                'nominal_tagihan' => 0,
                'denda' => 0,
                'status_lunas' => false,
            ],
            [
                'idpel' => '171880022135',
                'nama_pelanggan' => 'LISA ARUNIAH',
                'tarif_daya' => 'R1/900',
                'tipe_layanan' => self::SERVICE_PASCABAYAR,
                'periode_tagihan' => 'SEP/26',
                'jumlah_lembar' => 1,
                'nominal_tagihan' => 300000,
                'denda' => 0,
                'status_lunas' => false,
            ],
            [
                'idpel' => '512345678901',
                'nama_pelanggan' => 'BUDI SANTOSO',
                'tarif_daya' => 'R1/1300',
                'tipe_layanan' => self::SERVICE_PASCABAYAR,
                'periode_tagihan' => 'OKT/26',
                'jumlah_lembar' => 2,
                'nominal_tagihan' => 450000,
                'denda' => 15000,
                'status_lunas' => false,
            ],
            [
                'idpel' => '512345678902',
                'nama_pelanggan' => 'SITI RAHMA',
                'tarif_daya' => 'R1/900',
                'tipe_layanan' => self::SERVICE_PASCABAYAR,
                'periode_tagihan' => 'SEP/26',
                'jumlah_lembar' => 0,
                'nominal_tagihan' => 0,
                'denda' => 0,
                'status_lunas' => true,
            ],
            [
                'idpel' => '512345678903',
                'nama_pelanggan' => 'DEDI KURNIAWAN',
                'tarif_daya' => 'R1/2200',
                'tipe_layanan' => self::SERVICE_PASCABAYAR,
                'periode_tagihan' => 'JUN-OKT/26',
                'jumlah_lembar' => 5,
                'nominal_tagihan' => 1250000,
                'denda' => 75000,
                'status_lunas' => false,
            ],
        ];

        foreach ($defaults as $row) {
            static::updateOrCreate(['idpel' => $row['idpel']], $row);
        }
    }
}
