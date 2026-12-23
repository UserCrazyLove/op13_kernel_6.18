#!/bin/bash
# Optional battery cutoff controller for the PJZ110. Build after build_bootimg.sh.
set -eo pipefail
. "$(dirname "$0")/env.sh"
. "$ROOT/scripts/companion.sh" uvctl

tag=v13.0.0
rev=9db7a08c5872152c8cac53717cefbc58c6e42acd
raw=https://raw.githubusercontent.com/aapplle/op13-battery-unlock/$rev
download upstream.zip 0a09c751afb7afd552eeeb9ccad58401edb7568cb581ed540834158e85affd34 \
    "https://github.com/aapplle/op13-battery-unlock/releases/download/$tag/uvctl-universal-$tag.zip"
download uvctl.c 8e5bf4efd1be9c196e83407e6b98de3b26d57ba41f95aa9f53c2cd708bd88392 \
    "$raw/%E5%86%85%E6%A0%B8%E6%BA%90%E7%A0%81/uvctl.c"
download LICENSE edaef632cbb643e4e7a221717a6c441a4c1a7c918e6e4d56debc3d8739b233f6 "$raw/LICENSE"
download THIRD-PARTY-NOTICES.md 33ed22320ce3fbceca47f2aa0f24594ca28bf88754c407de1eb0f0bb18068f68 "$raw/THIRD-PARTY-NOTICES.md"
download Apache-2.0.txt c71d239df91726fc519c6eb72d318ec65820627232b2f796219e87dcf35d0ab4 "$raw/LICENSES/Apache-2.0.txt"
build_companion find_votable vote_override oplus_comm_update_vbat_uv_thr vbat_uv_show \
    oplus_chg_vg_get_batt_deep_term_volt oplus_chg_vg_set_batt_deep_term_volt \
    oplus_chg_vg_set_batt_deep_dischg_count

cd "$pkg"
mkdir -p LICENSES
cp "$cache/THIRD-PARTY-NOTICES.md" .
cp "$cache/Apache-2.0.txt" LICENSES/
# The upstream fallback compares only major.minor. Cover all boot and WebUI
# entry points, while keeping cleanup and read-only diagnostics available.
mv bin/uvctl bin/uvctl.bin
cat > bin/uvctl <<'SH'
#!/system/bin/sh
case "$1" in
    uninstall|restore|recon) ;;
    *)
        if [ "$(cat /proc/sys/kernel/osrelease)" != '@RELEASE@' ]; then
            echo 'uvctl requires @RELEASE@' >&2
            exit 1
        fi ;;
esac
exec "${0%/*}/uvctl.bin" "$@"
SH
sed -i "s/@RELEASE@/$release/g" bin/uvctl
chmod 0755 bin/uvctl bin/uvctl.bin
sed -i "s/^name=.*/name=欧加电池解容 uvctl ($release)/; s/^version=.*/version=13.0.0-bushi/; /^description=/cdescription=一加 13 PJZ110 专用。首次安装启用 A1，关机阈值 2800 mV。A1 和 A2 使用软件控制，B 模式按需加载专用内核模块并可写入电量计。" module.prop

# PJZ110 fresh install only. Preserve existing settings and restore data on upgrade.
cat > uvctl.conf <<'CONF'
ENABLED=1
MODE=a1
TARGET_MV=2800
REAL_SOC=0
NO_SUPER_PS=0
CONF
sed -i "2a [ \"\$(cat /proc/sys/kernel/osrelease)\" = '$release' ] || abort 'Requires $release'\n[ \"\$(getprop ro.product.model)\" = PJZ110 ] || abort 'Requires PJZ110'" customize.sh
sed -i 's/多机型 Rust + COUI 通用版/PJZ110 专用版/; s/默认启用 Mode A1.*"/首次安装启用 A1，单芯关机阈值 2800 mV，保留系统超级省电策略"/' customize.sh
printf '\nset_perm "$MODPATH/bin/uvctl.ko" 0 0 0644\n' >> customize.sh
for file in *.sh bin/uvctl META-INF/com/google/android/update-binary; do sh -n "$file"; done
printf 'Upstream https://github.com/aapplle/op13-battery-unlock/commit/%s\nKernel %s\n' "$rev" "$release" > BUILD.txt
pack_companion
