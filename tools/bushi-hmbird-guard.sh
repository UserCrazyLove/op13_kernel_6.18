#!/system/bin/sh
# ColorOS on OnePlus 13: skip the restart loop when both loader targets are absent.
[ "$(getprop ro.product.model)" = PJZ110 ] || exit 0
[ "$(getprop ro.kernel.version)" = 6.18 ] || exit 0
[ -f /system_ext/etc/init/oplusHmbirdBpfManager.rc ] || exit 0

# init sets this switch on boot. Allow for service.d running just before that action.
tries=0
while [ -z "$(getprop sys.oplus.hmbird.manager.enable)" ] && [ "$tries" -lt 10 ]; do
    sleep 1
    tries=$((tries + 1))
done
[ "$(getprop sys.oplus.hmbird.manager.enable)" = 1 ] || exit 0
[ "$(cat /sys/kernel/sched_ext/state 2>/dev/null)" = disabled ] || exit 0
[ -d /apex ] && [ -d /system_ext/lib64 ] || exit 0
[ ! -e /apex/vendor.oplus.hmbird/lib64/libhmbirdm.so ] || exit 0
[ ! -e /system_ext/lib64/libhmbirdm.so ] || exit 0
setprop sys.oplus.hmbird.manager.enable 0
