# 玩法与实机路线

## 让设计经得起游玩

先把短愿望译成玩家能尝试、学会和改变的规则。用同一组操作比较不同策略的后果。若只重复一种最优操作，改变信息、风险或空间关系，先验证决策变丰富再扩展内容。动作玩法测输入到起手、命中、取消与恢复；解谜和经济玩法找软锁、无成本循环和永远无法达到的目标；叙事检查选择留下的持久变化。按项目取用。

规则与表现分开验证。有限状态先用独立的手算、参考模型或求解器生成预期。保留种子、输入及关键中间状态。难度不能只靠步数，检查新规则何时出现、何时要求组合、是否存在更简单的替代解。对连续模拟固定初始条件，另换帧率复测。用同一函数生成预期和实际结果会掩盖共同错误。

再走玩家的输入路径。覆盖首次接触、一次错误选择、撤销或失败恢复、进阶内容、结尾与重玩。存档在独立槽中跨进程复查缺档、首次写入、恢复、版本变化与损坏路径。参考 `examples/orchard`。输入注入不能代替物理设备测试。联机需独立客户端和服务端实测状态分歧、断线与恢复。未测就保留缺口。

## 复用离屏验证

工程已有测试协议就复用。否则可在非 Shipping 构建加入只由专用参数启动的场景，像 `examples/tide/Tide.cpp` 那样发送按下和释放。等地图和输入就绪，按实际后置条件推进，失败写 Error 并退出，最后才输出一次完成标记。用独立预期对照，每个事件输出一行 `UE_LOG(LogTemp, Display, TEXT("MOVE 0 open"))` 形式的日志。事件后缀逐字匹配，不能夹带动态时钟。需自动退出。普通游戏不会自动响应这些参数。

```powershell
$case = @{
  Scenario = '-MyRoute'
  Event = 'MOVE'
  Expected = @('0 open','1 blocked','2 recovered')
  Complete = 'ROUTE_DONE'
}
./scripts/playtest.ps1 @case -Project $project -Work $freshEditorRun
./scripts/playtest.ps1 @case -Executable $innerGameExe -Work $freshPackageRun -Artifacts $expectedScreenshotPaths
```

传内部游戏进程路径，避免启动器提前退出。Work 每次新建。默认静音，`-Sound` 只取消静音参数。`-Width`、`-Height` 是请求值，核对实际画面。超时检查脚本给出的 PID 与日志，确认进程归属后再处理。退出、错误、事件顺序、完成标记和指定产物新鲜度均通过才写 result.json。它只证明这条路线。故意改错一个中间状态或传旧图，确认失败后再相信正例。`tests/playtest.ps1` 可在 Tide 的隔离归档上复现。
