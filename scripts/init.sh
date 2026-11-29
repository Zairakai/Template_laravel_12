#!/usr/bin/env bash
#
# Turns this template into a new application: asks for the details, replaces
# the {{PLACEHOLDERS}}, installs the dependencies, publishes the files that
# zairakai/laravel-dev-tools and @zairakai/js-dev-tools provide (configs, CI,
# governance files, git hooks) in full-stack mode, formats them (make
# quality-fix), then removes itself and the tests of the template.
#
# Interactive:      bash scripts/init.sh
# Non interactive:  APP_SLUG=my-app APP_DESCRIPTION="Does X" \
#                     INIT_INSTALL=1 bash scripts/init.sh
#
# Variables:
#   APP_SLUG, APP_DESCRIPTION  required
#   APP_NAME                   the display name (derived from the slug)
#   VENDOR                     the Composer vendor (default zairakai)
#   GITLAB_PATH                the GitLab path (VENDOR/applications/slug)
#   SERVICE_DESK_TOKEN         optional, the GitLab Service Desk address
#   INIT_INSTALL=1|0           install and publish (asked when unset; without
#                              a terminal the default is 0)
#   INIT_QUALITY=1|0           run make quality at the end (same rule)
#   PHP_IMAGE, NODE_IMAGE      images for composer and npm
#                              (default zairakai/php:latest-dev and
#                              zairakai/node:latest-dev)

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PHP_IMAGE="${PHP_IMAGE:-zairakai/php:latest-dev}"
NODE_IMAGE="${NODE_IMAGE:-zairakai/node:latest-dev}"
PHP_SETUP="vendor/zairakai/laravel-dev-tools/scripts/setup-package.sh"
JS_SETUP="node_modules/@zairakai/js-dev-tools/scripts/setup-project.sh"

# HELPERS
# ================
die() {
  echo "init: $1" >&2
  exit 1
}

# Asks for a variable unless it is already set in the environment.
ask() {
  local name="$1" label="$2" default="${3:-}" answer

  if [[ -n "${!name:-}" ]]; then
    return 0
  fi

  # Without a terminal there is nobody to ask: the default is used.
  if [[ ! -t 0 ]]; then
    printf -v "$name" '%s' "$default"
    return 0
  fi

  if [[ -n "$default" ]]; then
    read -r -p "${label} [${default}]: " answer
    answer="${answer:-$default}"
  else
    read -r -p "${label}: " answer
  fi

  printf -v "$name" '%s' "$answer"
}

# Asks a yes or no question: INIT_* unset means ask, 1 means yes, 0 means no.
confirm() {
  local name="$1" label="$2" answer

  if [[ -n "${!name:-}" ]]; then
    [[ "${!name}" == "1" ]]
    return
  fi

  if [[ ! -t 0 ]]; then
    return 1
  fi

  read -r -p "${label} [Y/n]: " answer
  [[ -z "$answer" || "$answer" =~ ^[Yy] ]]
}

# Runs a command in an image, as the current user, in the project.
in_docker() {
  local image="$1"
  shift

  docker run --rm -u "$(id -u):$(id -g)" \
    -v "${ROOT}:/app" -w /app -e HOME=/tmp \
    -e COMPOSER_HOME=/tmp/composer \
    "$image" "$@"
}

# The files of the template that can hold a placeholder: not .git, not the
# dependencies, not the runtime files of Laravel, not this script nor its tests
# (they hold placeholders as text). find and grep -I exist in every grep, GNU or
# busybox.
template_files() {
  find . \( -name .git -o -name vendor -o -name node_modules \
    -o -name storage \) -prune -o -type f \
    ! -name init.sh ! -name init.bats -print0
}

# Prints the lines of a file that match a pattern (nothing when none do), and
# stops the script when grep itself fails.
matches() {
  local status=0

  grep -In "$1" "$2" || status=$?
  [[ "$status" -le 1 ]] || die "grep failed on $2"
}

# Replaces each "latest" of package.json with ^ and the installed version.
# The text is JavaScript for node, so the shell must not expand it.
# shellcheck disable=SC2016
PIN_JS='
const fs = require("fs");
const pkg = JSON.parse(fs.readFileSync("package.json", "utf8"));
for (const section of ["dependencies", "devDependencies"]) {
  for (const [name, range] of Object.entries(pkg[section] || {})) {
    if (range !== "latest") continue;
    const installed = require(`./node_modules/${name}/package.json`).version;
    pkg[section][name] = `^${installed}`;
  }
}
fs.writeFileSync("package.json", JSON.stringify(pkg, null, 2) + "\n");
'

# Replaces each "*" of composer.json with ^ and the installed version.
# The text is PHP for php -r, so the shell must not expand it.
# shellcheck disable=SC2016
PIN_PHP='
$lock = json_decode(file_get_contents("composer.lock"), true);
$installed = [];
foreach (array_merge($lock["packages"], $lock["packages-dev"]) as $package) {
  $installed[$package["name"]] = ltrim($package["version"], "v");
}
$composer = json_decode(file_get_contents("composer.json"), true);
foreach (["require", "require-dev"] as $section) {
  foreach ($composer[$section] ?? [] as $name => $range) {
    if ($range === "*" && isset($installed[$name])) {
      $composer[$section][$name] = "^" . $installed[$name];
    }
  }
}
file_put_contents(
  "composer.json",
  json_encode($composer, JSON_PRETTY_PRINT | JSON_UNESCAPED_SLASHES) . "\n"
);
'

# Display name: my-app gives My App.
title_case() {
  local word out=""

  IFS='-' read -r -a words <<<"$1"
  for word in "${words[@]}"; do
    out+="${word^} "
  done

  echo "${out% }"
}

# VALUES
# ================
ask APP_SLUG "Application slug (lowercase, kebab-case)"
[[ "$APP_SLUG" =~ ^[a-z][a-z0-9]*(-[a-z0-9]+)*$ ]] ||
  die "the slug must be lowercase kebab-case, got '${APP_SLUG}'"

ask VENDOR "Composer vendor" "zairakai"
[[ "$VENDOR" =~ ^[a-z][a-z0-9-]*$ ]] ||
  die "the vendor must be lowercase, got '${VENDOR}'"

ask APP_NAME "Display name" "$(title_case "$APP_SLUG")"
[[ -n "$APP_NAME" ]] || die "the display name is required"
[[ "$APP_NAME" != *[\"\\\$]* ]] ||
  die "the display name must not contain a quote, a backslash or a dollar"

ask APP_DESCRIPTION "One-line description"
[[ -n "$APP_DESCRIPTION" ]] || die "the description is required"
[[ "$APP_DESCRIPTION" != *[\"\\]* ]] ||
  die "the description must not contain a double quote or a backslash"

ask GITLAB_PATH "GitLab path" "${VENDOR}/applications/${APP_SLUG}"

ask SERVICE_DESK_TOKEN "GitLab Service Desk address (optional, Enter to skip)"

export APP_SLUG VENDOR APP_NAME APP_DESCRIPTION GITLAB_PATH SERVICE_DESK_TOKEN

# REPLACEMENT
# ================
cd "$ROOT"

# The note for the people who start from the template is not for the app.
perl -0pi -e 's/<!-- template:start -->.*?<!-- template:end -->\n+//s' README.md

while IFS= read -r -d '' file; do
  [[ -n "$(matches '{{' "$file")" ]] || continue
  perl -pi -e '
    s/\{\{VENDOR\}\}/$ENV{VENDOR}/g;
    s/\{\{APP_SLUG\}\}/$ENV{APP_SLUG}/g;
    s/\{\{APP_NAME\}\}/$ENV{APP_NAME}/g;
    s/\{\{APP_DESCRIPTION\}\}/$ENV{APP_DESCRIPTION}/g;
    s/\{\{GITLAB_PATH\}\}/$ENV{GITLAB_PATH}/g;
  ' "$file"
done < <(template_files)

leftover=""
while IFS= read -r -d '' file; do
  found="$(matches '{{[A-Z_]*}}' "$file")"
  [[ -z "$found" ]] || leftover+="${file}:${found}"$'\n'
done < <(template_files)
[[ -z "$leftover" ]] || die "placeholders left:"$'\n'"${leftover}"

# INSTALL AND PUBLISH
# ================
# The files that the dev-tools provide are never copied in the template: they
# come from the versions that are installed, so they are up to date.
installed=0
question="Install and publish the dev-tools files (runs in Docker)?"
if confirm INIT_INSTALL "$question"; then
  command -v docker >/dev/null || die "docker is needed for the install"

  # The git hooks of the dev-tools need a repository.
  [[ -d .git ]] || git init -q -b main

  # The template asks for the latest version of every tool, so that a new
  # application starts up to date whatever the major is. Once installed, each
  # "latest" (npm) and "*" (Composer) becomes the range of the installed
  # version (^X.Y.Z). npm goes first: with js-dev-tools in node_modules,
  # laravel-dev-tools works in full-stack mode by itself.
  in_docker "$NODE_IMAGE" bash -c "
    set -e
    npm install
    node -e '${PIN_JS}'
    npm install --package-lock-only
  "

  in_docker "$PHP_IMAGE" bash -c "
    set -e
    composer install --no-interaction --no-progress
    php -r '${PIN_PHP}'
    composer update --lock --no-interaction --no-progress
    bash ${PHP_SETUP} --publish --fullstack
    bash ${PHP_SETUP} --publish=gitlab-ci --fullstack
    bash ${PHP_SETUP} --publish=governance
  "

  in_docker "$NODE_IMAGE" bash ${JS_SETUP} --publish
  installed=1
fi

# The governance stub leaves TODO lines, which this application can fill.
export TODO_DESK="TODO: add your project service desk email"
export TODO_SCOPE="TODO: describe what this package interacts with"
export SCOPE_LINE="\`${VENDOR}/${APP_SLUG}\`: ${APP_DESCRIPTION}"
if [[ -f SECURITY.md ]]; then
  if [[ -n "$SERVICE_DESK_TOKEN" ]]; then
    perl -pi -e 's/$ENV{TODO_DESK}/$ENV{SERVICE_DESK_TOKEN}/' SECURITY.md
  else
    perl -ni -e 'print unless /$ENV{TODO_DESK}/' SECURITY.md
  fi

  perl -pi -e 's/<!-- $ENV{TODO_SCOPE}.*-->/$ENV{SCOPE_LINE}/' SECURITY.md
fi

# CLEANUP
# ================
# The Bats tests of the template are not the tests of the new application.
rm -rf -- "${ROOT}/scripts" "${ROOT}/tests/bats"

echo "${VENDOR}/${APP_SLUG} is ready."

# CHECK
# ================
if [[ "$installed" == "1" ]]; then
  # The published files are formatted as the quality tools want them.
  in_docker "$PHP_IMAGE" make -k quality-fix ||
    echo "init: make quality-fix reported problems"

  if confirm INIT_QUALITY "Run make quality now?"; then
    in_docker "$PHP_IMAGE" make quality
  fi
else
  echo "Next:"
  echo "  in the Node image: npm install, then"
  echo "    bash ${JS_SETUP} --publish"
  echo "  in the PHP image: composer install, then"
  echo "    bash ${PHP_SETUP} --publish --fullstack"
  echo "    bash ${PHP_SETUP} --publish=gitlab-ci --fullstack"
  echo "    bash ${PHP_SETUP} --publish=governance"
  echo "  then make quality-fix and make quality"
fi
