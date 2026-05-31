#!/usr/bin/env sh
set -eu

ROOT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
ENV_FILE="$ROOT_DIR/.env"
EXAMPLE_FILE="$ROOT_DIR/.env.example"
SITE_PUBLIC_DIR="$ROOT_DIR/site/public"

if [ ! -f "$EXAMPLE_FILE" ]; then
  echo "Missing $EXAMPLE_FILE" >&2
  exit 1
fi

if [ ! -f "$ENV_FILE" ]; then
  cp "$EXAMPLE_FILE" "$ENV_FILE"
fi

mkdir -p "$SITE_PUBLIC_DIR"

uid_value=$(id -u)
gid_value=$(id -g)

tmp_file=$(mktemp)
trap 'rm -f "$tmp_file"' EXIT

awk -v uid_value="$uid_value" -v gid_value="$gid_value" '
BEGIN {
  uid_done = 0
  gid_done = 0
}
/^HOST_UID=/ {
  print "HOST_UID=" uid_value
  uid_done = 1
  next
}
/^HOST_GID=/ {
  print "HOST_GID=" gid_value
  gid_done = 1
  next
}
{
  print
}
END {
  if (!uid_done) {
    print "HOST_UID=" uid_value
  }
  if (!gid_done) {
    print "HOST_GID=" gid_value
  }
}
' "$ENV_FILE" > "$tmp_file"

mv "$tmp_file" "$ENV_FILE"
echo "Prepared $ENV_FILE with HOST_UID=$uid_value HOST_GID=$gid_value"
