<?php

use App\Http\Controllers\Web\AdminAuthController;
use App\Http\Controllers\Web\AdminController;
use Illuminate\Support\Facades\Route;

Route::get('/', fn () => redirect()->route('admin.dashboard'));

Route::get('/login', [AdminAuthController::class, 'showLogin'])->name('login');
Route::get('/admin/login', [AdminAuthController::class, 'showLogin'])->name('admin.login');
Route::post('/admin/login', [AdminAuthController::class, 'login'])->name('admin.login.submit');

Route::middleware('auth')->prefix('admin')->name('admin.')->group(function () {
    Route::post('/logout', [AdminAuthController::class, 'logout'])->name('logout');

    Route::get('/', [AdminController::class, 'dashboard'])->name('dashboard');
    Route::get('/users', [AdminController::class, 'users'])->name('users');

    Route::get('/ewallets', [AdminController::class, 'ewallets'])->name('ewallets');
    Route::post('/ewallets', [AdminController::class, 'storeEwallet'])->name('ewallets.store');
    Route::post('/ewallets/{ewallet}/toggle', [AdminController::class, 'toggleEwallet'])->name('ewallets.toggle');
    Route::delete('/ewallets/{ewallet}', [AdminController::class, 'deleteEwallet'])->name('ewallets.delete');

    Route::get('/transactions', [AdminController::class, 'transactions'])->name('transactions');
    Route::get('/transactions/export', [AdminController::class, 'exportTransactions'])->name('transactions.export');
    Route::post('/transactions/{transaction}/sync', [AdminController::class, 'syncTransaction'])->name('transactions.sync');
    Route::post('/transactions/{transaction}/confirm', [AdminController::class, 'confirmTransaction'])->name('transactions.confirm');

    Route::get('/notifications', [AdminController::class, 'notifications'])->name('notifications');
    Route::post('/notifications/send', [AdminController::class, 'sendNotification'])->name('notifications.send');

    Route::get('/profile', [AdminController::class, 'profile'])->name('profile');
    Route::post('/profile', [AdminController::class, 'updateProfile'])->name('profile.update');
});
