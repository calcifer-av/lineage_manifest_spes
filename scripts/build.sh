#!/bin/bash
# LineageOS 24.0 build for the Redmi Note 11 (spes): apply patches/, lunch lineage_spes-<release>-<variant>, then m bacon.
# Run it detached on the Oracle build VM:  nohup setsid scripts/build.sh >/dev/null 2>&1 < /dev/null &
# Status: $NOTES/STATUS-build (BUILDING, DONE or FAILED). Log: $NOTES/build.log; the previous log is archived first.
# WITH_GMS=true (the default) builds MindTheGapps in; WITH_GMS=false builds the vanilla flavour.
TOP=${TOP:-$HOME/lineage24}; N=${NOTES:-$HOME/lineage-notes/spes}; S=$N/STATUS-build; L=$N/build.log
VARIANT=${VARIANT:-userdebug}; RELEASE=${RELEASE:-cp2a}; GMS=${WITH_GMS:-true}
mkdir -p "$N/archive"
[ -s "$L" ] && cp -p "$L" "$N/archive/build-$(cat "$N/build.start" 2>/dev/null || date -u +%FT%TZ).log"
fail() { echo "$1" > "$L"; echo FAILED > "$S"; exit 1; }
cd "$TOP" || fail "no tree at $TOP"
[ -s vendor/lineage-priv/keys/releasekey.pk8 ] || fail "no release keys in vendor/lineage-priv/keys: run scripts/gen-keys.sh"
# Keep each flavour in its own output directory and point out at it: LineageOS builds the kernel with relative paths
# only when OUT_DIR is out.
flavour=$([ "$GMS" = true ] && echo gapps || echo vanilla)
[ -e out ] && [ ! -L out ] && fail "out is a directory, not a link: move it to out-<flavour> first"
mkdir -p "out-$flavour" && ln -sfn "out-$flavour" out
bash "$TOP/.repo/local_manifests/scripts/apply-patches.sh" > "$L" 2>&1 || { echo "patches do not apply (see above)" >> "$L"; echo FAILED > "$S"; exit 1; }
echo BUILDING > "$S"; date -u +%FT%TZ > "$N/build.start"
( while [ "$(cat "$S")" = BUILDING ]; do a=$(df --output=avail -BG "$TOP" | tail -1 | tr -dc 0-9); [ -n "$a" ] && [ "$a" -lt 60 ] && echo "$(date -u +%T) only ${a}G free" >> "$N/disk-warning"; sleep 300; done ) &
export WITH_GMS=$GMS
source build/envsetup.sh >> "$L" 2>&1
if lunch "lineage_spes-$RELEASE-$VARIANT" >> "$L" 2>&1 && m bacon -j"$(nproc)" >> "$L" 2>&1; then echo DONE > "$S"; else echo FAILED > "$S"; fi
date -u +%FT%TZ > "$N/build.end"
