#!/system/bin/sh
# Called after flash_boot on Android. Do not create /data/adb or touch an existing guard.
install_hmbird_guard() (
    [ "$(getprop ro.product.model)" = PJZ110 ] || return 0
    [ "$(getprop sys.boot_completed)" = 1 ] || {
        ui_print "HMBird guard skipped outside a running Android system"
        return 0
    }
    dir=/data/adb/service.d
    name=bushi-hmbird-guard.sh
    dst=$dir/$name
    if [ ! -d "$dir" ] || [ -L "$dir" ] || [ ! -x /data/adb/ksud ]; then
        ui_print "HMBird guard skipped (KernelSU service.d unavailable)"
        return 0
    fi
    if [ -e "$dst" ] || [ -L "$dst" ]; then
        ui_print "Existing HMBird guard kept without changes"
        return 0
    fi
    [ -f /system_ext/etc/init/oplusHmbirdBpfManager.rc ] || return 0
    [ ! -e /apex/vendor.oplus.hmbird/lib64/libhmbirdm.so ] || return 0
    [ ! -e /system_ext/lib64/libhmbirdm.so ] || return 0
    umask 077
    tmp=$(mktemp "$dir/.bushi-guard.XXXXXX") || return 1
    trap 'rm -f "$tmp"' EXIT
    cat "$AKHOME/$name" > "$tmp" &&
        cmp -s "$AKHOME/$name" "$tmp" &&
        chown 0:0 "$tmp" && chmod 0700 "$tmp" &&
        ln -T "$tmp" "$dst" || return 1
    ui_print "Installed EXP3 HMBird guard: $dst"
)
install_hmbird_guard || ui_print "Could not install HMBird guard. Check KernelSU service.d."
