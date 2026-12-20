# Java 模组移植清单

## 1. 先分类，再动手

拿到一个 Java 模组（Fabric / Forge / NeoForge）后，先判断它属于哪一类：

| 类型 | 典型例子 | Horizon 上的做法 |
| --- | --- | --- |
| 纯内容 | 材质包、纯方块/物品/配方包 | 数据与资源基本可直接搬进 `assets/` 和 `data/`，做成 content mod |
| 内容 + 轻量逻辑 | 小工具、提示类模组 | 数据照搬；行为用 `mod_api` 的 hook 重写，做成 WASM mod |
| 重逻辑 / Mixin / 自有机器与实体 | 大型科技模组、JEI、WorldEdit 等 | 需要逐功能重写；很多东西当前 API 没有对应物，先查 API 再决定是否开工 |
| 纯性能 / 库 | Sodium、Lithium、库 mod | 没有可移植内容，通常直接放弃 |

启动器 Mods 页对 Java 模组的判定也是这个思路：**Works**（纯内容）、**Partly**（内容能过来，代码不行）、**Doesn't run**（全是代码）。

## 2. 数据与资源搬运

1. 下载 Java 模组 `.jar`，用解压工具打开。
2. 把 `assets/<namespace>/` 和 `data/<namespace>/` 中 Horizon 能读的部分复制到移植项目的同名目录。
3. 修改命名空间：Horizon 的命名空间来自 `horizon-mod.toml` 里的 `id`，资源路径要对应。
4. 检查清单字段：`api = "0.2"`、`side`、`capabilities = ["registries"]`。
5. 方块没有原模组自定义行为时，会取最接近的原版方块形状、硬度和声音，手感可能与 Java 版不同。

## 3. 行为重写

Horizon 的 Rust API 以 `Hooks` 为核心：一个方法对应游戏里的一个时刻，只实现你需要的 hook。

```rust
use mod_api::{self, Hooks, PlayerLoggedInEvent, ServerHost, Text};

#[derive(Default)]
struct Mod;

#[mod_api::horizon_mod]
impl Hooks for Mod {
    fn player_logged_in(&self, host: &mut dyn ServerHost, event: &mut PlayerLoggedInEvent<'_>) {
        let line = format!("mod says hello, {}!", event.name);
        if let Some(player) = host.player(event.player) {
            let _ = player.tell(host, Text::literal(line));
        }
    }
}
```

常见概念对照：

- NeoForge 的事件 → `Hooks` 的同名方法（例如 `PlayerLoggedInEvent` → `player_logged_in`）。
- 注册方块/物品 → `capabilities = ["registries"]` + `data/` / `assets/` 描述。
- 自定义方块/实体行为 → `BlockPart` / `ItemPart` / `EntityPart` 等 Part trait。
- Mixin 改原版代码 → Native 模组的 `[[native.mixin]]` 原生路线；WASM 做不到，也不是所有场景都开放。
- 跨客户端/服务端 → 用 `side = "both"`、`"client"` 或 `"server"`；host 按侧分别是 `ClientHost` / `ServerHost`。

如果需要的 hook 或 API 不存在，去 Horizon 仓库开 issue，标题以 `mod API:` 开头。

## 4. 选择 WASM 还是 Native

| | WASM | Native |
| --- | --- | --- |
| 构建 | `cargo horizon-mod build --wasm` | `cargo horizon-mod build` 打包，启动器编译 |
| 产物 | `target/horizon-mod/<id>.hmod` | `target/horizon-mod/<id>.hmod`（含源码） |
| 沙箱 | 有，时间与内存受限 | 无，拥有用户权限 |
| 适合 | 大多数逻辑移植，发布简单 | 需要原生路线、Mixin、完整 API |
| 玩家侧 | 直接安装 `.hmod` | 启动器编译，需玩家信任源码 |

本仓库默认 WASM，因为它能直接产出成品 `.hmod`。只有确实需要原生能力时才改成 Native。

## 5. 固定版本

- 不传 `-Horizon`：工具固定到当前 Nightly，API 可能比 26.3 新。
- 传 `-Horizon <commit>`：固定到指定 SDK 构建。commit 来自 Horizon Releases 的 `sdk-<40位hex>` tag。
- 克隆后第一次构建前运行 `cargo horizon-mod check` 或 `build`，工具会把 SDK 下载到 `.horizon/sdk/`；该目录不要提交。
- 升级用 `cargo horizon-mod update`。

## 6. 测试与发布

1. `cargo horizon-mod check` 检查清单与包结构。
2. `cargo horizon-mod build --wasm` 构建 `.hmod`。
3. 把 `.hmod` 放进游戏目录的 `horizon-mods/`，在 `horizon-mods.txt` 写 `mod.<id>:true`，重启游戏。
4. 在标题画面或 `Options > Mods` 查看加载状态；失败原因会红字显示。
5. 稳定后再发布到 Horizon registry，并在 `PORT-NOTES.md` 记录源模组、许可证、作者和移植进度。

## 7. 提醒

- 不要因为一个 Java 模组“名气大”就默认能移植；性能类和重 Mixin 类通常没有可移植内容。
- 只搬运你有权分发的资源；保留原作者署名和许可证。
- 联机时，两端都运行的模组必须版本一致，否则游戏会列出缺失或不同的模组。
