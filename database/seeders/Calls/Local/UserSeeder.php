<?php

declare(strict_types=1);

namespace Database\Seeders\Calls\Local;

use App\Models\Auth\User;
use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;

class UserSeeder extends Seeder
{
    public function run(): void
    {
        // Static users with known identities — useful for targeted testing.
        // csvToSql() gives them the default password, as the CSV has none.
        DB::statement(csvToSql(User::class, database_path('seeders/data/Local/users.csv')));

        // Random users for pagination/search testing.
        User::factory(10)
            ->create([
                User::resolveColumn('password') => Hash::make(config()->string('seeding.default_password')),
            ]);
    }
}
