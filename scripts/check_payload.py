#!/usr/bin/env python3
"""Verify a downstream AK3 against the selected profile, full boot and drivers."""
import argparse
import ctypes
from pathlib import Path
import struct
import subprocess
import zipfile
import zlib

ROOT = Path(__file__).resolve().parents[1]
BOOT = ROOT / "out/boot"


def require(ok, message):
    if not ok:
        raise SystemExit("check_payload: " + message)


def check_ramdisk(image, exp1):
    # Kbuild embeds a single Zstd frame. Other occurrences of its magic can
    # also be instruction bytes, so validate each candidate with libzstd.
    lib = ctypes.CDLL("libzstd.so.1")
    size = lib.ZSTD_findFrameCompressedSize
    size.argtypes = [ctypes.c_char_p, ctypes.c_size_t]
    size.restype = ctypes.c_size_t
    expected = (BOOT / "initramfs-full.cpio").read_bytes()
    offset = 0
    while True:
        i = image.find(bytes.fromhex("28b52ffd"), offset)
        require(i >= 0, "cannot match the embedded initramfs to the full cpio")
        offset = i + 4
        block = image[i:]
        n = size(block, len(block))
        if n <= len(block):
            decoded = subprocess.run(["zstd", "-dq"], input=block[:n], capture_output=True)
            if decoded.returncode == 0 and decoded.stdout == expected:
                break
    listing = subprocess.check_output(["cpio", "-it", "--quiet"], input=expected).decode()
    names = {s for s in listing.splitlines() if s.endswith(".ko")}
    required = ("oplus_chg_v2 camera qcom-hv-haptics qca_cld3_peach_v2 rmnet_shs "
                "sched-walt oplus_bsp_sched_ext oplus_sys_hans oplus_binder_strategy "
                "oplus_bsp_sched_assist oplus_bsp_frame_boost smcinvoke_dlkm")
    for mod in required.split():
        require(f"lib/modules/{mod}.ko" in names, f"missing {mod}")
    for mod in ("cvchg", "uvctl"):
        require(f"lib/modules/{mod}.ko" not in names, f"unexpected companion {mod}")
    zram_modules = {"zsmalloc"}
    for line in (ROOT / "perf/memcomp/mods-drop.txt").read_text().splitlines():
        zram_modules.update(line.split("#", 1)[0].split())
    for mod in zram_modules:
        require((f"lib/modules/{mod}.ko" in names) == (not exp1), f"wrong profile for {mod}")
    return names


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("profile", choices=["baseline", "exp3"])
    exp1 = parser.parse_args().profile == "exp3"
    release = (ROOT / "out/gki/include/config/kernel.release").read_text().strip()
    require(release.endswith("-bushi.love-exp3" if exp1 else "-bushi.love"), "wrong build tree")
    with zipfile.ZipFile(BOOT / "AnyKernel3-op13.zip") as z:
        require(z.testzip() is None, "bad zip")
        require(f"Linux {release} " in z.read("anykernel.sh").decode(), "wrong AK3 label")
        if exp1:
            installer = "tools/install-hmbird-guard.sh"
            for arc in ("bushi-hmbird-guard.sh", installer):
                require(z.read(arc) == (ROOT / "tools" / Path(arc).name).read_bytes(), arc)
            require(z.read("anykernel.sh").strip().endswith(b'. "$AKHOME/tools/install-hmbird-guard.sh"'),
                    "missing guard installer call")
        image = z.read("Image")
    with (BOOT / "boot-full.img").open("rb") as f:
        magic, n = struct.unpack("<8sI", f.read(12))
        f.seek(4096)
        require(magic == b"ANDROID!" and f.read(n) == image, "AK3 and boot-full differ")
    for token in (f"Linux version {release} ", "24 (880)", "NoMount: Loaded successfully"):
        require(token.encode() in image, "missing " + token)
    start = image.index(b"IKCFG_ST") + 8
    config = set(zlib.decompress(image[start:], 31).decode().splitlines())
    require(any(s.startswith('CONFIG_CMDLINE="') and 'fw_devlink=on' in s.rstrip('"').split()
                for s in config), "missing fw_devlink=on")
    for name in "KSU NOMOUNT RUST_OVERFLOW_CHECKS SCHED_CLASS_EXT BPF_JIT INITRAMFS_COMPRESSION_ZSTD".split():
        require(f"CONFIG_{name}=y" in config, name + " not built in")
    if exp1:
        for name in ("SCHED_BORE", "ANDROID_BINDER_IPC_RUST", "MEMCOMP", "ZSMALLOC", "CRYPTO_ZSTD", "PTSHARE", "PER_VMA_LOCK", "FS_VERITY"):
            require(f"CONFIG_{name}=y" in config, f"missing {name}")
        for name in ("ZRAM", "ZSWAP", "ANDROID_BINDER_IPC"):
            require(f"# CONFIG_{name} is not set" in config, name + " still enabled")
        require('CONFIG_MEMCOMP_DEFAULT_COMPRESSOR="zstd"' in config, "wrong compressor")
        for token in (b"7.0.6", b"ptshare_auto_vmas", b"memcomp_recomp", b"memcomp/dedup.h"):
            require(token in image, f"missing EXP3 feature {token!r}")
        require(b"BORE CPU Scheduler modification" in image and b"sched_bore" in image, "missing BORE")
    else:
        for flag in ("ANDROID_BINDER_IPC=y", "ZRAM=m", "ZSMALLOC=m", 'ZRAM_DEF_COMP="lz4"'):
            require("CONFIG_" + flag in config, f"missing {flag}")
        for name in ("SCHED_BORE", "ANDROID_BINDER_IPC_RUST", "MEMCOMP"):
            require(f"CONFIG_{name}=y" not in config, f"unexpected {name}")
    require(any(s.startswith("CONFIG_INITRAMFS_SOURCE=") and
                s.endswith('initramfs-full.cpio"') for s in config), "wrong layer")
    modules = check_ramdisk(image, exp1)
    root = BOOT / "stage/rd-full"
    require(modules == {str(p.relative_to(root)) for p in root.rglob("*.ko")},
            "staged and archived module lists differ")
    for name in modules:
        require(f"vermagic={release} ".encode() in (root / name).read_bytes(), name)
    subprocess.run(["python3", "-I", ROOT / "ref_8550/kernel-6.18/k618_stage_crc.py",
                    ROOT / "out/gki/Module.symvers", root / "lib/modules"], check=True)
    print(f"{release}: {len(image)} bytes, full ramdisk matched, {len(modules)} modules")


if __name__ == "__main__":
    main()
