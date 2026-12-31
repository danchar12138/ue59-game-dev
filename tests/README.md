# 工程回归与复现

用一个入口复跑整套工程测试。运行需要 UE 5.9、编译环境、GPU 和足够的空闲磁盘。仅验预检、更新及脚本时加 `-Quick`。

```powershell
./tests/suite.ps1 -Work (Join-Path $env:TEMP ([guid]::NewGuid().ToString())) -Expected (./scripts/version.ps1).Installed
```

入口在子进程逐项检查退出码与完成标记，按执行顺序写入 `events.jsonl`，最终 `report.json` 保留首败和每步日志位置。只有对应模式的 `SUITE_OK` 和零退出码同时出现才算通过。运行中断视作未完成。`-Root` 可指定已冻结的外部版本副本，`-Expected` 对应其版本。自测故障注入仅对当前入口所在副本运行。外部快照不应包含游戏、留出题或用户数据。工程测试只覆盖列出的能力，另行评估设计和玩家体验。

在仓库根目录使用空闲的外部路径。各测试用新目录，防止旧构建掩盖失败。普通用户可以直接让代理执行。

```powershell
$lab = Join-Path $env:TEMP ([guid]::NewGuid().ToString())
./tests/version.ps1 (./scripts/version.ps1).Installed
./tests/context.ps1
./tests/milestones.ps1
./tests/trace.ps1
./tests/cues.ps1 -Work "$lab/cues"
./tests/bind.ps1 -Work "$lab/bind"
./tests/materials.ps1 -Work "$lab/materials"
./tests/delivery.ps1 -Work "$lab/delivery"
./tests/benchmark.ps1 -Work "$lab/benchmark"
./tests/update.ps1 -Work "$lab/update"
./tests/preflight.ps1 -Work "$lab/preflight"
./tests/negative.ps1 -Work "$lab/negative"
./tests/run.ps1 -Work "$lab/scene" -Package
./tests/review.ps1 -Clip "$lab/scene/standalone/motion.mp4" -Work "$lab/review"
./examples/tide/run.ps1 -Work "$lab/game" -Package
./tests/playtest.ps1 -Archive "$lab/game/Dist" -Work "$lab/route"
./examples/orchard/run.ps1 -Work "$lab/farm" -Package
```

| 场景 | 具体断言 |
|---|---|
| 环境预检 | 缺失、破损、错误版本、旧工程和重复检查 |
| 失败保护 | 拒绝覆盖现有项目、拒绝散列不匹配的缓存包、拒绝黑屏及冻结帧 |
| 三维航标 | Blender 构造 FBX，UE 导入与二次进程重载，校验尺寸、引用、离屏画面和媒体编码，独立包复验 |
| Tide | 实际发送 UE 控制器按下和释放事件，检查七步状态、操作次数、胜利锁定、重置和两张截图 |

`-Package` 生成 Win64 Development 包。可玩的入口是 `game/Dist/Windows/Tide.exe`。1、2、3 操作，R 重置，Esc 退出。三维航标是渲染检测用例。三个样本均无声。



经营样本 `farm/Dist/Windows/Orchard.exe`。B 花 2 枚金币种一棵树，S 按当天标价卖出全部并结束一天，空格等待，R 重开。目标为五天内攒够 24 枚金币。自动保存，测试与玩家使用不同存档。
