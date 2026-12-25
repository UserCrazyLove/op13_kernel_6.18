# bushi.love · OnePlus 13 Linux 6.18

[![检查](https://github.com/UserCrazyLove/op13_kernel_6.18/actions/workflows/check.yml/badge.svg?branch=main)](https://github.com/UserCrazyLove/op13_kernel_6.18/actions/workflows/check.yml)
[![手动构建](https://img.shields.io/badge/GitHub_Actions-构建_AK3-2088FF?logo=githubactions&logoColor=white)](https://github.com/UserCrazyLove/op13_kernel_6.18/actions/workflows/build.yml)
[![上游](https://img.shields.io/badge/palazik-dev_ca15976-555)](https://github.com/palazik/op13_kernel_6.18/tree/ca1597614bcd0a1fcd0196e5bcc1ac78eacc335b)

由 [UserCrazyLove](https://github.com/UserCrazyLove) 维护的一加 13（SM8750）个人下游内核。基于 [palazik test-97](https://github.com/palazik/op13_kernel_6.18/tree/0866296accea2ccad3e0bd71e4a934b30d217932)，EXP2 跟进 [dev 至 ca159761](https://github.com/palazik/op13_kernel_6.18/compare/0866296accea2ccad3e0bd71e4a934b30d217932...ca1597614bcd0a1fcd0196e5bcc1ac78eacc335b) 的内核改动。

## 下载与选版

只刷内核时下载对应 Release 的 `AnyKernel3-OP13-*.zip`。电池模块按需安装，请选用同一次构建的附件。将所需 ZIP 和 `SHA256SUMS` 放在同一目录，执行 `sha256sum -c --ignore-missing SHA256SUMS`，确认每个已下载的 ZIP 都显示 OK。

| 下载 | 内核版本 | 主要区别 |
| --- | --- | --- |
| [基准版 · Latest](https://github.com/UserCrazyLove/op13_kernel_6.18/releases/tag/v6.18.68-bushi.love) | `6.18.68-bushi.love` | HybridSwap / ZRAM + LZ4、C Binder、EEVDF |
| [EXP3 · 预发布](https://github.com/UserCrazyLove/op13_kernel_6.18/releases/tag/v6.18.70-bushi.love-exp3) | `6.18.70-bushi.love-exp3` | BORE 7.0.6、Binder 线程锁与分配器、Memcomp 缺页、F2FS、PTShare、NoMount 24，可选合并电池模块 |
| [EXP2 · 预发布](https://github.com/UserCrazyLove/op13_kernel_6.18/releases/tag/v6.18.70-bushi.love-exp2) | `6.18.70-bushi.love-exp2` | 保留 EXP1 性能配置，更新电源管理和内存回收，加入蜂鸟服务保护脚本 |
| [EXP1 · 预发布](https://github.com/UserCrazyLove/op13_kernel_6.18/releases/tag/v6.18.68-bushi.love-exp1) | `6.18.68-bushi.love-exp1` | Memcomp + Zstd、Rust Binder + 同步 VIP、BORE 6.6.1、日志精简 |

各版内置官方 KernelSU，保留 WALT、Sched Assist、Frame Boost、HMBird II 内核驱动和原厂充电驱动。实验版保留 Rust 溢出检查，关闭 ZRAM 和 ZSWAP。

### EXP3 升级前必读

- **使用 Hybrid-Mount 的 VFS 挂载时**，先在旧内核上更新至 [Hybrid-Mount 6.3.0](https://github.com/Hybrid-Mount/meta-hybrid_mount/releases/tag/v6.3.0) 或兼容协议 24 的版本，重启确认挂载正常，再刷 EXP3。6.3.0 同时支持旧版的协议 23 和 EXP3 的 [NoMount 协议 24](https://github.com/maxsteeel/nomount/commit/cd1cc931bafe07aafa42a5836fcaef0175a9d05a)。6.2.6 的 VFS 规则无法在 EXP3 生效。未使用此功能可跳过。
- BORE 升至 7.0.6，任务结构布局有变化。请勿混用 EXP2 的驱动。Rust Binder 拆分线程锁并缓存分配器节点，保留同步 VIP 和 HANS 保护。Memcomp 在 VMA 锁下处理缺页，保留 Zstd、去重和二次压缩。F2FS 对符合条件的文件批量读取，PTShare 对符合条件的只读映射自动启用。详见[补丁来源和检查项](perf/exp1/README.md)。
- 为避免可选探针依赖特定编译偏移，移除 `oplus_btuart_ux.ko`，保留基础蓝牙和 UART 驱动。蜂鸟保护脚本见[下文](#蜂鸟调度与-coloros)。
- 国行 PJZ110、ColorOS `PJZ110_17.0.1.202(CN01)` 已开机并核对内核版本。镜像包含 663 个模块，35,725 项版本化导入检查通过。合并电池模块仅完成离线安装和配置迁移测试。快充、续航、性能及长期稳定性仍待验证。

### EXP2 的变化与验证范围

- 更新至 [Android 17 ACK 6.18.70](https://android.googlesource.com/kernel/common/+/8591b9b10dc02509971fa67932853ada7342e29a)，兼容公开版 Rust 1.91.1。为 `madvise` 增加按内存区域加锁的路径，修正 MGLRU 批量处理大页时重复统计的问题。
- 使用 `fw_devlink=on`，允许高通 GDSC 在空闲时关闭不必常开的电源域。针对[上游待机耗电问题](https://github.com/palazik/op13_kernel_6.18/issues/5)，实际深度休眠和续航收益仍待对照测试。
- **EXP2 的 AK3 可能在 Android 下安装一份开机脚本**，用于缺少插件时停止反复退出的管理服务。安装条件、已有脚本的处理及移除方法见[蜂鸟调度与 ColorOS](#蜂鸟调度与-coloros)。

**真机初验**　国行一加 13，ColorOS `PJZ_110.17.0.1.202[CN01]`。手机型号为 `PJZ110`，系统属性 `ro.build.display.id` 返回 `PJZ110_17.0.1.202(CN01)`。基准版、EXP1 和 EXP2 均已开机。EXP2 已核对启动分区中的内核、Root、SELinux Enforcing、Hybrid-Mount、Honk eBPF、cvchg 探针和 uvctl A1 关机投票。其他设备和固件、持续快充、长期稳定性和帧时间未经验证。

## 从 GitHub Actions 获取刷机包

1. 打开 [Build bushi.love](https://github.com/UserCrazyLove/op13_kernel_6.18/actions/workflows/build.yml)，选择 **Run workflow** 和 `main`。自行 Fork 后在自己的仓库启用 Actions 并运行。
2. 选择 `exp3`（默认）、`exp2`、`exp1` 或 `baseline`。EXP2 固定检出 [520f535](https://github.com/UserCrazyLove/op13_kernel_6.18/commit/520f5358653ae35372eb1702bcfa9d8bf3ad0968)，后两个选项固定检出 [6.18.68 发布提交](https://github.com/UserCrazyLove/op13_kernel_6.18/commit/eba608655e84b32b7101e1d6e58bbc143923b827)。`companions` 默认勾选，会额外构建两个独立模块，EXP3 还会生成合并包。只需要内核时可以取消勾选。
3. 构建成功后，在该次运行的 **Artifacts** 中下载 `OP13-bushi.love-…`，先解压外层归档。构建产物保留 14 天。
4. 在解压目录执行 `sha256sum -c SHA256SUMS`，核对文件完整性。每次构建都附带源码提交号和依赖版本。

| 解压后的文件 | 用途 |
| --- | --- |
| `AnyKernel3-OP13-<内核版本>.zip` | 内核主包，刷入这一份 ZIP |
| `combined/bushi_power-*.zip` | 仅 EXP3，包含以下两项功能，与独立包互斥 |
| `optional/cvchg-*.zip` | 可选恒压充电模块，在 KernelSU 中安装 |
| `optional/uvctl-*.zip` | 可选电池解容模块，在 KernelSU 中安装 |
| `build.txt`、`pins.lock`、`SHA256SUMS` | 构建版本、源码依赖和文件校验值 |

推送到 `main` 或提交 PR 会触发 [轻量检查](.github/workflows/check.yml)。完整内核编译需要手动触发，不自动发布 GitHub Release。

## 安装与回退

> [!WARNING]
> 仅适用于已解锁 Bootloader 的一加 13。刷机有无法开机、数据丢失和降低设备安全性的风险。请先备份重要数据，保留当前槽位可用的 `boot`、对应固件和恢复工具。**从已有 6.18 内核升级时，AK3 会跳过原厂 boot 自动备份。**

- 使用支持 AnyKernel3 的刷入工具安装主包。外层 Actions 归档不能直接刷入。AK3 更新当前槽位的 `boot`，沿用设备启动镜像的头部和安全补丁级别，保留 `init_boot`。
- 从其他 Root 方案或 KernelSU LKM 迁移前，核对现有 `init_boot` 和模块兼容性，避免重复加载。先验证开机、Root、网络、相机和后台通知，再安装附加模块。
- 如有持续重启或功能异常，使用已备份的匹配镜像或已验证的基准版 AK3 回退。上游记录过直接刷入带不同安全补丁级别的完整 boot 镜像后回退异常，详见 [上游已知问题](https://github.com/palazik/op13_kernel_6.18/blob/0866296accea2ccad3e0bd71e4a934b30d217932/README.md#known-issues)。

### 可选电池模块

主包保留原厂充电行为，不集成综合 Addon、温控脚本或电池控制策略。两个模块可分别安装，均使用固定上游版本和本次内核重新编译、签名的 KO。请选用**同一次构建**的模块。换内核后旧模块可能因版本保护暂停工作。

- **EXP3 合并版 `bushi_power`** 在一个 KernelSU WebUI 中切换两项功能，首次安装默认启用两项。只需要一项时请选择对应独立包。合并版与独立版互斥。
- **由独立版迁移** 时，先完成待生效的更新。用过 B 模式时先恢复原厂、确认 `HW_DIRTY=0` 并切回 A1。进入 EXP3 后保留旧模块，先安装合并版。确认设置迁移成功后，在 KernelSU 将旧独立模块标记卸载，再统一重启。若安装失败，保留旧模块。旧模块仍启用时，合并版暂停启动。切回独立版前请记录设置，恢复原厂并卸载合并版，重启后安装匹配的独立包。配置不会自动反向迁移。
- EXP3 使用 [cvchg v2.4.1](https://github.com/aapplle/op13-cvchg/tree/v2.4.1)，旧版使用 v2.2.0。EXP3 的 SVOOC 可选 `adjust_curr` 特征未匹配，沿用上游 `current_expect` 回退逻辑。注意充电温升，避免叠加其他充电控制工具。
- [uvctl v13.0.0](https://github.com/aapplle/op13-battery-unlock/tree/v13.0.0) 首次安装启用 A1，单芯软件关机阈值为 **2800 mV**，保留原有电量显示和系统超级省电策略。覆盖安装保留已有设置。降低截止电压会增加深放风险，避免刻意放空。使用过 B 模式时，先在电量充足且原内核可用的情况下恢复原厂参数并确认成功，再卸载或更换内核。

### 蜂鸟调度与 ColorOS

实测固件包含 `oplusHmbirdBpfManager`，但缺少 `libhmbirdm.so`。内核侧驱动已加载，`sched_ext` 未启用，两个 CPU 簇均使用 `walt` 调频。此时管理服务可能每 5 秒重启一次。可用以下只读命令检查。

```sh
adb shell getprop init.svc.oplusHmbirdBpfManager
adb shell cat /sys/kernel/sched_ext/state
adb shell cat /sys/kernel/sched_ext/enable_seq
```

EXP2 和 EXP3 均不主动启用 HMBird II。在已启动的 PJZ110 系统内刷入时，[安装逻辑](tools/install-hmbird-guard.sh) 检查 KernelSU、`service.d`、原厂服务配置和两个插件路径。若插件均缺失且条件满足，会创建 `/data/adb/service.d/bushi-hmbird-guard.sh`，属主为 root，权限为 `0700`。Recovery 刷入可能跳过。已有同名文件会原样保留，包括此前手动安装、适用于多个 6.18 版本的脚本。

[当前脚本](tools/bushi-hmbird-guard.sh) 只匹配 EXP3。若已有 EXP2 专用脚本，它会保留，但在 EXP3 上不会生效。开机时若管理开关为 1、`sched_ext` 为 `disabled` 且仍缺少两个插件，脚本将 `sys.oplus.hmbird.manager.enable` 设为 0。EXP2 实测机保留了旧版同名脚本，重启后管理服务为 `stopped`，`enable_seq` 为 0。新脚本首次安装和各项条件已通过离线模拟。需要恢复系统默认行为时，核对文件归属，移除该脚本并重启。基准版、EXP1 和可选电池模块均不安装此脚本。

## 本地构建与上游维护

仓库存放移植脚本、补丁和配置，源码树由 [fetch.sh](scripts/fetch.sh) 获取。请在 Linux 或 WSL2 的 Linux 文件系统内使用干净的检出目录。准备 LLVM 22、Rust 1.91.1（含 rust-src 和 rustfmt）、bindgen 0.72.1、pahole 1.30 或 1.31、kmod、ccache、Zstd 等依赖。x86_64 需启用 qemu-aarch64 binfmt，安装步骤见 [构建工作流](.github/workflows/build.yml)。

```bash
git clone https://github.com/UserCrazyLove/op13_kernel_6.18.git
cd op13_kernel_6.18
bash scripts/check_sources.sh
export LIBCLANG_PATH=/usr/lib/llvm-22/lib
JOBS=6 bash scripts/build_downstream.sh exp3 true
```

`main` 默认构建 `exp3`，第二个参数控制是否构建配套模块。重建 EXP2 时先检出 `v6.18.70-bushi.love-exp2`，再用 `exp2` 作为首个参数。本地重建已发布的 6.18.68 时，请在干净目录先检出对应标签 `v6.18.68-bushi.love` 或 `v6.18.68-bushi.love-exp1`，再用 `baseline` 或 `exp1` 作为首个参数。直接在 `main` 使用 `baseline` 会构建未经真机验证的 6.18.70 对照版。可按机器资源调整 `JOBS`。输出在 `out/packages/<版本选项>/`。切换版本时使用新目录，避免补丁重复应用、混用驱动和签名密钥。

- [源码锁文件](configs/sources.lock) 记录本次测试使用的 14 项源码依赖。常规构建按提交号拉取。维护者可在独立干净目录中运行 `OP13_REFRESH_PINS=1 bash scripts/fetch.sh`，审查生成的 `src/pins.lock` 与锁文件的差异后再更新。内核和 NoMount 的固定提交仍需单独审查。
- 下游以 `main` 为主分支。跟进 [palazik/main](https://github.com/palazik/op13_kernel_6.18/tree/main) 时先在开发分支合并和验证，避免直接重置下游分支。构建脚本会检查一加 15 备用驱动清单、内嵌配置、驱动包、模块符号版本、AVB 测试签名和两种模拟刷入场景。离线检查不能替代真机测试。

## 来源与许可

感谢 [palazik](https://github.com/palazik/op13_kernel_6.18) 的一加 13 移植与构建框架、[JiaqiLi404](https://github.com/JiaqiLi404/android_kernel_618_for_sm8550) 的 SM8550 参考移植、[OnePlusOSS](https://github.com/OnePlusOSS) 和 [Android Common Kernel](https://android.googlesource.com/kernel/common) 提供的源码。

感谢 [JlANBA / Shaosu](https://github.com/JlANBA/op13_kernel_6.18) 的驱动适配、[HMBird II](https://github.com/JlANBA/op13_hmbird_II_6.18) 和 AK3 相关工作，[walunt236](https://github.com/walunt236/op13_kernel_6.18) 的性能优化、Memcomp 及 Rust Binder 补丁，以及 [Masahito Suzuki](https://github.com/firelzrd) 和 [CachyOS](https://github.com/CachyOS/kernel-patches) 的 BORE 调度补丁。

其他组件包括 [KernelSU](https://github.com/tiann/KernelSU)、[NoMount](https://github.com/maxsteeel/nomount)、[AnyKernel3](https://github.com/osm0sis/AnyKernel3)、[fgetpriority](https://github.com/aerath-stuff/fgetpriority) 和 [aapplle](https://github.com/aapplle) 的可选充电与电池模块。更多历史贡献见 [上游致谢](https://github.com/palazik/op13_kernel_6.18/blob/0866296accea2ccad3e0bd71e4a934b30d217932/README.md#credits)。

本项目遵循 [GPL-2.0](LICENSE)。第三方组件遵循各自的许可证，原始版权和补丁署名归相应作者所有。
