<?php

declare(strict_types=1);

use App\Models\Auth\User;
use Database\Seeders\Calls\Common\UserSeeder as CommonUserSeeder;
use Database\Seeders\Calls\Local\UserSeeder as LocalUserSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Hash;

uses(RefreshDatabase::class);

it('seeds the admin of the common seeder', function (): void {
    $this->seed(CommonUserSeeder::class);

    $admin = User::query()->where('email', 'admin@example.com')->firstOrFail();

    expect(Hash::check('password', $admin->getAuthPassword()))->toBeTrue();
});

it('seeds the users of the local seeder with the default password', function (): void {
    $this->seed(LocalUserSeeder::class);

    $alice = User::query()->where('email', 'alice@example.com')->firstOrFail();

    expect(User::count())->toBeGreaterThan(10)
        ->and(Hash::check('password', $alice->getAuthPassword()))->toBeTrue();
});
