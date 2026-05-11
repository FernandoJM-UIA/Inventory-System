<?php

namespace App\Services;

use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Str;

class MediaService
{
    /**
     * Max pixel dimension (longest side) before resize kicks in.
     */
    private const MAX_DIMENSION = 1600;

    /**
     * WebP quality (0–100).
     */
    private const WEBP_QUALITY = 80;

    /**
     * Store an image on the given disk folder, optionally deleting an old file.
     *
     * Converts the uploaded image to WebP, resizes if needed, and writes to
     * Storage::disk('public')->path($folder/uuid.webp).
     *
     * Returns the relative storage path (e.g. "assets/abc123.webp") which can
     * later be resolved via Storage::url() for full URL generation.
     *
     * @param  UploadedFile  $file         Incoming validated file
     * @param  string        $folder       Subfolder inside the public disk ("assets" | "users")
     * @param  string|null   $oldPath      Relative path of the file to delete (e.g. "assets/old.webp")
     * @return string                      New relative storage path
     *
     * @throws \RuntimeException           If GD operations fail
     */
    public function store(UploadedFile $file, string $folder, ?string $oldPath = null): string
    {
        // 1. Delete the old file if it exists
        if ($oldPath && Storage::disk('public')->exists($oldPath)) {
            Storage::disk('public')->delete($oldPath);
        }

        // 2. Load image from uploaded temp path using GD
        $gdImage = $this->loadGdImage($file);

        // 3. Resize if the image exceeds MAX_DIMENSION on either axis
        $gdImage = $this->resizeIfNeeded($gdImage);

        // 4. Encode to WebP in a temp buffer
        ob_start();
        imagewebp($gdImage, null, self::WEBP_QUALITY);
        $webpData = ob_get_clean();
        imagedestroy($gdImage);

        if ($webpData === false || $webpData === '') {
            throw new \RuntimeException('GD failed to encode image as WebP.');
        }

        // 5. Write to storage with a collision-safe filename
        $filename = Str::uuid()->toString() . '.webp';
        $relativePath = $folder . '/' . $filename;

        Storage::disk('public')->put($relativePath, $webpData);

        return $relativePath;
    }

    /**
     * Resolve a stored relative path to a full public URL.
     * Falls through unchanged if the value is already a full URL (http/https).
     * Returns null if the value is empty or null.
     */
    public static function resolveUrl(?string $storedValue): ?string
    {
        if (empty($storedValue)) {
            return null;
        }

        // Already an absolute URL — return as-is (backward compatible with legacy data)
        if (str_starts_with($storedValue, 'http://') || str_starts_with($storedValue, 'https://')) {
            return $storedValue;
        }

        // Relative path stored by MediaService — generate Storage URL
        return Storage::disk('public')->url($storedValue);
    }

    // ─────────────────────────────────────────────────────────────────────────
    // Private helpers
    // ─────────────────────────────────────────────────────────────────────────

    /**
     * Create a GD image resource from the uploaded file, regardless of MIME.
     */
    private function loadGdImage(UploadedFile $file): \GdImage
    {
        $path = $file->getRealPath();
        $mime = $file->getMimeType();

        $image = match ($mime) {
            'image/jpeg' => imagecreatefromjpeg($path),
            'image/png'  => imagecreatefrompng($path),
            'image/webp' => imagecreatefromwebp($path),
            'image/gif'  => imagecreatefromgif($path),
            default      => throw new \RuntimeException("Unsupported image MIME type: {$mime}"),
        };

        if ($image === false) {
            throw new \RuntimeException('GD could not load the uploaded image.');
        }

        // Normalize alpha/transparency for PNG/GIF
        if (in_array($mime, ['image/png', 'image/gif'], true)) {
            imagepalettetotruecolor($image);
            imagealphablending($image, true);
            imagesavealpha($image, true);
        }

        return $image;
    }

    /**
     * Resize the GD image if either dimension exceeds MAX_DIMENSION.
     * Preserves aspect ratio. Returns the (possibly new) GD image.
     */
    private function resizeIfNeeded(\GdImage $image): \GdImage
    {
        $origW = imagesx($image);
        $origH = imagesy($image);

        if ($origW <= self::MAX_DIMENSION && $origH <= self::MAX_DIMENSION) {
            return $image;
        }

        // Compute scale factor so that the longest side equals MAX_DIMENSION
        $scale  = self::MAX_DIMENSION / max($origW, $origH);
        $newW   = (int) round($origW * $scale);
        $newH   = (int) round($origH * $scale);

        $resized = imagecreatetruecolor($newW, $newH);

        if ($resized === false) {
            imagedestroy($image);
            throw new \RuntimeException('GD could not allocate resized image canvas.');
        }

        imagecopyresampled($resized, $image, 0, 0, 0, 0, $newW, $newH, $origW, $origH);
        imagedestroy($image);

        return $resized;
    }
}
