#!/usr/bin/env bash
# Wendet die Patches dieses Repos auf ein neues RapidRAW-Tag an.
# Aufruf: scripts/rebase-patches.sh <Version> <Upstream-Klon>
# Der Upstream-Klon muss vollstaendig sein (alle Tags), damit git am -3
# die Basis der Patches findet.
# Ergebnis: Branch copr-<Version> im Upstream-Klon.
# Exit 0: alle Patches passen. Exit 2: Konflikt, Details in am.log.
set -euo pipefail

VERSION="${1:?Aufruf: $0 <Version> <Upstream-Klon>}"
UPSTREAM="$(cd "${2:?Aufruf: $0 <Version> <Upstream-Klon>}" && pwd)"
DIR="$(cd "$(dirname "$0")/.." && pwd)"

cd "$UPSTREAM"
git -c advice.detachedHead=false checkout -q -B "copr-$VERSION" "v$VERSION"
if ! git -c user.name=rapidraw-rpm -c user.email=rapidraw-rpm@invalid \
        am -3 --keep-cr "$DIR"/0*.patch > "$DIR/am.log" 2>&1; then
    git am --abort || true
    echo "Konflikt beim Anwenden der Patches auf v$VERSION, siehe am.log" >&2
    exit 2
fi
echo "Alle Patches passen auf v$VERSION."
