<?php

declare(strict_types=1);

namespace App\Models;

use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\Storage;

/**
 * One slide in the promotional carousel on the customer home screen.
 *
 * The artwork lives on the public disk and only its path is held here, so a
 * promotion can be swapped without an app release and the file can be removed
 * with the row.
 *
 * @property int $id
 * @property string $title
 * @property string $image_path
 * @property string|null $link_url
 * @property int $position
 * @property bool $is_active
 * @property Carbon|null $starts_at
 * @property Carbon|null $ends_at
 *
 * @mixin \Eloquent
 */
class Banner extends Model
{
    /** Where uploads land on the public disk. */
    public const DIRECTORY = 'banners';

    protected $fillable = [
        'title',
        'image_path',
        'link_url',
        'position',
        'is_active',
        'starts_at',
        'ends_at',
    ];

    protected function casts(): array
    {
        return [
            'position' => 'integer',
            'is_active' => 'boolean',
            'starts_at' => 'datetime',
            'ends_at' => 'datetime',
        ];
    }

    /**
     * What a customer should see right now.
     *
     * A null window end means "until somebody stops it", which is how most
     * promotions actually run — so the absence of a date has to count as
     * inside the window, not outside it.
     *
     * @param  Builder<Banner>  $query
     * @return Builder<Banner>
     */
    public function scopeVisible(Builder $query): Builder
    {
        $now = now();

        return $query->where('is_active', true)
            ->where(fn (Builder $q) => $q
                ->whereNull('starts_at')
                ->orWhere('starts_at', '<=', $now))
            ->where(fn (Builder $q) => $q
                ->whereNull('ends_at')
                ->orWhere('ends_at', '>=', $now))
            ->orderBy('position')
            ->orderBy('id');
    }

    /**
     * The path the file sits at, relative to the host.
     *
     * Deliberately not an absolute URL: the app reaches this server on a
     * different host than the server knows itself by — 10.0.2.2 from an
     * Android emulator, a LAN address from a phone — so the client joins this
     * onto the base URL it is already talking to. A URL built here would point
     * somewhere the device cannot reach.
     */
    public function imagePath(): string
    {
        // Storage::url() answers an absolute URL built from APP_URL, which on
        // a development host is "http://localhost" — a name that means the
        // handset itself. Reducing it to the path keeps whatever mount point
        // the disk is configured with while leaving the host to the client.
        $url = Storage::disk('public')->url($this->image_path);

        return parse_url($url, PHP_URL_PATH) ?: '/storage/'.$this->image_path;
    }

    /** Remove the artwork along with the row. */
    public function deleteImage(): void
    {
        Storage::disk('public')->delete($this->image_path);
    }
}
