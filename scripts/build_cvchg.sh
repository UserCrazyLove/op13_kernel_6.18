#!/bin/bash
# Optional KernelSU companion for PJZ110. Build after build_bootimg.sh.
# Keep the controller, hooks and policy out of the AK3 and the boot ramdisk.
set -eo pipefail
. "$(dirname "$0")/env.sh"
. "$ROOT/scripts/companion.sh" cvchg

# Pin the upstream controller and its matching kernel source. No GKI CRC overrides.
tag=v2.2.0
rev=2a2eb43a4ba8a5a0ff200e792748bebc0f397855
download upstream.zip b5b5d6d8b74ad038cae4c1d5f56a59505cc743881cbc07ec979f25a6a0bb8fdc \
    "https://github.com/aapplle/op13-cvchg/releases/download/$tag/cvchg-universal-$tag.zip"
download cvchg.c d5ed0a96de82baa5e969692b2d1e4a846adaa8a404992dce4dc3cb01cf57c869 \
    "https://raw.githubusercontent.com/aapplle/op13-cvchg/$rev/src/cvchg.c"
download LICENSE 8177f97513213526df2cf6184d8ff986c675afb514d4e68a404010521b880643 \
    "https://raw.githubusercontent.com/aapplle/op13-cvchg/$rev/LICENSE"

build_companion vote puc2_strategy_register puc_strategy_get_data oplus_ufcs_monitor_work \
    oplus_ufcs_gauge_update_work oplus_pps_monitor_work oplus_pps_charge_allow_check oplus_chg_adsp_ufcs_pdo_set

# v2.2.0 selects bin/cvchg.ko by major.minor. Bind both entry points to
# the exact build so an OTA or a kernel swap cannot silently select it.
cd "$pkg"
sed -i "1a [ \"\$(cat /proc/sys/kernel/osrelease)\" = '$release' ] || abort 'Requires $release'" customize.sh
sed -i "1a [ \"\$(cat /proc/sys/kernel/osrelease)\" = '$release' ] || exit 0" service.sh
sed -i "s/Rust 统一多机型版/$release 专用版/; s/多 KMI 内核钩子/专用内核钩子/" customize.sh
sed -i "s/^name=.*/name=cvchg ($release)/; s/^version=.*/version=$tag-bushi/; s/多 KMI 内核钩子/专用内核钩子/" module.prop
for file in customize.sh service.sh post-fs-data.sh uninstall.sh; do sh -n "$file"; done
printf 'Upstream https://github.com/aapplle/op13-cvchg/commit/%s\nKernel %s\n' "$rev" "$release" > BUILD.txt
pack_companion
