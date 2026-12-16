<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\User;
use App\Models\Wallet;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;

class AuthController extends Controller
{
    /**
     * Sinkronisasi akun Firebase (Email/Password atau Google Sign-In) ke tabel users & wallets MySQL.
     */
    public function firebaseSync(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'firebase_uid' => 'required|string|max:255',
            'email' => 'required|email|max:255',
            'name' => 'nullable|string|max:255',
            'phone' => 'nullable|string|max:20',
            'auth_provider' => 'nullable|string|in:email,google',
            'fcm_token' => 'nullable|string',
            'birth_date' => 'nullable|date',
            'address' => 'nullable|string',
            'latitude' => 'nullable|numeric',
            'longitude' => 'nullable|numeric',
        ]);

        $user = DB::transaction(function () use ($validated) {
            $user = User::where('firebase_uid', $validated['firebase_uid'])
                ->orWhere('email', $validated['email'])
                ->first();

            if (! $user) {
                $user = User::create([
                    'name' => $validated['name'] ?? explode('@', $validated['email'])[0],
                    'email' => $validated['email'],
                    'phone' => $validated['phone'] ?? null,
                    'birth_date' => $validated['birth_date'] ?? null,
                    'firebase_uid' => $validated['firebase_uid'],
                    'auth_provider' => $validated['auth_provider'] ?? 'email',
                    'fcm_token' => $validated['fcm_token'] ?? null,
                    'role' => 'user',
                    'address' => $validated['address'] ?? null,
                    'latitude' => $validated['latitude'] ?? null,
                    'longitude' => $validated['longitude'] ?? null,
                ]);
            } else {
                $user->update(array_filter([
                    'firebase_uid' => $validated['firebase_uid'],
                    'name' => $validated['name'] ?? null,
                    'phone' => $validated['phone'] ?? null,
                    'auth_provider' => $validated['auth_provider'] ?? null,
                    'fcm_token' => $validated['fcm_token'] ?? null,
                    'birth_date' => $validated['birth_date'] ?? null,
                    'address' => $validated['address'] ?? null,
                    'latitude' => $validated['latitude'] ?? null,
                    'longitude' => $validated['longitude'] ?? null,
                ], fn ($v) => $v !== null));
            }

            Wallet::firstOrCreate(
                ['user_id' => $user->id],
                [
                    'balance' => 1500000,
                    'xema_points' => 2500,
                    'gold_grams' => 0,
                ]
            );

            return $user->load('wallet');
        });

        $token = $user->createToken('xema-mobile')->plainTextToken;

        return response()->json([
            'status' => 'success',
            'message' => 'Sinkronisasi akun Firebase berhasil.',
            'token' => $token,
            'user' => $user,
        ]);
    }

    /**
     * Login langsung menggunakan email & password database (berguna juga untuk testing Postman).
     */
    public function login(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'email' => 'required|email',
            'password' => 'required|string',
            'fcm_token' => 'nullable|string',
        ]);

        $user = User::with('wallet')->where('email', $validated['email'])->first();

        if (! $user || empty($user->password) || ! Hash::check($validated['password'], $user->password)) {
            return response()->json([
                'status' => 'error',
                'message' => 'Email atau password tidak sesuai.',
            ], 401);
        }

        if (! empty($validated['fcm_token'])) {
            $user->update(['fcm_token' => $validated['fcm_token']]);
        }

        $token = $user->createToken('xema-mobile')->plainTextToken;

        return response()->json([
            'status' => 'success',
            'message' => 'Login berhasil.',
            'token' => $token,
            'user' => $user,
        ]);
    }

    public function me(Request $request): JsonResponse
    {
        $user = $request->user()->load('wallet');

        return response()->json([
            'status' => 'success',
            'user' => $user,
        ]);
    }

    public function logout(Request $request): JsonResponse
    {
        $request->user()->currentAccessToken()?->delete();

        return response()->json([
            'status' => 'success',
            'message' => 'Logout berhasil.',
        ]);
    }
}
