#!/usr/bin/env bash
# Uebernimmt die Patches aus dem Branch copr-<Version> und hebt die Version
# in rapidraw.spec an. Aufruf: scripts/update-package.sh <Version> <Upstream-Klon>
set -euo pipefail

VERSION="${1:?Aufruf: $0 <Version> <Upstream-Klon>}"
UPSTREAM="$(cd "${2:?Aufruf: $0 <Version> <Upstream-Klon>}" && pwd)"
DIR="$(cd "$(dirname "$0")/.." && pwd)"
SPEC="$DIR/rapidraw.spec"
PACKAGER="Benedikt Nimmervoll <nimmervoll.benedikt+copr@gmail.com>"

rm -f "$DIR"/0*.patch
git -C "$UPSTREAM" format-patch -q --zero-commit -o "$DIR" "v$VERSION..copr-$VERSION"

# Kein rpmdev-bumpspec: es fehlt auf den Ubuntu-Runnern von GitHub.
DATE="$(LC_ALL=C date -u +'%a %b %d %Y')"
sed -i -E "s/^(Version:[[:space:]]+).*/\1$VERSION/; s/^(Release:[[:space:]]+)[0-9]+/\11/" "$SPEC"
sed -i "/^%changelog$/a\\
* $DATE $PACKAGER - $VERSION-1\\
- Update auf $VERSION, Patches neu auf v$VERSION angewendet\\
" "$SPEC"
echo "rapidraw.spec auf $VERSION gesetzt."
