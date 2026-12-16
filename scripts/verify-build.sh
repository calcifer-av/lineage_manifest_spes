#!/bin/bash
# Check a finished spes build before releasing it: the zip and fastboot images exist, everything is signed with this
# project's keys, and the kernel carries SukiSU Nova, SUSFS and NoMount. Prints RESULT: ALL_OK or the failures.
TOP=${TOP:-$HOME/lineage24}; P=$TOP/out/target/product/spes; K=$TOP/vendor/lineage-priv/keys
fails=0; pass() { echo "PASS $*"; }; fail() { echo "FAIL $*"; fails=$((fails + 1)); }
Z=$(ls -t "$P"/lineage-24.0-*-spes.zip 2>/dev/null | head -1)
[ -n "$Z" ] && pass "zip $(basename "$Z") $(du -h "$Z" | cut -f1)" || { fail "no lineage-24.0-*-spes.zip in $P"; echo "RESULT: $fails FAILED"; exit 1; }
size=$(stat -c %s "$Z"); [ "$size" -lt 2147483648 ] && pass "zip under GitHub's 2 GiB asset limit" || fail "zip is $size bytes: too big for a GitHub release asset"
cmp -s <(unzip -p "$Z" META-INF/com/android/otacert) "$K/releasekey.x509.pem" && pass "zip signed with this project's release key" || fail "zip otacert is not vendor/lineage-priv/keys/releasekey"
meta=$(unzip -p "$Z" META-INF/com/android/metadata)
grep -q '^pre-device=spes,spesn$' <<<"$meta" && pass "zip is for spes and spesn" || fail "zip pre-device is not spes,spesn"
echo "     $(grep -E '^post-(security-patch-level|sdk-level|timestamp)=' <<<"$meta" | tr '\n' ' ')"
prop() { grep -m1 "^$1=" "$P/system/build.prop" 2>/dev/null | cut -d= -f2-; }
[ "$(prop ro.build.tags)" = release-keys ] && pass "ro.build.tags=release-keys" || fail "ro.build.tags is $(prop ro.build.tags)"
echo "     ro.lineage.build.version=$(prop ro.lineage.build.version) ro.lineage.releasetype=$(prop ro.lineage.releasetype) ro.build.date.utc=$(prop ro.build.date.utc)"
apk=$P/system/priv-app/Settings/Settings.apk
if [ -s "$apk" ] && command -v unzip >/dev/null; then
  cert=$(unzip -p "$apk" 'META-INF/*.RSA' 2>/dev/null | openssl pkcs7 -inform DER -print_certs 2>/dev/null | openssl x509 -noout -fingerprint -sha256 2>/dev/null)
  want=$(openssl x509 -noout -fingerprint -sha256 -in "$K/platform.x509.pem")
  if [ -z "$cert" ]; then echo "     (Settings.apk has no v1 signature to compare; skipped)"
  elif [ "$cert" = "$want" ]; then pass "Settings.apk signed with this project's platform key"
  else fail "Settings.apk is not signed with this project's platform key"; fi
fi
kernel=$P/kernel; [ -s "$kernel" ] || kernel=$(ls "$P"/obj/KERNEL_OBJ/arch/arm64/boot/Image 2>/dev/null)
# spes ships Image.gz: read the strings of the decompressed kernel.
kstrings() { if gzip -t "$kernel" 2>/dev/null; then zcat "$kernel" | strings; else strings "$kernel"; fi; }
if [ -s "$kernel" ]; then
  echo "     kernel: $(kstrings | grep -m1 '^Linux version' | cut -c1-110)"
  for w in KernelSU susfs nomount; do kstrings | grep -qi "$w" && pass "kernel mentions $w" || fail "kernel has no trace of $w"; done
else fail "no kernel image in $P"; fi
for img in boot vendor_boot dtbo vbmeta; do
  [ -s "$P/$img.img" ] && pass "$img.img $(du -h "$P/$img.img" | cut -f1)" || fail "no $img.img"
done
[ $fails -eq 0 ] && echo "RESULT: ALL_OK" || echo "RESULT: $fails FAILED"
