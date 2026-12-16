#!/bin/bash
# Create this project's release signing keys in <tree>/vendor/lineage-priv/keys, once. Never regenerate them:
# phones only accept updates signed with the keys their installed build was signed with. Back them up right after
# with scripts/backup-keys.sh. The keys have no password, like LineageOS's own build keys, so keep the tree private.
set -euo pipefail
TOP=${TOP:-$HOME/lineage24}; K=$TOP/vendor/lineage-priv/keys
SUBJECT=${SUBJECT:-/O=calcifer-av/OU=calcifer-av/CN=calcifer-av}
[ -x "$TOP/development/tools/make_key" ] || { echo "no development/tools/make_key in $TOP: sync the tree first" >&2; exit 1; }
[ -e "$K/releasekey.pk8" ] && { echo "keys already exist in $K: refusing to overwrite them" >&2; exit 1; }
umask 077
mkdir -p "$K"
for k in bluetooth media networkstack nfc platform releasekey sdk_sandbox shared testkey verifiedboot; do
  # make_key asks for a password; an empty line means none. It can exit non-zero after writing, so check the files.
  echo | "$TOP/development/tools/make_key" "$K/$k" "$SUBJECT" >/dev/null 2>&1 || true
  [ -s "$K/$k.pk8" ] && [ -s "$K/$k.x509.pem" ] || { echo "make_key failed for $k" >&2; exit 1; }
done
cat > "$K/keys.mk" <<'EOF'
PRODUCT_DEFAULT_DEV_CERTIFICATE := vendor/lineage-priv/keys/releasekey
PRODUCT_MAINLINE_SEPOLICY_DEV_CERTIFICATES := $(dir $(PRODUCT_DEFAULT_DEV_CERTIFICATE))
PRODUCT_MAINLINE_BLUETOOTH_SEPOLICY_DEV_CERTIFICATES := $(dir $(PRODUCT_DEFAULT_DEV_CERTIFICATE))
EOF
cat > "$K/BUILD.bazel" <<'EOF'
filegroup(
    name = "android_certificate_directory",
    srcs = glob([
        "*.pk8",
        "*.pem",
    ]),
    visibility = ["//visibility:public"],
)
EOF
echo "OK: $(ls "$K"/*.pk8 | wc -l) key pairs in $K"
openssl x509 -noout -subject -fingerprint -sha256 -in "$K/releasekey.x509.pem"
echo "Next: back them up with scripts/backup-keys.sh (interactive, over ssh -t)."
