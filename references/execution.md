# Windows 无界面执行

先查目标目录、磁盘、现有 .uproject、Target.cs 和工程脚本。保留自定义目标与插件，核对 EngineAssociation 与实际 Build.version。数值版本不符停止，定制 GUID 对照注册路径。不得静默转换。以下用于普通 UE 5.9 Win64 C++，从 Skill 根目录调用，变量填绝对路径，日志放独立目录。

```powershell
$ErrorActionPreference='Stop'
$tools = ./scripts/ready.ps1  # 已有工程加 -Project，建模或媒体加 -Media
$project = ./scripts/new.ps1 -Directory $freshDirectory -Name Aurora -Engine $tools.Engine # 仅新作
./scripts/ue.ps1 $project build -Engine $tools.Engine -Sdk $tools.AutoSDK
./scripts/editor.ps1 $project $trustedPythonFile $newLog 'LEVEL_OK' -Engine $tools.Engine # 仅资产批处理
./scripts/ue.ps1 $project package -Archive $newAbsoluteDirectory -Config Development -Engine $tools.Engine -Sdk $tools.AutoSDK
```

- ready 依次查参数、注册表、标准目录。自定义根用 `-Engine`，AutoSDK 用 `-Sdk`，默认查环境和 MapleSDK，缺失时由 UBT 查找。只有编译能验证工具链。编译器、SDK、并发或路径问题按[恢复](recovery.md)处理。
- `-Media` 实测 Blender、FFmpeg 和 FFprobe 版本。缺失或身份、版本不匹配时 tools.ps1 只补对应包（FFmpeg 和 FFprobe 同包），核对 SHA-256，默认仅调整当前进程 PATH。新进程重跑 ready。明确要求持久化用 `-Persist`，获授权的管理员可用 `-Scope Machine -Persist`。Blender 后台加 `--python-exit-code`。媒体输出用 FFprobe 读回。
- new 只建 C++ 骨架，默认 Entry。已有完全空的普通目录可显式加 `-UseEmptyDirectory`。先实现本作玩法、场景与启动配置。build 默认工程名加 Editor，按需传 `-Target`。按本机头文件与编译核实 API。保留可迁移参数，复用增量构建，避免硬编码本机路径。
- editor 默认运行无渲染 Python commandlet，仅传可信脚本。需要编译材质或依赖渲染的操作加 `-Render`，启用离屏 GPU，冷缓存留出着色器编译时间。存盘后用新进程重载并断言。按 `tests/run.ps1` 检验 FBX、尺寸和依赖。真实画面另用 `-game -RenderOffscreen` 由工程主动采集。不要为无关任务跑样本。
- 检查地图、动态引用和目标配置后再 package，归档目录必须全新。外部工具每步立即检查退出码和预期产物。后续成功无法抵消前步失败，保留首败日志。开发包不证明 Shipping 通过，开发专用测试代码可能被移除。
