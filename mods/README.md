每个子目录是一个独立模组移植项目，目录名与 `horizon-mod.toml` 里的 `id` 一致。

新建项目：

```powershell
.\scripts\new-port.ps1 -Id my_mod -Name "My Mod" -Template wasm
```

项目由官方 `cargo horizon-mod` 生成，因此 `Cargo.toml`、`src/lib.rs` 和清单格式都与当前 Horizon SDK 对齐。`.horizon/` 是工具下载的 SDK，不要提交。
