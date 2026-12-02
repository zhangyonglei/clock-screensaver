#!/bin/sh
set -eu

FILE="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)/VERSION"
VERSION="$(cat "$FILE")"
MAJOR="$(echo "$VERSION" | cut -d. -f1)"
MINOR="$(echo "$VERSION" | cut -d. -f2)"
PATCH="$(echo "$VERSION" | cut -d. -f3)"

NEXT="$MAJOR.$MINOR.$((PATCH + 1))"
printf '%s\n' "$NEXT" > "$FILE"
printf '%s\n' "$NEXT"
