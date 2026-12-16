<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\PushNotification;
use App\Models\Wallet;
use App\Services\FcmService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class WalletController extends Controller
{
    public function show(Request $request): JsonResponse
    {
        $user = $request->user();
        $wallet = Wallet::firstOrCreate(
            ['user_id' => $user->id],
            [
                'balance' => 1500000,
                'xema_points' => 2500,
                'gold_grams' => 0,
            ]
        );

        return response()->json([
            'status' => 'success',
            'wallet' => $wallet,
        ]);
    }

    public function notifications(Request $request): JsonResponse
    {
        $userId = $request->user()->id;

        $notifications = PushNotification::where(function ($query) use ($userId) {
            $query->where('user_id', $userId)->orWhereNull('user_id');
        })
            ->latest()
            ->limit(50)
            ->get();

        return response()->json([
            'status' => 'success',
            'data' => $notifications,
        ]);
    }

    public function sendTestNotification(Request $request, FcmService $fcmService): JsonResponse
    {
        $validated = $request->validate([
            'title' => 'nullable|string|max:120',
            'body' => 'nullable|string|max:255',
        ]);

        $notif = $fcmService->sendToUser(
            $request->user(),
            $validated['title'] ?? 'Tes Notifikasi Xema',
            $validated['body'] ?? 'Push notification dari Laravel ke Firebase berhasil!',
            'system'
        );

        return response()->json([
            'status' => 'success',
            'notification' => $notif,
        ]);
    }
}
