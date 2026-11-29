<?php

declare(strict_types=1);

use App\Models\Auth\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;

uses(RefreshDatabase::class);

/**
 * Writes a CSV file of users and returns its path.
 */
function usersCsv(string $content): string
{
    $path = tempnam(sys_get_temp_dir(), 'users');
    file_put_contents($path, $content);

    return $path;
}

it('gives the default password to users when the CSV has no password column', function (): void {
    $path = usersCsv("name,email\n\"Alice\",\"alice@example.com\"\n");

    DB::statement(csvToSql(User::class, $path));

    $password = User::query()->where('email', 'alice@example.com')->firstOrFail()->getAuthPassword();

    expect(Hash::check('password', $password))->toBeTrue();
});

it('gives the default password to users whose password is empty', function (): void {
    $path = usersCsv("name,email,password\n\"Alice\",\"alice@example.com\",\n");

    DB::statement(csvToSql(User::class, $path));

    $password = User::query()->where('email', 'alice@example.com')->firstOrFail()->getAuthPassword();

    expect(Hash::check('password', $password))->toBeTrue();
});

it('hashes a password that is in plain text', function (): void {
    $path = usersCsv("name,email,password\n\"Alice\",\"alice@example.com\",\"secret\"\n");

    DB::statement(csvToSql(User::class, $path));

    $password = User::query()->where('email', 'alice@example.com')->firstOrFail()->getAuthPassword();

    expect($password)->not->toBe('secret')
        ->and(Hash::check('secret', $password))->toBeTrue();
});

it('keeps a password that is already hashed', function (): void {
    $hash = Hash::make('secret');
    $path = usersCsv("name,email,password\n\"Alice\",\"alice@example.com\",\"{$hash}\"\n");

    DB::statement(csvToSql(User::class, $path));

    $password = User::query()->where('email', 'alice@example.com')->firstOrFail()->getAuthPassword();

    expect($password)->toBe($hash);
});

it('leaves a table that is not a user alone', function (): void {
    $path = usersCsv("name,email\n\"Alice\",\"alice@example.com\"\n");

    expect(csvToSql('somewhere', $path))->not->toContain('password');
});
