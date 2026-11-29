<?php

declare(strict_types=1);

// Development-only helper functions (seeding, debugging, etc.).
// Loaded via autoload-dev — never available in production.

use Illuminate\Contracts\Auth\Authenticatable;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Support\Facades\Hash;

if (! function_exists('csvToSql')) {
    /**
     * Convert a CSV file to a raw SQL INSERT statement for high-performance seeding.
     *
     * Usage:
     *   DB::statement(csvToSql(User::class, database_path('seeders/data/users.csv')));
     *   DB::statement(csvToSql('users', database_path('seeders/data/users.csv')));
     *
     * CSV requirements:
     *   - First row = column headers (matching DB column names, or mapped via $columnMap)
     *   - Use the string "NULL" for SQL NULL values
     *   - JSON values are automatically detected (strings starting with '{' or '[')
     *
     * For an authenticatable model (a user), the password is filled in for you: a missing, empty or
     * "NULL" password gets the default one (config seeding.default_password, from DEFAULT_PASSWORD), a plain text
     * password is hashed, and a password that is already hashed is kept as it is.
     *
     * @param class-string<Model>|string $tableOrModel Eloquent model class or raw table name
     * @param string                     $csvPath      Absolute path to the CSV file
     * @param array<string, string>      $columnMap    Optional CSV header → DB column rename map
     *
     * @throws RuntimeException if the CSV file cannot be opened or is empty
     */
    function csvToSql(
        string $tableOrModel,
        string $csvPath,
        array $columnMap = [],
    ): string {
        $table = is_subclass_of($tableOrModel, Model::class)
            ? (new $tableOrModel)->getTable()
            : $tableOrModel;

        $handle = fopen($csvPath, 'r');

        if (false === $handle) {
            throw new RuntimeException(sprintf('csvToSql: cannot open CSV file "%s"', $csvPath));
        }

        $headers = fgetcsv($handle);

        if (false === $headers) {
            fclose($handle);

            throw new RuntimeException(sprintf('csvToSql: CSV file "%s" is empty or has no headers', $csvPath));
        }

        // Cast headers to strings — fgetcsv may return null for empty CSV fields
        $headers = array_map(strval(...), $headers);

        $columns = array_map(
            static fn (string $col): string => '`' . ($columnMap[$col] ?? $col) . '`',
            $headers,
        );

        // The password of a user: the CSV column that holds it, or null when the CSV has none.
        $isUser = is_subclass_of($tableOrModel, Model::class)
            && is_subclass_of($tableOrModel, Authenticatable::class);
        $passwordColumn = $isUser ? $tableOrModel::resolveColumn('password') : null;
        $passwordHeader = null;

        foreach ($headers as $header) {
            if (($columnMap[$header] ?? $header) === $passwordColumn) {
                $passwordHeader = $header;
            }
        }

        if ($isUser && null === $passwordHeader) {
            $columns[] = '`' . $passwordColumn . '`';
        }

        $defaultPassword = null;

        $rows = [];

        while (false !== ($line = fgetcsv($handle))) {
            /** @var array<string, string> $row */
            $row = array_combine($headers, $line);

            if ($isUser) {
                $password = null === $passwordHeader ? '' : $row[$passwordHeader];

                $row[$passwordHeader ?? $passwordColumn] = match (true) {
                    '' === $password, 'NULL' === $password => $defaultPassword ??= Hash::make(
                        config()->string('seeding.default_password'),
                    ),
                    Hash::isHashed($password) => $password,
                    default                   => Hash::make($password),
                };
            }

            $escaped = array_map(
                static function (string $value): string {
                    if ('NULL' === $value) {
                        return 'NULL';
                    }

                    if (str_starts_with($value, '{') || str_starts_with($value, '[')) {
                        return "'" . addslashes($value) . "'";
                    }

                    return '"' . addslashes($value) . '"';
                },
                array_values($row),
            );

            $rows[] = '(' . implode(',', $escaped) . ')';
        }

        fclose($handle);

        if ([] === $rows) {
            throw new RuntimeException(sprintf('csvToSql: CSV file "%s" contains headers but no data rows', $csvPath));
        }

        return sprintf(
            'INSERT INTO `%s` (%s) VALUES %s',
            $table,
            implode(',', $columns),
            implode(',', $rows),
        );
    }
}
