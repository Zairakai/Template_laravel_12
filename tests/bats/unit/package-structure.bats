#!/usr/bin/env bats
#
# Unit Tests — Application Structure
# Verifies required files are present and the application is configured.
#

load '../helpers/test_helper'

setup() {
  setup_test_env
}

teardown() {
  teardown_test_env
}

# Application
# ================

@test "app/ directory exists" {
  assert_dir_exists "${PROJECT_ROOT}/app"
}

@test "artisan exists" {
  assert_file_exists "${PROJECT_ROOT}/artisan"
}

# composer.json
# ================

@test "composer.json requires php ^8.4 and Laravel 12" {
  assert_file_contains "${PROJECT_ROOT}/composer.json" '"php": "^8.4"'
  assert_file_contains "${PROJECT_ROOT}/composer.json" \
    '"laravel/framework": "^12.0"'
}

@test "composer.json has the scripts that start the setup" {
  assert_file_contains "${PROJECT_ROOT}/composer.json" '"post-install-cmd"'
  assert_file_contains "${PROJECT_ROOT}/composer.json" '"setup-dev-tools"'
}

# package.json
# ================

@test "package.json has the Vite scripts" {
  assert_file_contains "${PROJECT_ROOT}/package.json" '"build": "vite build"'
  assert_file_contains "${PROJECT_ROOT}/package.json" '"dev": "vite"'
}

# The Makefile, the configs, the CI and the editor files are published by
# laravel-dev-tools and js-dev-tools, and the lock files are made by the install.

@test "the lock files are not in the template" {
  [ ! -e "${PROJECT_ROOT}/composer.lock" ]
  [ ! -e "${PROJECT_ROOT}/package-lock.json" ]
}

@test "the files that the dev-tools publish are not in the template" {
  [ ! -e "${PROJECT_ROOT}/Makefile" ]
  [ ! -e "${PROJECT_ROOT}/LICENSE" ]
  [ ! -e "${PROJECT_ROOT}/SECURITY.md" ]
  [ ! -e "${PROJECT_ROOT}/CONTRIBUTING.md" ]
  [ ! -e "${PROJECT_ROOT}/CODE_OF_CONDUCT.md" ]
  [ ! -e "${PROJECT_ROOT}/.gitattributes" ]
}
