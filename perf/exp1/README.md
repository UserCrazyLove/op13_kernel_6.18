# OnePlus 13 performance patches for EXP3

The EXP3 profile builds `6.18.70-bushi.love-exp3`. Rebuild all modules.
Use the release tags to reproduce earlier packages.

## EXP3 source changes

Source revision [JlANBA r2](https://github.com/JlANBA/op13_kernel_6.18/tree/f427e55078b1fdfe9c966f40813a7b728262a9c2).
The files below use LF and retain the authors' original credits.

- From `perf/patches/`, 0004 and 0008 by walunt236 split the thread table
  lock, retain EAGAIN filtering and add Binder range allocation caches. The
  Oryon target and opt-level 3 are scoped to rust_binder_main, kernel and pin_init.
- 0007 adapts Masahito Suzuki's BORE 7.0.6. This tree accounts for the ACK
  scheduler Makefile's existing optimization flags. Task fork samples the
  child lists only under a successful tasklist read trylock because concurrent
  reparenting still uses list_splice_tail_init.
- 0009 and 0010 by walunt236 enable batched F2FS reads for eligible files and
  automatic page table sharing for eligible read-only mappings in privileged
  Zygote-style processes. Check `/proc/sys/vm/ptshare_auto` and the cumulative
  `/proc/sys/vm/ptshare_auto_vmas` counter. A zero count means no automatic
  mapping was recorded.
- From `patches/memcomp/`, 0020 by walunt236 handles compressed-page faults
  under the VMA lock. Retain 0016 through 0018 from the EXP2 series.
- The optional oplus_btuart_ux probe depends on compiler-specific offsets.
  Omit that module in EXP3. Retain the ordinary Bluetooth and UART drivers.
- NoMount protocol 24 needs a compatible VFS client, e.g. Hybrid Mount 6.3.0.
  Keep SLUB_DEBUG, MEM_ALLOC_PROFILING and Rust overflow checks enabled.

## Earlier patches

EXP2 reuses the EXP1 patch series with Android 17 ACK 6.18.70. The build
entry point sets OP13_EXP1=1 to select these shared patches and configuration.
Follow the [build instructions](../../README.md) for the desired release. The scheduler changes affect task layout, so rebuild all
drivers and both optional modules against the same kernel.

## Changes and provenance

- The existing [memcomp series](../memcomp/) provides compressed anonymous and
  shmem storage. EXP1 selects Zstd. Zsmalloc is built in. The tree excludes ZRAM,
  HybridSwap ZRAM and the dependent modules listed in `../memcomp/mods-drop.txt`.
  No disk swapfile, writeback daemon or ColorOS policy script is installed.
- Native Rust Binder uses the Hans vendor hook bridge and synchronous VIP queue
  from [walunt236](https://github.com/walunt236/op13_kernel_6.18/tree/b72bd987d5278756302f5d1159edd367738c854a/opt/patches)
  (0023, 0028). When both queues have work, up to four VIP items are served
  before one regular item. RT or nice <= 0 synchronous transactions qualify.
  Direct delivery to waiting threads remains unchanged. Rust overflow checks stay on.
  The bridge forwards transaction and reply events. It supplies an empty proc list
  and stable lock to C consumers. Hans cannot enumerate live Rust processes through
  that list. The driver also guards queries arriving before the first open.
- [JlANBA r5](https://github.com/JlANBA/op13_kernel_6.18/tree/86bd7784defade87b775034b8e83cc87ce603d32/perf/patches)
  provides the Rust Binder EAGAIN warning change. Haptics retains debug-level
  output. EXP1 rate-limits the smcinvoke "invalid scenario" message.
  EXP2 logs it at debug level, following palazik dev.
- EXP1 and EXP2 used [BORE 6.6.1](https://github.com/CachyOS/kernel-patches/blob/54512f714f1a14813933fa7d3974fa47d09783ca/6.18/sched/0001-bore.patch)
  by Masahito Suzuki, packaged by Piotr Gorski, adapted to ACK entity lag,
  preemption, exported base slice, and Android futex hooks. Sampling child lists
  uses a nonblocking tasklist read lock to exclude concurrent reparenting.
  BORE affects fair scheduling. WALT, sched_ext and OnePlus HMBird II are
  retained. A task actively scheduled by sched_ext may bypass the fair path.

## Device verification

After boot, check the release, KernelSU, NoMount VFS mappings, the Binder devices
and the kernel log. Verify that `/sys/kernel/mm/memcomp/compressor` reports
`zstd`. The three fields in `/sys/kernel/mm/memcomp/stat` report logical bytes
stored, compressed bytes and pool size in bytes. Recheck under memory pressure.
Review `/proc/swaps` and `/sys/block` for unexpected swap devices. The stock UI
may still expect ZRAM. Check `/proc/sys/kernel/sched_bore` and
`/sys/kernel/sched_ext/state` separately. Test screen-off notifications,
unfreezing apps, calls, camera, Wi-Fi, cellular, haptics and charging before
comparing frame times, app retention, temperature or battery drain.

Keep a known-good boot backup and baseline AK3 locally. The installer skips
automatic stock boot backup on an existing 6.18 kernel. Install matching
optional packages only after booting the intended release. Restore any Mode B
gauge changes before switching kernels. A1 uses software thresholds only.
