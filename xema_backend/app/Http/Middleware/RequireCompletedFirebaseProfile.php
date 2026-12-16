<?php

namespace App\Http\Middleware;

use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

class RequireCompletedFirebaseProfile
{
    /**
     * Handle an incoming request.
     *
     * @param  Closure(Request): (Response)  $next
     */
    public function handle(Request $request, Closure $next): Response
    {
        $user = $request->user();
        abort_if(
            $user?->firebase_uid && (! $user->pin_hash || ! $user->email_verified_at),
            403,
            'Selesaikan verifikasi email dan PIN terlebih dahulu.'
        );

        return $next($request);
    }
}
