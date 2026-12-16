<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Shipment;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Str;

class ShipmentController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $shipments = Shipment::where('user_id', $request->user()->id)
            ->latest()
            ->get();

        return response()->json([
            'status' => 'success',
            'data' => $shipments,
        ]);
    }

    /**
     * Cek ongkos kirim ekspedisi (JNE, TIKI, POS) berdasarkan kota tujuan & berat.
     */
    public function rates(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'origin_city' => 'nullable|string|max:80',
            'destination_city' => 'required|string|max:80',
            'weight_gram' => 'required|integer|min:100',
        ]);

        $kg = max(1, (int) ceil($validated['weight_gram'] / 1000));

        return response()->json([
            'status' => 'success',
            'origin_city' => $validated['origin_city'] ?? 'Jakarta Pusat',
            'destination_city' => $validated['destination_city'],
            'weight_gram' => $validated['weight_gram'],
            'rates' => [
                ['courier' => 'jne', 'service' => 'REG', 'cost' => 12000 * $kg, 'etd' => '1-2 hari'],
                ['courier' => 'jne', 'service' => 'YES', 'cost' => 24000 * $kg, 'etd' => '1 hari'],
                ['courier' => 'tiki', 'service' => 'ECO', 'cost' => 11000 * $kg, 'etd' => '2-3 hari'],
                ['courier' => 'pos', 'service' => 'Reguler', 'cost' => 10000 * $kg, 'etd' => '2-4 hari'],
            ],
        ]);
    }

    public function store(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'item_name' => 'nullable|string|max:255',
            'courier' => 'required|string|max:30',
            'service' => 'required|string|max:40',
            'origin_city' => 'nullable|string|max:80',
            'destination_city' => 'required|string|max:80',
            'destination_address' => 'required|string',
            'latitude' => 'nullable|numeric',
            'longitude' => 'nullable|numeric',
            'weight_gram' => 'nullable|integer|min:100',
            'shipping_cost' => 'required|integer|min:0',
            'etd' => 'nullable|string|max:30',
        ]);

        $shipment = Shipment::create([
            'user_id' => $request->user()->id,
            'tracking_number' => strtoupper($validated['courier']) . '-XM-' . Str::upper(Str::random(8)),
            'item_name' => $validated['item_name'] ?? 'Kartu Fisik Xema Member',
            'courier' => strtolower($validated['courier']),
            'service' => strtoupper($validated['service']),
            'origin_city' => $validated['origin_city'] ?? 'Jakarta Pusat',
            'destination_city' => $validated['destination_city'],
            'destination_address' => $validated['destination_address'],
            'latitude' => $validated['latitude'] ?? null,
            'longitude' => $validated['longitude'] ?? null,
            'weight_gram' => $validated['weight_gram'] ?? 200,
            'shipping_cost' => $validated['shipping_cost'],
            'etd' => $validated['etd'] ?? '1-2 hari',
            'status' => 'processing',
        ]);

        return response()->json([
            'status' => 'success',
            'message' => 'Pengiriman berhasil dibuat.',
            'shipment' => $shipment,
        ], 201);
    }
}
