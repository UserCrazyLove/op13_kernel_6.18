#!/bin/bash
# One fresh source/output tree per profile. Used by both local and Actions builds.
set -eo pipefail
cd "$(dirname "$0")/.."
profile=${1:-exp1}
companions=${2:-true}
case "$profile" in
    baseline) export OP13_EXP1=0 OP13_MEMCOMP=0 ;;
    exp1)     export OP13_EXP1=1 OP13_MEMCOMP=1 ;;
    *) echo "Expected baseline or exp1" >&2; exit 2 ;;
esac
case "$companions" in true|false) ;; *) echo "Expected true or false" >&2; exit 2 ;; esac
export OP13_PERF=1 OP13_LOGGER=0 OP13_REFRESH_PINS=0
if [ -e out/gki/.config ]; then
    echo "Existing build found. Use a clean checkout per profile." >&2
    exit 1
fi
if [ "$(uname -m)" != aarch64 ] && ! grep -q '^enabled' /proc/sys/fs/binfmt_misc/qemu-aarch64; then
    echo "Enable qemu-aarch64 binfmt for the AK3 tests before building." >&2
    exit 1
fi
bash scripts/fetch.sh
for stage in gki soc tp oplus extra vendor display bootimg ak3; do
    echo "==> $profile / $stage"
    bash "scripts/build_$stage.sh"
done
if [ "$companions" = true ]; then
    bash scripts/build_cvchg.sh
    bash scripts/build_uvctl.sh
fi
bash scripts/package_downstream.sh "$profile" "$companions"
