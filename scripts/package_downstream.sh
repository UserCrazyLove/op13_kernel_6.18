#!/bin/bash
# Recheck the actual flashable zip before collecting any files for download.
set -euo pipefail
cd "$(dirname "$0")/.."
profile=${1:?expected baseline or exp3}
companions=${2:?expected true or false}
case "$profile" in baseline|exp3) ;; *) exit 2 ;; esac
case "$companions" in true|false) ;; *) exit 2 ;; esac
cmp configs/sources.lock src/pins.lock
test -f out/vendor-log/failed.txt && [ ! -s out/vendor-log/failed.txt ] || {
    echo 'Missing vendor build report or unresolved modules' >&2
    exit 1
}
bash scripts/check_op15_fallback.sh
python3 -I scripts/check_payload.py "$profile"
boot=out/boot
ak3=$boot/AnyKernel3-op13.zip
release=$(<out/gki/include/config/kernel.release)
[[ $release =~ ^6\.18\.[0-9]+-bushi\.love(-exp3)?$ ]] || exit 1
# AVB resolves the partition name 'boot' relative to the image directory.
# Isolate boot-full.img from the sibling boot.img when checking the hash.
tmp=$(mktemp -d out/verify.XXXXXXXX)
trap 'rm -rf "$tmp"' EXIT
cp "$boot/boot-full.img" "$tmp/boot.img"
python3 -I "$boot/avb/avbtool.py" verify_image --image "$tmp/boot.img" --key "$boot/avb/testkey_rsa4096.pem"
bash scripts/test_ak3.sh "$ak3"
bash scripts/test_ak3.sh "$ak3" "$boot/boot-full.img"

dest=$tmp/package
mkdir -p "$dest"
cp "$ak3" "$dest/AnyKernel3-OP13-$release.zip"
if [ "$companions" = true ]; then
    mkdir "$dest/optional"
    for name in cvchg uvctl; do
        files=(out/"$name"/"$name"-v*-"$release".zip)
        [ "${#files[@]}" = 1 ] && [ -s "${files[0]}" ] || { echo "Expected one $name package"; exit 1; }
        file=${files[0]}
        unzip -tq "$file"
        unzip -p "$file" BUILD.txt | grep -Fx "Kernel $release"
        unzip -p "$file" "bin/$name.ko" > "$tmp/$name.ko"
        [ -n "$(modinfo -F signer "$tmp/$name.ko")" ]
        [[ $(modinfo -F vermagic "$tmp/$name.ko") == "$release "* ]]
        cp "$file" "$dest/optional/"
    done
    python3 -I ref_8550/kernel-6.18/k618_stage_crc.py out/gki/Module.symvers "$tmp"
    if [ "$profile" = exp3 ]; then
        python3 -I scripts/build_power.py
        power="out/power/bushi_power-v1.0.0-$release.zip"
        unzip -tq "$power"
        mkdir "$dest/combined"
        cp "$power" "$dest/combined/"
    fi
fi
cp src/pins.lock "$dest/"
printf 'kernel=%s\nprofile=%s\ncommit=%s\n' "$release" "$profile" "$(git rev-parse HEAD)" > "$dest/build.txt"
(
    cd "$dest"
    shopt -s nullglob
    sha256sum *.zip optional/*.zip combined/*.zip pins.lock build.txt > SHA256SUMS
    sha256sum -c SHA256SUMS
)
mkdir -p out/packages
rm -rf "out/packages/$profile"
mv "$dest" "out/packages/$profile"
echo "Package directory: out/packages/$profile"
