#!/usr/bin/env bats
#
# Unit Tests — scripts/init.sh
# Runs the script on a copy of the template, without Docker (INIT_INSTALL=0).
#

load '../helpers/test_helper'

setup() {
  setup_test_env
  WORK="$(mktemp -d)"
  rsync -a --exclude .git --exclude vendor --exclude node_modules \
    "${PROJECT_ROOT}/" "${WORK}/"
}

teardown() {
  rm -rf "${WORK}"
  teardown_test_env
}

# The lines that the governance stub of laravel-dev-tools leaves to fill.
write_security_stub() {
  local desk="TODO: add your project service desk email"
  local scope="TODO: describe what this package interacts with"

  {
    echo "| **GitLab Issues** | Non-sensitive issues. | [Open Issue][issues] |"
    echo "| **Service Desk** | Preferred channel. | \`${desk}\` |"
    echo "| **Email** | Other contact. | \`security@example.org\` |"
    echo
    echo "<!-- ${scope} (filesystem, network, shell, etc.) -->"
  } >"${WORK}/SECURITY.md"
}

@test "init.sh replaces every placeholder" {
  cd "${WORK}"
  APP_SLUG=my-app APP_DESCRIPTION="Does X" INIT_INSTALL=0 \
    run bash scripts/init.sh
  [ "$status" -eq 0 ]

  run grep -rIn '{{[A-Z_]*}}' . --exclude-dir=.git
  [ "$status" -ne 0 ]
  assert_file_contains composer.json '"name": "zairakai/my-app"'
  assert_file_contains composer.json \
    'https://gitlab.com/zairakai/applications/my-app'
  assert_file_contains package.json '"name": "my-app"'
  assert_file_contains .env.example 'APP_NAME="My App"'
  assert_file_contains README.md '# My App'
  run grep -q 'template:start' README.md
  [ "$status" -ne 0 ]
}

@test "init.sh takes the vendor, the name and the path that are given" {
  cd "${WORK}"
  APP_SLUG=my-app APP_DESCRIPTION="Does X" VENDOR=acme APP_NAME="The App" \
    GITLAB_PATH=acme/tools/my-app INIT_INSTALL=0 run bash scripts/init.sh
  [ "$status" -eq 0 ]

  assert_file_contains composer.json '"name": "acme/my-app"'
  assert_file_contains composer.json 'https://gitlab.com/acme/tools/my-app'
  assert_file_contains .env.example 'APP_NAME="The App"'
}

@test "init.sh fills the TODO lines of the published SECURITY.md" {
  write_security_stub
  cd "${WORK}"
  APP_SLUG=my-app APP_DESCRIPTION="Does X" INIT_INSTALL=0 \
    SERVICE_DESK_TOKEN="contact+my-app@incoming.gitlab.com" \
    run bash scripts/init.sh
  [ "$status" -eq 0 ]

  run grep -q 'TODO' SECURITY.md
  [ "$status" -ne 0 ]
  assert_file_contains SECURITY.md 'contact+my-app@incoming.gitlab.com'
  assert_file_contains SECURITY.md '`zairakai/my-app`: Does X'
}

@test "init.sh removes the Service Desk row when none is given" {
  write_security_stub
  cd "${WORK}"
  APP_SLUG=my-app APP_DESCRIPTION="Does X" INIT_INSTALL=0 \
    run bash scripts/init.sh
  [ "$status" -eq 0 ]

  run grep -q 'Service Desk' SECURITY.md
  [ "$status" -ne 0 ]
}

@test "init.sh removes itself and the Bats tests of the template" {
  cd "${WORK}"
  APP_SLUG=my-app APP_DESCRIPTION="Does X" INIT_INSTALL=0 \
    run bash scripts/init.sh
  [ "$status" -eq 0 ]
  [ ! -e scripts ]
  [ ! -e tests/bats ]
  assert_file_exists tests/Pest.php
}

@test "init.sh refuses a slug that is not kebab-case" {
  cd "${WORK}"
  APP_SLUG=MyApp APP_DESCRIPTION="Does X" INIT_INSTALL=0 \
    run bash scripts/init.sh
  [ "$status" -ne 0 ]
}

@test "init.sh refuses a description with a double quote" {
  cd "${WORK}"
  APP_SLUG=my-app APP_DESCRIPTION='Does "X"' INIT_INSTALL=0 \
    run bash scripts/init.sh
  [ "$status" -ne 0 ]
}
