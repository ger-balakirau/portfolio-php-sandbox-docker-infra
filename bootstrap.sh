#!/usr/bin/env bash
set -euo pipefail

INFRA_REPO_DEFAULT="https://github.com/ger-balakirau/portfolio-php-sandbox-docker-infra.git"
SITE_REPO_DEFAULT=""
TARGET_DIR_DEFAULT="${HOME}/projects/portfolio-php-sandbox-docker-infra"
BOOTSTRAP_SCRIPT_NAME="$(basename -- "${BASH_SOURCE[0]}")"

INFRA_REPO="${INFRA_REPO:-$INFRA_REPO_DEFAULT}"
SITE_REPO="${SITE_REPO:-$SITE_REPO_DEFAULT}"
TARGET_DIR="${TARGET_DIR:-$TARGET_DIR_DEFAULT}"
SITE_DIR_REL="site/public"

usage() {
  cat <<EOF
Usage:
  ./bootstrap.sh [target-dir]

Environment overrides:
  INFRA_REPO   Infrastructure repository URL
  SITE_REPO    Optional site repository URL for site/public
  TARGET_DIR   Target directory for the project checkout
  NO_START=1   Skip 'make up' after clone

Defaults:
  INFRA_REPO=$INFRA_REPO_DEFAULT
  SITE_REPO=$SITE_REPO_DEFAULT
  TARGET_DIR=$TARGET_DIR_DEFAULT
EOF
}

log() {
  printf '[bootstrap] %s\n' "$*"
}

fail() {
  printf '[bootstrap] ERROR: %s\n' "$*" >&2
  exit 1
}

require_cmd() {
  command -v "$1" >/dev/null 2>&1 || fail "Missing required command: $1"
}

is_git_repo() {
  local dir="$1"
  [ -d "$dir" ] && git -C "$dir" rev-parse --is-inside-work-tree >/dev/null 2>&1
}

dir_is_empty() {
  local dir="$1"

  [ -d "$dir" ] || return 1

  shopt -s dotglob nullglob
  local entries=("$dir"/*)
  shopt -u dotglob nullglob

  [ "${#entries[@]}" -eq 0 ]
}

dir_is_bootstrap_scaffold() {
  local dir="$1"
  local entry
  local base

  [ -d "$dir" ] || return 1

  shopt -s dotglob nullglob
  local entries=("$dir"/*)
  shopt -u dotglob nullglob

  [ "${#entries[@]}" -gt 0 ] || return 1

  for entry in "${entries[@]}"; do
    base="$(basename "$entry")"
    case "$base" in
      "$BOOTSTRAP_SCRIPT_NAME"|README|README.md|README.txt|.gitkeep)
        ;;
      *)
        return 1
        ;;
    esac
  done

  return 0
}

repo_default_branch() {
  local dir="$1"
  local branch=""

  branch="$(git -C "$dir" symbolic-ref --quiet --short HEAD 2>/dev/null || true)"
  if [ -n "$branch" ]; then
    printf '%s\n' "$branch"
    return 0
  fi

  branch="$(git -C "$dir" symbolic-ref --quiet --short refs/remotes/origin/HEAD 2>/dev/null || true)"
  branch="${branch#origin/}"
  if [ -n "$branch" ]; then
    printf '%s\n' "$branch"
    return 0
  fi

  branch="$(git -C "$dir" remote show origin 2>/dev/null | sed -n 's/.*HEAD branch: //p' | head -n 1)"
  if [ -n "$branch" ] && [ "$branch" != "(unknown)" ]; then
    printf '%s\n' "$branch"
    return 0
  fi

  return 1
}

update_repo() {
  local dir="$1"
  local branch=""

  log "Updating existing repository in $dir"
  git -C "$dir" fetch --all --prune

  branch="$(repo_default_branch "$dir" || true)"
  if [ -n "$branch" ]; then
    git -C "$dir" checkout "$branch"
    git -C "$dir" pull --ff-only origin "$branch"
    return 0
  fi

  git -C "$dir" pull --ff-only
}

clone_repo_into_existing_dir() {
  local repo_url="$1"
  local dir="$2"
  local tmp_dir=""
  local entry

  tmp_dir="$(mktemp -d "$(dirname "$dir")/.bootstrap-clone.XXXXXX")"
  log "Cloning $repo_url into temporary directory $tmp_dir"
  git clone "$repo_url" "$tmp_dir"

  log "Moving repository into existing directory $dir"
  shopt -s dotglob nullglob
  for entry in "$tmp_dir"/*; do
    mv "$entry" "$dir"/
  done
  shopt -u dotglob nullglob

  rmdir "$tmp_dir"
}

ensure_repo() {
  local repo_url="$1"
  local dir="$2"

  if is_git_repo "$dir"; then
    update_repo "$dir"
    return
  fi

  if [ -d "$dir" ] && dir_is_empty "$dir"; then
    log "Cloning $repo_url into existing empty directory $dir"
    git clone "$repo_url" "$dir"
    return
  fi

  if [ -d "$dir" ] && dir_is_bootstrap_scaffold "$dir"; then
    clone_repo_into_existing_dir "$repo_url" "$dir"
    return
  fi

  if [ -e "$dir" ]; then
    fail "Target path exists and contains files that would conflict with bootstrap: $dir"
  fi

  log "Cloning $repo_url into $dir"
  git clone "$repo_url" "$dir"
}

ensure_demo_site() {
  local dir="$1"

  mkdir -p "$dir"
  if [ -e "$dir/index.php" ]; then
    return
  fi

  cat > "$dir/index.php" <<'PHP'
<?php
$db = getenv('MYSQL_DATABASE') ?: 'app';
$env = getenv('APP_ENV') ?: 'local';
?>
<!doctype html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>PHP Sandbox</title>
  <style>
    body { margin: 0; font: 16px/1.5 system-ui, sans-serif; background: #f6f7f9; color: #1d2430; }
    main { max-width: 760px; margin: 10vh auto; padding: 32px; background: #fff; border: 1px solid #d9dee7; border-radius: 8px; }
    code { background: #eef1f5; padding: 2px 6px; border-radius: 4px; }
  </style>
</head>
<body>
  <main>
    <h1>PHP sandbox is running</h1>
    <p>This demo page is served through nginx, Apache, and PHP-FPM.</p>
    <p>Environment: <code><?= htmlspecialchars($env, ENT_QUOTES) ?></code></p>
    <p>Database name: <code><?= htmlspecialchars($db, ENT_QUOTES) ?></code></p>
  </main>
</body>
</html>
PHP
}

main() {
  if [ "${1:-}" = "-h" ] || [ "${1:-}" = "--help" ]; then
    usage
    exit 0
  fi

  if [ $# -gt 0 ]; then
    TARGET_DIR="$1"
  fi

  require_cmd git
  require_cmd bash

  local compose_cmd=""
  if [ "${NO_START:-0}" != "1" ]; then
    if docker compose version >/dev/null 2>&1; then
      compose_cmd="docker compose"
    elif command -v docker-compose >/dev/null 2>&1; then
      compose_cmd="docker-compose"
    else
      fail "Docker Compose is not available. Install Docker Desktop or docker-compose."
    fi
  fi

  mkdir -p "$(dirname "$TARGET_DIR")"

  ensure_repo "$INFRA_REPO" "$TARGET_DIR"

  mkdir -p "$TARGET_DIR/site"
  if [ -n "$SITE_REPO" ]; then
    ensure_repo "$SITE_REPO" "$TARGET_DIR/$SITE_DIR_REL"
  else
    ensure_demo_site "$TARGET_DIR/$SITE_DIR_REL"
  fi

  if [ ! -x "$TARGET_DIR/scripts/init-env.sh" ]; then
    chmod +x "$TARGET_DIR/scripts/init-env.sh"
  fi

  log "Initializing environment"
  (cd "$TARGET_DIR" && ./scripts/init-env.sh)

  if [ "${NO_START:-0}" = "1" ]; then
    log "Skipping container start because NO_START=1"
  else
    log "Starting containers"
    if [ "$compose_cmd" = "docker compose" ]; then
      (cd "$TARGET_DIR" && make up)
    else
      (cd "$TARGET_DIR" && ./scripts/init-env.sh && docker-compose up -d --build)
    fi
  fi

  cat <<EOF

Project ready in:
  $TARGET_DIR

Repositories:
  infra: $INFRA_REPO
  site:  ${SITE_REPO:-embedded demo}

Useful commands:
  cd $TARGET_DIR
  make ps
  make logs
  make down
EOF
}

main "$@"
