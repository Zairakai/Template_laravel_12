<!-- template:start -->
<p align="center">
  <img src="resources/images/banner.png" width="720" alt="Zairakai Laravel 12 template: start a new Laravel 12 and Vue application" />
</p>

# Zairakai Laravel 12 Template

[![Main][tpl-pipeline-main-badge]][tpl-pipeline-main-link]
[![Develop][tpl-pipeline-develop-badge]][tpl-pipeline-develop-link]

Template of a new Zairakai application: Laravel 12, Vue 3 and TypeScript, Pest, Docker Compose, and the quality tooling of `zairakai/laravel-dev-tools` and `@zairakai/js-dev-tools`.

It holds the application and what the dev-tools do not publish. The rest comes from the dev-tools when you install, so a new application starts up to date.

<details>
<summary>Start a new application from this template</summary>

1. Copy this folder, then run `bash scripts/init.sh`. It asks for the slug, the display name, the description, the Composer vendor and the GitLab path, replaces the placeholders, installs in Docker (npm, then Composer), publishes the files of the dev-tools in full-stack mode, formats them with `make quality-fix` and removes itself.
2. Reduce `.gitignore` to what the new repository really needs: it lists a lot on purpose, so delete the groups that do not apply. Keep the personal blocks of the [handbook standard][gitignore-standard].
3. Replace the banner and the icon in `resources/images/`, then fill in the README.

</details>

<details>
<summary>What the dev-tools publish and what stays in the template</summary>

| Published by `laravel-dev-tools` and `js-dev-tools` | Kept in the template |
| :--- | :--- |
| `.editorconfig`, `.markdownlint.json` and the configs of `config/dev-tools/` (Rector, ESLint, Prettier, Stylelint, the ignore files and the Markdown config) | The application: `app/`, `bootstrap/`, `config/`, `database/`, `public/`, `resources/`, `routes/`, `stubs/`, `tests/` |
| `Makefile`, `.gitlab-ci.yml` (full-stack), the git hooks, `SECURITY.md`, `CONTRIBUTING.md` and `CODE_OF_CONDUCT.md`, then `LICENSE` and `.gitattributes` | `composer.json`, `package.json`, `vite.config.ts`, `tsconfig.json`, and the application configs of `config/dev-tools/` (PHPStan, its baseline, PHPUnit, PHPInsights, Vitest with the Vue plugin and the `@` alias, Knip) |
| The lock files, made by the install | `.make/` (the Docker targets), `.docker/`, `docker-compose.yml`, the `.env.*` files |
| | `.gitignore`, `README.md`, `scripts/init.sh` and its tests, removed after the first run |

Every package is `latest` (npm) or `*` (Composer), so a new application starts up to date: after the install, `init.sh` writes the range of the version that was installed. Only PHP and Laravel 12 keep a range, since the major is what the template is.

</details>

The README of the new application starts below the line: `init.sh` removes everything above it.

[tpl-pipeline-main-badge]: https://gitlab.com/zairakai/templates/laravel-12/badges/main/pipeline.svg?ignore_skipped=true&key_text=Main
[tpl-pipeline-main-link]: https://gitlab.com/zairakai/templates/laravel-12/-/commits/main
[tpl-pipeline-develop-badge]: https://gitlab.com/zairakai/templates/laravel-12/badges/develop/pipeline.svg?ignore_skipped=true&key_text=Develop
[tpl-pipeline-develop-link]: https://gitlab.com/zairakai/templates/laravel-12/-/commits/develop
[gitignore-standard]: https://gitlab.com/zairakai/handbook/-/blob/main/standards/gitignore.md

---
<!-- template:end -->

<p align="center">
  <img src="resources/images/banner.png" width="720" alt="{{APP_NAME}}: {{APP_DESCRIPTION}}" />
</p>

# {{APP_NAME}}

> {{APP_DESCRIPTION}}

## Requirements

- Docker
- Make

## Setup

`init.sh` installed the dependencies and published the dev-tools files. Run `make help` to see all the available targets.

### 1. Configure environment

```bash
cp .env.example .env
# Edit .env — fill in DB, Redis, and any required values
```

> **Seeding variables** (used by `php artisan db:seed`):
>
> | Variable | Default | Description |
> | :--- | :--- | :--- |
> | `ADMIN_EMAIL` | `admin@example.com` | Email of the admin account created by `Common/UserSeeder` |
> | `DEFAULT_PASSWORD` | `password` | Password of every seeded account, the admin included |

### 2. Start the services

```bash
make up
```

### 3. Initialize

```bash
make shell
php artisan key:generate
php artisan migrate
exit
```

> **Note:** after a fresh clone, `composer install` and `npm install` configure the
> dev-tools (Makefile targets, quality configs, git hooks) through their
> `postinstall` hooks. The JS targets (ESLint, Stylelint, Knip, TypeScript…) are
> available after `npm install`: `fullstack.mk` loads them from
> `node_modules/@zairakai/js-dev-tools`.

## Usage

```bash
make help           # list all available commands
make up / down      # start / stop Docker services
make quality        # run full quality gate (PHP + JS)
make test           # run tests
make ci             # full CI pipeline
```

## Services

All services start with `make up`. Override any port via `.env`.

| Service | URL | Override variable | Credentials |
| :--- | :--- | :--- | :--- |
| Application | `http://localhost:80` | `APP_PORT` | — |
| Vite (HMR) | `http://localhost:5173` | `VITE_PORT` | — |
| Adminer (MySQL) | `http://localhost:8080` | `FORWARD_ADMINER_PORT` | System: `MySQL` · Server: `mysql` · User / Password / DB: see `DB_*` in `.env` |
| RedisInsight | `http://localhost:5540` | `FORWARD_REDISINSIGHT_PORT` | Host: `redis` · Port: `6379` · No password |
| Mailpit | `http://localhost:8025` | `FORWARD_MAILPIT_DASHBOARD_PORT` | No authentication |
| RustFS Console | `http://localhost:9001` | `FORWARD_RUSTFS_CONSOLE_PORT` | `RUSTFS_ACCESS_KEY` / `RUSTFS_SECRET_KEY` |
