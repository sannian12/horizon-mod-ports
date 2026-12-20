# Horizon 模组移植仓库

把 Java 版 Minecraft 模组移植到 **Horizon**（用 Rust 重写的 Minecraft Java 26.3 非官方实现）的工作仓库。目标是让每个移植模组都能由 Rust 工具链直接构建出可安装的 `.hmod` 成品。

## 先说清楚：能移植什么

- Horizon 没有 JVM，**Fabric / Forge / NeoForge 的 `.jar` 不能直接运行**。
- 能从 Java 模组带过来的主要是**数据和资源**：方块、物品、配方、战利品表、标签、模型、贴图、结构等。
- 有行为的代码必须用 Horizon 的 Rust API（`mod_api` / `horizon-mod-api`）重写；Mixin 依赖尤其不能直接照搬。
- Horizon 现在统一用 **`.hmod`**（一个 zip 包）。旧的 `.hnmod` 格式已不被当前启动器加载。
- 代码模组有两条路线：
  - **WASM（本仓库默认）**：`cargo horizon-mod build --wasm` 直接产出 `.hmod`，沙箱运行，适合大多数逻辑移植。
  - **Native**：`.hmod` 里放 Rust 源码，由玩家启动器在本机编译，非沙箱、能力最全；构建用 `cargo horizon-mod build`，玩家侧用 `horizon-launcher native-build . --instance "<实例名>" --trust-native-code`。

## 环境准备

需要 Rust **1.95 或更新版本**，然后安装 Horizon 的模组工具：

```powershell
.\scripts\setup.ps1
```

它等价于：

```powershell
cargo install --locked --git https://github.com/horizon-rust/horizon cargo-horizon-mod
```

## 快速开始

```powershell
# 1. 新建一个移植项目（默认 WASM，可直接 cargo 构建出 .hmod）
.\scripts\new-port.ps1 -Id jei -Name "JEI Port"

# 如果你要固定到某个 26.3 对应的 Horizon SDK 构建：
.\scripts\new-port.ps1 -Id jei -Name "JEI Port" -Horizon <sdk-commit>

# 2. 写代码：把 Java 模组的数据/资源放进 assets/ 和 data/，逻辑写进 src/lib.rs
#    参考 PORTING.md

# 3. 一键构建所有模组，成品复制到 dist/
.\scripts\build-all.ps1
```

`<sdk-commit>` 来自 Horizon Releases 中类似 `sdk-c666da0ce8ba97d5542e9d321d40f9df10455e29` 的 tag，取 `sdk-` 后面的 40 位十六进制字符串。不传则使用当前 Nightly；如果你玩的是 26.3，请固定到与你客户端匹配的构建。

## 目录结构

```text
horizon-mod-ports/
├── README.md             本说明
├── PORTING.md            Java 模组移植清单与注意事项
├── scripts/
│   ├── setup.ps1         检查 Rust 并安装 cargo-horizon-mod
│   ├── new-port.ps1      新建一个移植项目
│   └── build-all.ps1     构建 mods/ 下所有模组并产出 dist/*.hmod
├── mods/
│   └── <mod-id>/
│       ├── horizon-mod.toml
│       ├── Cargo.toml
│       ├── src/lib.rs
│       ├── assets/
│       ├── data/
│       ├── PORT-NOTES.md 记录源模组、许可证与移植状态
│       └── .horizon/     工具下载的 SDK，不提交
└── dist/                 构建产物 .hmod，不提交
```

## 安装到游戏

1. 内容模组和 WASM 模组：把 `.hmod` 放到游戏目录的 `horizon-mods/`（与 `options.txt` 同级）。
2. Native 模组：放到 `horizon-native-mods/`。
3. 在 `horizon-mods.txt` 加一行 `mod.<id>:true` 启用（从启动器 Mods 页安装的会自动启用）。
4. 重启游戏，在 Mods 界面查看是否加载成功。

## 参考

- Horizon 模组文档：https://playhorizon.dev/docs/make-a-mod
- 模组格式：https://playhorizon.dev/docs/mod-manifest
- API 参考：在 Horizon 源码里 `cargo doc -p horizon-mod-api --no-deps --open`
- Horizon 仓库：https://github.com/horizon-rust/horizon

## 许可提醒

只提交你有权发布的代码、数据与资源。不要提交从 Minecraft 本体提取的受保护素材；移植第三方模组时遵守原模组许可证并注明来源与作者。
