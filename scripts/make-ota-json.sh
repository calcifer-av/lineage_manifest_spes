#!/bin/bash
# Print the updater index for a release zip, in the LineageOS 24.0 Updater format (a JSON list):
#   scripts/make-ota-json.sh <zip> <https download URL> > spes/gapps.json   (in calcifer-av/lineage_ota_spes)
# The Updater offers an entry only if its version and type match the installed build's ro.lineage.build.version and
# ro.lineage.releasetype, and its datetime is newer than the installed ro.build.date.utc.
set -euo pipefail
[ $# -eq 2 ] || { echo "usage: $0 <zip> <download-url>" >&2; exit 1; }
[[ $2 == https://* ]] || { echo "the Updater only accepts https URLs" >&2; exit 1; }
python3 -I - "$1" "$2" <<'EOF'
import hashlib, json, os, sys, zipfile
path, url = sys.argv[1], sys.argv[2]
with zipfile.ZipFile(path) as z:
    meta = dict(line.split('=', 1) for line in z.read('META-INF/com/android/metadata').decode().splitlines() if '=' in line)
h = hashlib.sha256()
with open(path, 'rb') as f:
    for block in iter(lambda: f.read(1 << 20), b''):
        h.update(block)
name = os.path.basename(path)           # lineage-24.0-<date>-UNOFFICIAL[-GAPPS]-spes.zip
parts = name.split('-')
assert parts[0] == 'lineage' and parts[3] == 'UNOFFICIAL', f'unexpected zip name: {name}'
entry = {
    'datetime': int(meta['post-timestamp']),
    'files': [{
        'filename': name,
        'os_patch_level': meta['post-security-patch-level'],
        'os_sdk_level': int(meta['post-sdk-level']),
        'sha256': h.hexdigest(),
        'size': os.path.getsize(path),
        'url': url,
    }],
    'type': parts[3],
    'version': parts[1],
}
print(json.dumps([entry], indent=4))
EOF
