<?php

namespace App\Http\Middleware;

use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

class CheckPermission
{
    /**
     * Handle an incoming request.
     *
     * @param  \Closure(\Illuminate\Http\Request): (\Symfony\Component\HttpFoundation\Response)  $next
     */
    public function handle(Request $request, Closure $next, string $permission): Response
    {
        $user = $request->user();

        $permissions = explode('|', $permission);
        $hasAccess = false;

        if ($user) {
            foreach ($permissions as $perm) {
                if ($user->hasPermission($perm)) {
                    $hasAccess = true;
                    break;
                }
            }
        }

        if (!$hasAccess) {
            return response()->json([
                'success' => false,
                'message' => 'Forbidden'
            ], 403);
        }

        return $next($request);
    }
}
