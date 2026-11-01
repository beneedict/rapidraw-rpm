#!/bin/bash
# COPR-Quellmethode "Custom" fuer RapidRAW. COPR fuehrt das Skript mit Netzwerk aus.
# Es holt Spec und Patches aus https://github.com/beneedict/rapidraw-rpm und das
# Quellarchiv des Tags aus der Spec. Die Version folgt nicht dem neuesten Release,
# weil die Patches zu genau einem Tag gehoeren.
set -euo pipefail

git clone --quiet --depth 1 https://github.com/beneedict/rapidraw-rpm.git pkg
cp pkg/rapidraw.spec pkg/*.patch .
rm -rf pkg

spectool -g rapidraw.spec
ls -la
