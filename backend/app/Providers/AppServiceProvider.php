<?php

declare(strict_types=1);

namespace App\Providers;

use App\Services\Media\BunnyStorage;
use App\Services\Media\BunnyStream;
use App\Services\Media\CloudflareStream;
use App\Services\Media\SignedMediaUrl;
use App\Services\Messaging\LogChannel;
use App\Services\Messaging\OtpChannel;
use App\Services\Messaging\TermiiChannel;
use App\Services\Payments\PaystackClient;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\ServiceProvider;

class AppServiceProvider extends ServiceProvider
{
    public function register(): void
    {
        $this->app->bind(OtpChannel::class, function ($app) {
            $config = $app['config']['services.otp'];

            return match ($config['driver']) {
                'termii' => new TermiiChannel(
                    apiKey: $config['termii']['key'],
                    baseUrl: $config['termii']['base_url'],
                    whatsappSenderId: $config['termii']['whatsapp']['sender_id'],
                    smsSenderId: $config['termii']['sms_sender_id'],
                    whatsappEnabled: (bool) $config['termii']['whatsapp']['enabled'],
                ),
                default => new LogChannel,
            };
        });

        $this->app->singleton(PaystackClient::class, fn ($app) => new PaystackClient(
            secretKey: (string) $app['config']['services.paystack.secret'],
            baseUrl: (string) $app['config']['services.paystack.base_url'],
        ));

        $this->app->singleton(BunnyStream::class, fn ($app) => new BunnyStream(
            libraryId: (string) $app['config']['services.bunny.stream.library_id'],
            apiKey: (string) $app['config']['services.bunny.stream.api_key'],
            cdnHostname: (string) $app['config']['services.bunny.stream.cdn_hostname'],
        ));

        $this->app->singleton(CloudflareStream::class, fn ($app) => new CloudflareStream(
            accountId: (string) ($app['config']['services.cloudflare.stream.account_id'] ?? ''),
            apiToken: (string) ($app['config']['services.cloudflare.stream.api_token'] ?? ''),
            subdomain: (string) ($app['config']['services.cloudflare.stream.subdomain'] ?? 'videodelivery.net'),
        ));

        $this->app->singleton(BunnyStorage::class, fn ($app) => new BunnyStorage(
            zone: (string) $app['config']['services.bunny.storage.zone'],
            password: (string) $app['config']['services.bunny.storage.password'],
            region: (string) $app['config']['services.bunny.storage.region'],
        ));

        $this->app->singleton(SignedMediaUrl::class, fn ($app) => new SignedMediaUrl(
            tokenKey: (string) $app['config']['services.bunny.token_auth_key'],
            pullZone: (string) $app['config']['services.bunny.pull_zone'],
        ));
    }

    public function boot(): void
    {
        /*
         * Strict mode outside production.
         *
         * `preventLazyLoading` catches N+1 queries in a lead search before a
         * merchant does, and `preventAccessingMissingAttributes` turns a typo
         * in a money column into a failure rather than a silent null — which,
         * in a ledger, would read as zero.
         */
        Model::shouldBeStrict(! $this->app->isProduction());

        // A long-running transaction that touches a ledger account holds a
        // row lock the whole time. Surface them in development.
        if (! $this->app->isProduction()) {
            DB::whenQueryingForLongerThan(2000, function ($connection, $event) {
                logger()->warning('Slow query', ['sql' => $event->sql]);
            });
        }
    }
}
