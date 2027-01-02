<?php

use App\Http\Controllers\Api\AuthController;
use App\Http\Controllers\Api\GoldController;
use App\Http\Controllers\Api\PlnController;
use App\Http\Controllers\Api\ShipmentController;
use App\Http\Controllers\Api\TransactionController;
use App\Http\Controllers\Api\WalletController;
use App\Http\Middleware\RequireCompletedFirebaseProfile;
use Illuminate\Support\Facades\Route;

Route::get('/health', fn () => response()->json([
    'status' => 'ok',
    'service' => 'Xema REST API',
]));

Route::post('/auth/firebase-sync', [AuthController::class, 'firebaseSync'])->middleware('throttle:15,1');
Route::post('/auth/login', [AuthController::class, 'login']);
Route::post('/auth/password-otp/send', [AuthController::class, 'sendPasswordOtp'])->middleware('throttle:6,1');
Route::post('/auth/password-otp/verify', [AuthController::class, 'verifyPasswordOtp'])->middleware('throttle:10,1');
Route::post('/auth/password-otp/reset', [AuthController::class, 'resetPasswordWithOtp'])->middleware('throttle:6,1');
Route::post('/auth/signup-otp/send', [AuthController::class, 'sendSignupOtp'])->middleware('throttle:6,1');
Route::post('/auth/signup-otp/verify', [AuthController::class, 'verifySignupOtp'])->middleware('throttle:10,1');
Route::post('/auth/signup-otp/sync-firebase', [AuthController::class, 'syncSignupOrphanFirebase'])->middleware('throttle:6,1');
Route::post('/shipments/rates', [ShipmentController::class, 'rates']);

Route::post('/pln/inquiry', [PlnController::class, 'inquiry']);
Route::post('/pln/checkout', [PlnController::class, 'checkout']);
Route::get('/pln/transactions/{orderId}/status', [PlnController::class, 'transactionStatus']);
Route::get('/pln/history', [PlnController::class, 'history']);
Route::post('/midtrans/webhook', [PlnController::class, 'midtransWebhook']);

Route::post('/auth/logout', [AuthController::class, 'logout'])->middleware('auth:sanctum');

Route::middleware(['auth:sanctum', RequireCompletedFirebaseProfile::class])->group(function () {
    Route::get('/auth/me', [AuthController::class, 'me']);
    Route::match(['post', 'patch'], '/auth/profile', [AuthController::class, 'updateProfile']);
    Route::post('/auth/pin/verify', [AuthController::class, 'verifyPin']);
    Route::patch('/auth/pin', [AuthController::class, 'updatePin'])->middleware('throttle:6,1');

    Route::get('/wallet', [WalletController::class, 'show']);
    Route::get('/gold/summary', [GoldController::class, 'summary']);
    Route::post('/gold/buy', [GoldController::class, 'buy']);
    Route::post('/gold/sell/quote', [GoldController::class, 'sellQuote']);
    Route::post('/gold/sell', [GoldController::class, 'sell']);
    Route::post('/wallet/redeem-points', [WalletController::class, 'redeemPoints']);
    Route::get('/wallet/lookup', [WalletController::class, 'lookup']);
    Route::get('/notifications', [WalletController::class, 'notifications']);
    Route::post('/notifications/test', [WalletController::class, 'sendTestNotification']);

    Route::get('/transfer-rules', [TransactionController::class, 'transferRules']);
    Route::get('/tarik-tunai/rules', [TransactionController::class, 'cashWithdrawalRules']);
    Route::get('/pulsa/promo', [TransactionController::class, 'pulsaPromo']);
    Route::post('/topups/midtrans/check', [TransactionController::class, 'checkMidtransTopup'])->middleware('throttle:15,1');
    Route::get('/transactions/midtrans/merchant-id', [TransactionController::class, 'resolveMidtransMerchantId']);
    Route::get('/transactions', [TransactionController::class, 'index']);
    Route::post('/transactions', [TransactionController::class, 'store']);
    Route::get('/transactions/{transaction}/status', [TransactionController::class, 'showStatus']);
    Route::post('/transactions/{transaction}/confirm-withdrawal', [TransactionController::class, 'confirmWithdrawal']);

    Route::get('/shipments', [ShipmentController::class, 'index']);
    Route::post('/shipments', [ShipmentController::class, 'store']);
});
