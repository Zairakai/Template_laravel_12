<?php

declare(strict_types=1);

return [

    // The password of the seeded users that have none (csvToSql() and the seeders).
    'default_password' => env('DEFAULT_PASSWORD', 'password'),

    // The email of the admin account of Common/UserSeeder. Its password is the default one.
    'admin_email' => env('ADMIN_EMAIL', 'admin@example.com'),
];
