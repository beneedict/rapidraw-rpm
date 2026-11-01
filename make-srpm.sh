#!/usr/bin/env bash
# Erzeugt das Quellpaket (SRPM) fuer RapidRAW in out/.
# Die Version kommt aus rapidraw.spec. Die Patches gehoeren zu genau dieser Version.
set -euo pipefail

DIR="$(cd "$(dirname "$0")" && pwd)"
OUT="$DIR/out"
mkdir -p "$OUT"

cp "$DIR/rapidraw.spec" "$DIR"/*.patch "$OUT/"
spectool -g -C "$OUT" "$OUT/rapidraw.spec"
rpmbuild -bs \
    --define "_sourcedir $OUT" \
    --define "_srcrpmdir $OUT" \
    "$OUT/rapidraw.spec"

ls -1 "$OUT"/*.src.rpm
