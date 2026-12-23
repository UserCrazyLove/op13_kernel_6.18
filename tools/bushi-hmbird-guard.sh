#!/system/bin/sh
# ColorOS on OnePlus 13: skip the restart loop when both loader targets are absent.
[ "$(uname -r)" = 6.18.70-bushi.love-exp2 ] || exit 0
[ "$(getprop ro.product.model)" = PJZ110 ] || exit 0
[ "$(getprop ro.kernel.version)" = 6.18 ] || exit 0
[ -f /system_ext/etc/init/oplusHmbirdBpfManager.rc ] || exit 0

# init sets this switch on boot. Allow for service.d running just before that action.
tries=0
while [ "$tries" -lt 30 ]; do
    case "$(getprop sys.oplus.hmbird.manager.enable)" in
        0) exit 0 ;;
        1) [ -r /sys/kernel/sched_ext/state ] && break ;;
    esac
    [ "$(getprop sys.boot_completed)" != 1 ] || break
    sleep 1
    tries=$((tries + 1))
done
[ "$(getprop sys.oplus.hmbird.manager.enable)" = 1 ] || exit 0
[ "$(cat /sys/kernel/sched_ext/state 2>/dev/null)" = disabled ] || exit 0
[ -d /apex ] && [ -d /system_ext/lib64 ] || exit 0
[ ! -e /apex/vendor.oplus.hmbird/lib64/libhmbirdm.so ] || exit 0
[ ! -e /system_ext/lib64/libhmbirdm.so ] || exit 0
setprop sys.oplus.hmbird.manager.enable 0
