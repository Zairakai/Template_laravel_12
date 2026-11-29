<?php

declare(strict_types=1);

use App\Models\Auth\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Hash;

uses(RefreshDatabase::class);

it('creates a user with the factory of the Auth folder', function (): void {
    $user = User::factory()->create();

    expect($user->exists)->toBeTrue()
        ->and(Hash::check('password', $user->getAuthPassword()))->toBeTrue();
});

it('creates an unverified user', function (): void {
    $user = User::factory()->unverified()->create();

    expect(null === $user->email_verified_at)->toBeTrue();
});
