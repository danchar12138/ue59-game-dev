# 无界面执行入口

以下操作由代理执行。使用 Windows x64 PowerShell，路径用绝对路径，日志留在项目之外的独立运行目录。先读现有工程的构建约定，复用用户指定的引擎和 SDK。遇到带空格路径时保留完整参数。

```powershell
$tools = ./scripts/ready.ps1 -Media
$project = ./scripts/new.ps1 -Directory $freshDirectory -Name Aurora -Engine $tools.Engine
./scripts/ue.ps1 $project build -Engine $tools.Engine -Sdk $tools.AutoSDK
./scripts/editor.ps1 $project $trustedPythonFile $newLog 'LEVEL_OK' -Engine $tools.Engine
```

- ready 按参数、注册表、标准目录找 UE。读取 Build.version 并检查工具文件。AutoSDK 采用参数、环境变量或已存在的 MapleSDK，否则由 UBT 自行查找。只有实际编译能证明编译器与 Windows SDK 可用。UE 由用户自行准备，发现异常仅提示，不安装引擎。已有工程预检加 -Project，数值版本不匹配时停止，定制 GUID 须另核对注册路径。
- -Media 对 Blender、FFmpeg 和 FFprobe 实际执行版本命令。缺失或不匹配时 tools.ps1 下载经验证的 Win64 固定版本，先 SHA-256 后解压，默认用户目录和本次进程 PATH。保持后续调用在同一进程，另开 shell 时重跑 ready。明确要求持久化时传 -Persist，机器级安装在经授权的管理员 PowerShell 传 -Scope Machine -Persist。版本升级先查正式发布目录和发布方散列，核验后更新脚本和测试，避免使用 nightly。
- 指定目标已经存在且完全为空时，给 new 加 `-UseEmptyDirectory`，无需临时嵌套、移动或删除目录。包含隐藏文件也算非空。已有工程沿用原结构。
- 为生成的自动化脚本保留可迁移的引擎根目录和媒体工具参数。复用 ready 返回的 Engine 与 AutoSDK。只在项目专属的运行、采集和标记上扩展，避免复制整套构建逻辑、写死用户名或使用固定输出目录。一次构建对应一个新归档目录，消费前核对进程退出码、运行 ID 和新鲜度。将预期可空的进程轮询与关键命令分开判断。
- new 只创建 C++ 骨架，默认入口 Entry。editor 接受可信脚本，要求正常退出、无运行错误和脚本最终通过 unreal.log 输出指定标记。标记放在存盘、重载与断言之后。蓝图、材质或依赖 GPU 的逻辑需另选可实测路径。
- 参考 tests/run.ps1 中从零制作、生成 FBX、导入与二次读回、离屏渲染、媒体检测和打包的顺序。见 examples/tide/run.ps1 的按键注入。迁移时替换专用地图、预期状态、镜头、画面判断和退出逻辑。不要向普通游戏传测试参数并期待它自动截图。
- 使用 Blender 的 --python-exit-code 让脚本异常可见。跨工具检查单位和实际包围盒，实测 UE 5.9 Python 的 Box 用 max - min。运行时检测新截图、正确地图、步骤标记和错误日志。FFmpeg 编码后用 FFprobe 读回。对黑图和错误状态加入反例，仍须查看图像。
# UE 5.9 执行与恢复

## Windows C++ 工程

先查 .uproject 的 EngineAssociation、实际 Target.cs 和项目自己的启动脚本。查用户注册表 Builds 或指定安装位置，读 Engine/Build/Build.version，确认引擎、工具链、磁盘与目标平台。登记版本不同或自定义构建时先找匹配安装，避免静默转换工程。确认插件在命令行进程实际可用。

从 Skill 根目录调用下列辅助脚本。示例变量由调用者填入。仅用于常规 UE 5.9 Win64 C++ 工程。自定义引擎、SDK、编辑器目标分别传 -Engine、-Sdk、-Target。SDK 参数指向 AutoSDK 根目录，未指定则沿用环境。

```powershell
./scripts/ue.ps1 -Project $project -Action check
./scripts/ue.ps1 -Project $project -Action build
./scripts/ue.ps1 -Project $project -Action package -Archive $newAbsoluteDirectory -Config Development
```

check 只核验工程文件和引擎版本。build 默认使用工程名加 Editor，开发配置。package 要求指定全新的绝对输出目录，调用 BuildCookRun，默认 Development。先编译编辑器目标，确认地图、插件、动态加载资源和默认模式再打包。交付配置按需求选择，Shipping 需独立复测，开发版测试入口可能已编译移除。脚本不负责发布。

## 迭代成本

- 先决定验证假设。单项数值与外观修改优先在已有实例中检查；批量资产工作优先一次执行和读回；运行时代码用增量构建。涉及反射、模块、默认对象或加载生命周期时用干净进程复验。打包路径、资源裁剪和独立启动要用真实包。
- 对比相同输入、输出和质量，分开记录首次、热缓存、无改动及修改后的耗时。记录引擎版本、机器、启动次数和重试，区分 UBA 执行时间与完整墙钟时间。日志留文件，只读取最早错误及必要上下文。
- 编辑器 Python 批处理先在隔离路径试单件。确认 Editor 插件与所需子系统可用。无渲染命令可试 -run=pythonscript -script=<绝对路径> -unattended -nullrhi。渲染和依赖视口的任务必须另行检查。编辑器特性不能默认为运行时依赖。
- 建图可能在后续操作失败前已经保存空资产。读取当前状态，以稳定标识匹配本轮拥有的对象，拒绝歧义，补齐缺失对象。检查每次创建返回值，必要时显式创建 Actor 类再设置组件。保存、另起进程重载、核对数量、变换和资源引用，再运行一次检查重复。不要按标签批量覆盖用户对象。
- 失败时保留首败日志和输入。区分工具缺失、调用失败、结果错误和验收脚本失效。修复根因后重跑相同用例。超时先查编译进度和进程归属，避免对用户已有编辑器做清理。


## 并发与错误定位

本机实测两个 RunUAT 同时启动会产生 ConflictingInstance。另一个工程运行 UBT 也可能让 UAT 最终报 Error_SDKNotFound。先检查更早的 UnrealBuildTool_Mutex 或 ConflictingInstance。脚本在同一 Windows 会话内为 build 和 package 共用互斥锁，等待上限 60 分钟。外部直接运行的构建不受此锁管理，遇到冲突时保留日志，等相关构建结束后复验，避免误装 SDK。

## 新任务的分支处理

- 辅助依赖按需安装。UBT 首个错误确认缺少编译器或 Windows SDK 时，先执行 scripts/compiler.ps1 并查 AutoSDK、已有 Visual Studio 组件。无可用工具链时用 -ResolvePackage 查 WinGet 官方目录，再用 -Install 安装 C++ Build Tools 推荐组件，实际重跑此前失败的目标。已有 AutoSDK 会优先复用。若目录失效，先检查环境配置与已有安装。不要为并发、源码或 PCH 路径错误装 SDK。该脚本的全新机器安装分支尚未实测，已有实例缺组件可能需通过微软安装器补充。
- 新建 Windows 工程优先用短英文工作路径。MSVC C1083 且 PCH 路径乱码时，先在独立英文路径重试，保留原工程和改动，避免搬动用户目录。交付到中文路径后再次运行该副本。examples/orchard/route.ps1 支持 -Package -Archive 指定外置归档根目录。
- 存档功能用全新测试槽和独立进程。先证明缺档不能通过读档断言，再用真实输入保存，关闭进程，重开并在第一笔操作之前比较关键字段，最后验证完成状态。尝试资源不足、容量上限、空操作、终局和重入。参考 examples/orchard。用户存档不得充当破坏性试验材料。
- 运动场景除了静帧，还应采样连续视点。tests/motion.ps1 使用 12 帧定向移动的固定场景，编码后检查解码帧数和 11 个相邻亮度差，用冻结画面作负例。该阈值只适用于这条镜头路线。不可用于静态菜单、慢速镜头或断言实时帧率。
