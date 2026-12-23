# bushi.love · OnePlus 13 Linux 6.18

[![检查](https://github.com/UserCrazyLove/op13_kernel_6.18/actions/workflows/check.yml/badge.svg?branch=main)](https://github.com/UserCrazyLove/op13_kernel_6.18/actions/workflows/check.yml)
[![手动构建](https://img.shields.io/badge/GitHub_Actions-构建_AK3-2088FF?logo=githubactions&logoColor=white)](https://github.com/UserCrazyLove/op13_kernel_6.18/actions/workflows/build.yml)
[![上游](https://img.shields.io/badge/palazik-test--97-555)](https://github.com/palazik/op13_kernel_6.18/tree/0866296accea2ccad3e0bd71e4a934b30d217932)

由 [UserCrazyLove](https://github.com/UserCrazyLove) 维护的一加 13（SM8750）个人下游内核，基于 [palazik/op13_kernel_6.18](https://github.com/palazik/op13_kernel_6.18) 的 **test-97**。采用 Android 17 ACK 6.18.68，主要交付 AnyKernel3（AK3）刷机包。

**真机测试通过**　国行一加 13，ColorOS `PJZ_110.17.0.1.202[CN01]`。手机型号为 `PJZ110`，系统属性 `ro.build.display.id` 返回 `PJZ110_17.0.1.202(CN01)`。

基准版和 EXP1 均已在上述设备开机。其他机型、地区和固件版本未经本仓库验证。长期稳定性、续航和帧时间仍需对照测试。

## 选择版本

| 项目 | `baseline` 基准版 | `exp1` 实验版（Actions 默认） |
| --- | --- | --- |
| 内核版本 | `6.18.68-bushi.love` | `6.18.68-bushi.love-exp1` |
| 内存压缩 | 一加 HybridSwap / ZRAM + LZ4 | Memcomp + Zstd，内置 zsmalloc，关闭 ZRAM 和 ZSWAP |
| Binder | C Binder | Rust Binder + 同步 VIP 队列，保留 Rust 溢出检查 |
| 公平调度 | EEVDF | EEVDF + BORE 6.6.1 |
| 日志 | 上游策略 | 精简振动调试、Binder EAGAIN 和 smcinvoke 重复告警 |

两个版本均内置官方 KernelSU、NoMount 协议 23，保留 WALT、Sched Assist、Frame Boost、HMBird II 内核驱动和原厂充电驱动。NoMount 固定在 [6849f00](https://github.com/maxsteeel/nomount/commit/6849f00a342b80338fb4398765f75f014dbcd557)，已验证 Hybrid-Mount v6.2.6 可使用其 VFS 接口。使用 Hybrid-Mount 时无需再安装另一个 NoMount 元模块。

EXP1 改动和补丁来源见 [技术说明](perf/exp1/README.md)。需要对照或回退时选 `baseline`。两个版本必须分别编译驱动和配套模块。

## 从 GitHub Actions 获取刷机包

1. 打开 [Build bushi.love](https://github.com/UserCrazyLove/op13_kernel_6.18/actions/workflows/build.yml)，选择 **Run workflow** 和 `main`。自行 Fork 后在自己的仓库启用 Actions 并运行。
2. 选择 `exp1` 或 `baseline`。`companions` 默认勾选，会额外构建两个独立模块。只需要内核时可以取消勾选。
3. 构建成功后，在该次运行的 **Artifacts** 中下载 `OP13-bushi.love-…`，先解压外层归档。构建产物保留 14 天。
4. 在解压目录执行 `sha256sum -c SHA256SUMS`，核对文件完整性。每次构建都附带源码提交号和依赖版本。

| 解压后的文件 | 用途 |
| --- | --- |
| `AnyKernel3-OP13-<内核版本>.zip` | 内核主包，刷入这一份 ZIP |
| `optional/cvchg-*.zip` | 可选恒压充电模块，在 KernelSU 中安装 |
| `optional/uvctl-*.zip` | 可选电池解容模块，在 KernelSU 中安装 |
| `build.txt`、`pins.lock`、`SHA256SUMS` | 构建版本、源码依赖和文件校验值 |

推送到 `main` 或提交 PR 会触发 [轻量检查](.github/workflows/check.yml)。完整内核编译需要手动触发，不自动发布 GitHub Release。

## 安装与回退

> [!WARNING]
> 仅适用于已解锁 Bootloader 的一加 13。刷机有无法开机、数据丢失和降低设备安全性的风险。请先备份重要数据，保留当前槽位可用的 `boot`、对应固件和恢复工具。**从已有 6.18 内核升级时，AK3 会跳过原厂 boot 自动备份。**

- 使用支持 AnyKernel3 的刷入工具安装主包。外层 Actions 归档不能直接刷入。安装脚本只更新当前槽位的 `boot`，沿用设备启动镜像的头部和安全补丁级别，保留 `init_boot`。
- 从其他 Root 方案或 KernelSU LKM 迁移前，核对现有 `init_boot` 和模块兼容性，避免重复加载。先验证开机、Root、网络、相机和后台通知，再安装附加模块。
- 如有持续重启或功能异常，使用已备份的匹配镜像或已验证的基准版 AK3 回退。上游记录过直接刷入带不同安全补丁级别的完整 boot 镜像后回退异常，详见 [上游已知问题](https://github.com/palazik/op13_kernel_6.18/blob/0866296accea2ccad3e0bd71e4a934b30d217932/README.md#known-issues)。

### 两个可选 KernelSU 模块

主包保留原厂充电行为，不集成综合 Addon、温控脚本或电池控制策略。两个模块可分别安装，均使用固定上游版本和本次内核重新编译、签名的 KO。请选用**同一次构建**的模块。换内核后旧模块可能因版本保护暂停工作。

- [cvchg v2.2.0](https://github.com/aapplle/op13-cvchg/tree/v2.2.0) 沿用上游主控和充电配置，会调整充电温区及相关限制。注意充电温升，避免叠加其他充电控制工具。
- [uvctl v13.0.0](https://github.com/aapplle/op13-battery-unlock/tree/v13.0.0) 首次安装启用 A1，单芯软件关机阈值为 **2800 mV**，保留原有电量显示和系统超级省电策略。覆盖安装保留已有设置。降低截止电压会增加深放风险，避免刻意放空。使用过 B 模式时，先在电量充足且原内核可用的情况下恢复原厂参数并确认成功，再卸载或更换内核。

### 蜂鸟调度与 ColorOS

实测固件包含 `oplusHmbirdBpfManager`，但缺少 `libhmbirdm.so`。内核侧驱动已加载，`sched_ext` 未启用，两个 CPU 簇均使用 `walt` 调频。此时管理服务可能每 5 秒重启一次。可用以下只读命令检查。

```sh
adb shell getprop init.svc.oplusHmbirdBpfManager
adb shell cat /sys/kernel/sched_ext/state
adb shell cat /sys/kernel/sched_ext/enable_seq
```

确认服务反复重启且系统日志提示插件缺失后，可选用 [KernelSU 开机脚本](tools/bushi-hmbird-guard.sh)。将其放入 `/data/adb/service.d/` 并设置为 root 所有、权限 `0700`。脚本仅在 PJZ110 的 6.18 系统中、两个插件路径都缺失且 `sched_ext` 关闭时，使用 ColorOS 开关停止管理服务。移除脚本并重启即可恢复系统默认行为。AK3 和两个可选模块都不会自动安装此脚本。

## 本地构建与上游维护

仓库存放移植脚本、补丁和配置，源码树由 [fetch.sh](scripts/fetch.sh) 获取。请在 Linux 或 WSL2 的 Linux 文件系统内使用干净的检出目录。准备 LLVM 22、Rust 1.91.1（含 rust-src 和 rustfmt）、bindgen 0.72.1、pahole 1.30 或 1.31、kmod、ccache、Zstd 等依赖。x86_64 需启用 qemu-aarch64 binfmt，安装步骤见 [构建工作流](.github/workflows/build.yml)。

```bash
git clone https://github.com/UserCrazyLove/op13_kernel_6.18.git
cd op13_kernel_6.18
bash scripts/check_sources.sh
export LIBCLANG_PATH=/usr/lib/llvm-22/lib
JOBS=10 bash scripts/build_downstream.sh exp1 true
```

首个参数为 `exp1` 或 `baseline`，第二个参数为是否构建配套模块。可按机器资源调整 `JOBS`。输出在 `out/packages/<版本选项>/`。切换版本时使用新目录，避免补丁重复应用、混用驱动和签名密钥。

- [源码锁文件](configs/sources.lock) 记录本次测试使用的 14 项源码依赖。常规构建按提交号拉取。维护者可在独立干净目录中运行 `OP13_REFRESH_PINS=1 bash scripts/fetch.sh`，审查生成的 `src/pins.lock` 与锁文件的差异后再更新。内核和 NoMount 的固定提交仍需单独审查。
- 下游以 `main` 为主分支。跟进 [palazik/main](https://github.com/palazik/op13_kernel_6.18/tree/main) 时先在开发分支合并和验证，避免直接重置下游分支。构建脚本会检查一加 15 备用驱动清单、内嵌配置、驱动包、模块符号版本、AVB 测试签名和两种模拟刷入场景。离线检查不能替代真机测试。

## 来源与许可

感谢 [palazik](https://github.com/palazik/op13_kernel_6.18) 的一加 13 移植与构建框架、[JiaqiLi404](https://github.com/JiaqiLi404/android_kernel_618_for_sm8550) 的 SM8550 参考移植、[OnePlusOSS](https://github.com/OnePlusOSS) 和 [Android Common Kernel](https://android.googlesource.com/kernel/common) 提供的源码。

感谢 [JlANBA / Shaosu](https://github.com/JlANBA/op13_kernel_6.18) 的驱动适配、[HMBird II](https://github.com/JlANBA/op13_hmbird_II_6.18) 和 AK3 相关工作，[walunt236](https://github.com/walunt236/op13_kernel_6.18) 的性能优化、Memcomp 及 Rust Binder 补丁，以及 [Masahito Suzuki](https://github.com/firelzrd) 和 [CachyOS](https://github.com/CachyOS/kernel-patches) 的 BORE 调度补丁。

其他组件包括 [KernelSU](https://github.com/tiann/KernelSU)、[NoMount](https://github.com/maxsteeel/nomount)、[AnyKernel3](https://github.com/osm0sis/AnyKernel3)、[fgetpriority](https://github.com/aerath-stuff/fgetpriority) 和 [aapplle](https://github.com/aapplle) 的可选充电与电池模块。更多历史贡献见 [上游致谢](https://github.com/palazik/op13_kernel_6.18/blob/0866296accea2ccad3e0bd71e4a934b30d217932/README.md#credits)。

本项目遵循 [GPL-2.0](LICENSE)。第三方组件遵循各自的许可证，原始版权和补丁署名归相应作者所有。
