# UE59 Game Dev

**用一句愿望启动 Unreal Engine 5.9 游戏开发。** Windows x64 上的 Codex Skill。玩家描述想玩的体验，代理在后台编写游戏、构建内容、离屏检查和打包，无需用户输入命令或操作 UE 编辑器，不依赖 MCP。

> 做一个海上灯塔解谜游戏，三个开关会影响不同的灯塔，只有两侧亮起时船才能安全通过。

[核心工作流](SKILL.md) · [创意与选材](references/creative.md) · [执行细节](references/execution.md) · [体验验收](references/acceptance.md) · [实测记录](evidence/README.md)

![Tide 实机通关截图](evidence/tide.png)

## 开始使用

向具有本地执行权限的代理提出以下请求即可安装。

> 将 GitHub 上 danchar12138/ue59-game-dev 安装到我的 Codex 用户技能目录。检查本机 UE 5.9，自动准备建模和视频工具，运行反向测试，并告诉我哪些能力实际可用。

将仓库根目录作为一个名为 `ue59-game-dev` 的 Skill。若当前会话尚未发现它，重新打开会话或直接指向 `SKILL.md`。接下来直接描述游戏。代理自行补全未指定的设计，给出可运行入口和已验证范围。商业独立游戏品质是制作目标，实际完成度由逐项测试与玩家评价决定。

## 本机前提和自动化范围

- 目前验证平台为 Windows x64、Windows PowerShell、可用的 UE 5.9 安装、兼容 MSVC 与 Windows SDK、支持离屏渲染的显卡。脚本会查找引擎和工具链，UE、编译器和 Windows SDK 仍需来自已授权的本机环境。使用 UE 内置 Python 和 Blender 内置 Python。
- 需要媒体工具时自动检查 Blender 5.3.1 和 FFmpeg / FFprobe 9.1。缺失时用系统 curl 和 tar 下载固定 Win64 发行包，核验 SHA-256 后解压到用户目录。脚本默认仅调整当前进程环境。可单独请求持久化或系统级安装。安装不需要把第三方二进制提交到项目。
- 已验证的版本固定在 [tools.ps1](scripts/tools.ps1)。升级需要核对上游稳定版及散列，在新目录重跑样本。FFmpeg 使用 Gyan Essentials 构建。工具、引擎及外部素材各自适用其许可。
- 新建工程脚本生成空 C++ 骨架。游戏内容由代理依据愿望开发。打包脚本默认 Win64 Development。没有承诺任意题材自动完成、无人评审即可上架或无显卡渲染。

## 给维护者的复现入口

在仓库根目录使用空闲的外部路径。各测试用新目录，防止旧构建掩盖失败。普通用户可以直接让代理执行。

```powershell
$lab = Join-Path $env:TEMP ([guid]::NewGuid().ToString())
./tests/negative.ps1 -Work "$lab/negative"
./tests/run.ps1 -Work "$lab/scene" -Package
./examples/tide/run.ps1 -Work "$lab/game" -Package
```

| 场景 | 具体断言 |
|---|---|
| 失败保护 | 拒绝覆盖现有项目、拒绝散列不匹配的缓存包、拒绝黑屏 |
| 三维航标 | Blender 构造 FBX，UE 导入与二次进程重载，校验尺寸、引用、离屏画面和媒体编码，独立包复验 |
| Tide | 实际发送 UE 控制器按下和释放事件，检查七步状态、操作次数、胜利锁定、重置和两张截图 |

`-Package` 生成 Win64 Development 包。可玩的入口是 `game/Dist/Windows/Tide.exe`。1、2、3 操作，R 重置，Esc 退出。三维航标是渲染检测用例。两项样本均无声。

## 开源许可

MIT 适用于本仓库原创代码和文档。仓库不包含 UE 引擎、游戏二进制、安装包或第三方资产库。
