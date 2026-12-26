#!/bin/bash
# Builds dist/: the package for the Store, and the zip for a USB drive.
set -e
cd "$(dirname "$0")"
: "${SMALI:?path of smali.jar}" "${NEMESIS_TOOLS:?the tools folder of the NEMESIS source}"
W=$(mktemp -d); mkdir -p dist "$W/usb/packages"
java -jar "$SMALI" assemble -a 19 -o "$W/classes.dex" src/Codes.smali
python3 - "$W" <<'P'
import sys, zipfile
with zipfile.ZipFile('package/bin/codes.jar', 'w', zipfile.ZIP_DEFLATED) as z:
    z.write(sys.argv[1] + '/classes.dex', 'classes.dex')
P
python3 "$NEMESIS_TOOLS/make_nemesis_package.py" package -o dist/n-button-reset-fix-package.zip
python3 - <<'P'
import zipfile
with zipfile.ZipFile('dist/n-button-reset-fix-usb.zip', 'w', zipfile.ZIP_DEFLATED) as z:
    z.writestr('NEMESIS.data', '[nemesis]\nversion=1.0\ntype=install\npath=packages/nbutton.resetfix.zip\n')
    z.write('dist/n-button-reset-fix-package.zip', 'packages/nbutton.resetfix.zip')
P
