<?php

declare(strict_types=1);

namespace Database\Seeders\Calls\Common;

use App\Models\Auth\User;
use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\DB;

class UserSeeder extends Seeder
{
    public function run(): void
    {
        DB::statement(csvToSql(User::class, database_path('seeders/data/Common/users.csv')));

        // Override the admin email if set in .env.
        DB::table(User::make()->getTable())
            ->where('email', 'admin@example.com')
            ->update(['email' => config('seeding.admin_email')]);
    }
}
