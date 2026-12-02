# RapidRAW als RPM (Fedora COPR)

Dieses Repository baut [RapidRAW](https://github.com/CyberTimon/RapidRAW) als RPM aus dem Quellcode.
Das Paket enthält zwei Änderungen an der Linsenkorrektur, die upstream noch fehlen.
COPR baut das Paket und stellt es als `dnf`-Repository bereit:
https://copr.fedorainfracloud.org/coprs/beneedict/rapidraw/

## Was das Paket anders macht als upstream

Upstream v1.7.2 wendet beim Dekodieren die DNG-Opcode-Listen 1 und 2 an (damit auch
`FixVignetteRadial`) und wertet Lensfun-Profile seit `f9d95eaa` mit korrektem Radius,
umgerechneten `ptlens`-/`poly3`-Termen und Crop-Faktor aus. Diese Änderungen sind im
Paket nicht enthalten.

| Patch | Inhalt | Upstream |
|---|---|---|
| `0001-Use-the-DNG-list-3-and-Panasonic-lens-data-that-upst.patch` | Liest die noch fehlenden eingebetteten Daten: DNG-Opcode-Liste 3 (`WarpRectilinear` mit Verzerrung und lateraler chromatischer Aberration) und Panasonic-Tag `0x0119` (Verzerrung, RW2/RWL). Die Vignettierung aus Liste 2 wird nicht erneut angewendet, weil der Dekoder sie schon korrigiert. Im Auto-Modus kommt jeder Korrekturtyp aus der RAW-Datei, wenn sie ihn enthält; sonst bleibt der Lensfun-Wert. | [PR #1687](https://github.com/CyberTimon/RapidRAW/pull/1687), Issue [#1289](https://github.com/CyberTimon/RapidRAW/issues/1289) |
| `0002-Take-each-Lensfun-correction-type-from-the-matching-.patch` | Wählt je Korrekturtyp (Verzerrung, TCA, Vignettierung) den Kalibrier-Eintrag, dessen Crop-Faktor zur Kamera passt. Ein Vollformatobjektiv an einer Crop-Kamera verliert dadurch nicht mehr Verzerrung und TCA, wenn der sensorpassende Eintrag nur Vignettierung enthält. | Issue [#1689](https://github.com/CyberTimon/RapidRAW/issues/1689) |

Die Erkennung von Festobjektiven über den Lensfun-Mount ([PR #1686](https://github.com/CyberTimon/RapidRAW/pull/1686)) ist seit v1.6.4 upstream enthalten.

## Dateien

| Datei | Zweck |
|---|---|
| `rapidraw.spec` | RPM-Spec. Der Bau lädt Crates, npm-Pakete und ONNX Runtime aus dem Internet. |
| `0001-*.patch`, `0002-*.patch` | Die Änderungen, erzeugt mit `git format-patch v<Version>..copr-<Version>`. |
| `make-srpm.sh` | Lädt das Quellarchiv des Tags und erzeugt das SRPM in `out/`. |
| `copr-custom.sh` | Skript für die COPR-Quellmethode „Custom“. Erzeugt Spec und Quellen in COPR. |
| `scripts/rebase-patches.sh` | Wendet die Patches auf ein neues Tag an. |
| `scripts/update-package.sh` | Erzeugt die Patches neu und setzt die Version in der Spec. |
| `.github/workflows/update.yml` | Prüft täglich auf neue Releases, öffnet Pull Request oder Issue. |
| `.github/workflows/copr.yml` | Startet den COPR-Bau nach Änderungen an Spec oder Patches auf `main`. |

## Voraussetzungen

1. Installiere die Werkzeuge: `sudo dnf install mock rpmdevtools rpmlint copr-cli`
2. Füge deinen Benutzer zur Gruppe `mock` hinzu: `sudo usermod -aG mock $USER`
3. Melde dich ab und wieder an.

## Lokal bauen und testen

1. Erzeuge das SRPM: `./make-srpm.sh`
2. Baue das RPM mit Netzwerk:
   `mock -r fedora-44-x86_64 --enable-network --rebuild out/rapidraw-1.7.2-1.fc44.src.rpm`
   Statt `fedora-44-x86_64` geht auch `fedora-45-x86_64`; Pfade unten dann entsprechend.
3. Das RPM liegt danach in `/var/lib/mock/fedora-44-x86_64/result/`.
4. Prüfe das RPM: `rpmlint /var/lib/mock/fedora-44-x86_64/result/rapidraw-1.7.2-1.fc44.x86_64.rpm`

## COPR einrichten (einmalig)

1. Lege das Projekt mit Netzwerk beim Bau an:
   `copr-cli create rapidraw --chroot fedora-44-x86_64 --chroot fedora-45-x86_64 --enable-net on`
   `--chroot` lässt sich wiederholen. Später ändern:
   `copr-cli modify rapidraw --chroot fedora-44-x86_64 --chroot fedora-45-x86_64`
   (die Liste wird ersetzt, nicht ergänzt; fehlende Chroots werden abgeschaltet).
2. Trage das Paket ein:

```
copr-cli add-package-custom rapidraw --name rapidraw --script copr-custom.sh \
    --script-builddeps "git curl rpmdevtools" \
    --script-chroot fedora-latest-x86_64 --webhook-rebuild on --timeout 43200
```

`--timeout 43200` erlaubt 12 Stunden pro Bau. Die Spec schaltet LTO ab, damit der Bau deutlich kürzer bleibt.

Bau von Hand starten: `copr-cli build-package rapidraw --name rapidraw`

## Neue RapidRAW-Version (automatisch)

Der Workflow `.github/workflows/update.yml` prüft jeden Tag um 05:17 UTC das neueste Release von RapidRAW.
Starten von Hand: „Actions“ → „Neue RapidRAW-Version“ → „Run workflow“, optional mit Version.

1. Ist das Release neuer als `Version:` in `rapidraw.spec`, klont der Workflow RapidRAW.
2. `scripts/rebase-patches.sh` wendet die Patches mit `git am -3` auf das neue Tag an.
3. Der Workflow baut das Frontend und führt `cargo fmt --check`, `cargo clippy` und `cargo test --lib` aus.
4. Ist alles grün, setzt `scripts/update-package.sh` die Version und erzeugt die Patches neu.
   Der Workflow öffnet einen Pull Request `update-<Version>`.
5. Prüfe den Pull Request und merge ihn. `.github/workflows/copr.yml` startet dann den COPR-Bau.

Schlägt ein Schritt fehl, öffnet der Workflow ein Issue mit den Logs. COPR behält die letzte gute Version.

Achtung: Grüne Tests beweisen nicht, dass neue Upstream-Funktionen die eingebettete Korrektur bekommen.
Prüfe vor dem Merge, ob Upstream neue Aufrufer von `apply_geometry_warp`, Effekt-Karten oder Masken gebaut hat.
Dort muss `source_path` ankommen.

### Einrichtung (einmalig)

1. Kopiere in COPR unter „Settings“ → „Integrations“ die Adresse „Custom webhook“.
   Sie hat die Form
   `https://copr.fedorainfracloud.org/webhooks/custom/<Projekt-ID>/<UUID>/<Paketname>/`
   und endet auf dem Paketnamen, hier also auf `/rapidraw/`. Die Projekt-ID liefert
   `curl -s "https://copr.fedorainfracloud.org/api_3/project?ownername=beneedict&projectname=rapidraw"`.
   Beleg: `custom_url` in
   [coprs_general.py](https://github.com/fedora-copr/copr/blob/main/frontend/coprs_frontend/coprs/views/coprs_ns/coprs_general.py)
   ist `".../webhooks/custom/{copr.id}/{webhook_secret}/" + "<PACKAGE_NAME>/"`, und
   [webhooks_general.py](https://github.com/fedora-copr/copr/blob/main/frontend/coprs_frontend/coprs/views/webhooks_ns/webhooks_general.py)
   antwortet ohne Paketnamen mit `PACKAGE_NAME_REQUIRED`.
2. Lege sie im GitHub-Repo als Secret `COPR_WEBHOOK_URL` an: `gh secret set COPR_WEBHOOK_URL`
3. Erlaube Actions das Anlegen von Pull Requests: „Settings“ → „Actions“ → „General“ →
   „Allow GitHub Actions to create and approve pull requests“.

### Von Hand bei Konflikten

1. Rebase den Branch `copr-<alt>` in der Arbeitskopie auf den neuen Tag. Nenne ihn `copr-<neu>`.
2. Prüfe den Branch: `cargo fmt --check`, `cargo clippy`, `cargo test --lib`.
3. Erzeuge die Patches neu: `git format-patch --zero-commit -o <dieses Repo> v<neu>..copr-<neu>`
4. Setze die Version: `rpmdev-bumpspec -n <neu> rapidraw.spec`
5. Baue lokal mit mock (Abschnitt oben).
6. Pushe auf `main`. COPR baut dann von selbst.

Wird ein Patch upstream übernommen, scheitert `git am`. Lösche dann den Patch und seine `Patch`-Zeile in der Spec.

## Installieren

1. Binde das Repository ein: `sudo dnf copr enable beneedict/rapidraw`
2. Installiere RapidRAW: `sudo dnf install rapidraw`

Updates kommen danach mit `sudo dnf upgrade`.

## Bekannte Punkte

- Das COPR `mineiro/utility-belt` liefert ein Paket mit demselben Namen `rapidraw`. Aktiviere nicht beide zugleich.
- Das Flatpak von Flathub und dieses RPM teilen sich keine Einstellungen. Das Flatpak speichert unter `~/.var/app/io.github.CyberTimon.RapidRAW/`.
- Ohne das Feature `tethering`. Kamera-Tethering fehlt deshalb.
