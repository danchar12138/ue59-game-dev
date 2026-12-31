# UE59 Game Dev v0.4.0

[版本差异](CHANGELOG.md) · [正式发行版](https://github.com/danchar12138/ue59-game-dev/releases/latest)

对 AI 说“检查当前 Skill 和最新正式版的差异，先别更新”即可只读检查。说“更新到最新正式版，告诉我从哪个版本升级、对现有工程有什么影响”即可请求升级。开发前默认只读本地版本。

**UE59 Game Dev —— 面向自然语言许愿的游戏开发全家桶。用户只需要想象游戏，AI 自主完成从开发环境到游戏交付的全过程。**

**使用前提：请自行准备 UE 5.9。** Skill 只检查引擎并提示，其他依赖按需自动准备。

 Windows x64 上的 Codex Skill。玩家描述想玩的体验，代理在后台编写游戏、构建内容、离屏检查和打包，无需用户输入命令或操作 UE 编辑器，不依赖 MCP。

> 做一个海上灯塔解谜游戏，三个开关会影响不同的灯塔，只有两侧亮起时船才能安全通过。

[核心工作流](SKILL.md) · [创意与选材](references/creative.md) · [执行细节](references/execution.md) · [体验验收](references/acceptance.md) · [实测记录](evidence/README.md)

![Tide 实机通关截图](evidence/tide.png)

## 开始使用

向具有本地执行权限的代理提出以下请求即可安装。

> 将 GitHub 上 danchar12138/ue59-game-dev 安装到我的 Codex 用户技能目录。检查本机 UE 5.9，自动准备建模和视频工具，运行反向测试，并告诉我哪些能力实际可用。

将仓库根目录作为一个名为 `ue59-game-dev` 的 Skill。若当前会话尚未发现它，重新打开会话或直接指向 `SKILL.md`。接下来直接描述游戏。代理自行补全未指定的设计，给出可运行入口和已验证范围。商业独立游戏品质是制作目标，实际完成度由逐项测试与玩家评价决定。

### 手动安装，任选一种

- CC Switch 已发现本机副本时，打开「Skills → 添加 Skill → 导入本机已有」，选中 ue59-game-dev，确认对 Codex 启用。随后选一个管理方式更新，避免同时维护多个同名副本。
- 在新电脑上使用 CC Switch 的「添加 Skill → 从 ZIP 安装」，选择[发行包 ue59-game-dev.zip](https://github.com/danchar12138/ue59-game-dev/releases/latest/download/ue59-game-dev.zip)，启用 Codex。也可在「仓库」加入 `danchar12138/ue59-game-dev`，分支 `main`。参阅 [CC Switch 手册](https://github.com/farion1231/cc-switch/blob/main/docs/user-manual/zh/3-extensions/3.3-skills.md)。
- 纯手工方式用资源管理器解压完整目录至 `%USERPROFILE%\.agents\skills\ue59-game-dev\`。CC Switch 管理的 Codex 目录通常是 `%USERPROFILE%\.codex\skills\`。选一个位置即可，确保 `ue59-game-dev\SKILL.md` 直接存在，并保留 scripts、references、assets 等。重开会话，输入 `$ue59-game-dev 仅检查 UE 环境，不创建项目`。

自然语言安装由有文件权限的代理下载、检查、放置技能目录。安装 Skill 不会自动安装 UE，也不代表已执行构建测试。

## 本机前提和自动化范围

- 目前验证平台为 Windows x64、Windows PowerShell、可用的 UE 5.9 安装、兼容 MSVC 与 Windows SDK、支持离屏渲染的显卡。脚本会查找引擎和工具链，缺少 MSVC 与 Windows SDK 时提供 WinGet Build Tools 安装入口。已验证包查询和已有 AutoSDK，未在裸机验证安装。使用 UE 内置 Python 和 Blender 内置 Python。
- 需要媒体工具时自动检查 Blender 5.3.1 和 FFmpeg / FFprobe 9.1。缺失时用系统 curl 和 tar 下载固定 Win64 发行包，核验 SHA-256 后解压到用户目录。脚本默认仅调整当前进程环境。可单独请求持久化或系统级安装。安装不需要把第三方二进制提交到项目。
- 已验证的版本固定在 [tools.ps1](scripts/tools.ps1)。升级需要核对上游稳定版及散列，在新目录重跑样本。FFmpeg 使用 Gyan Essentials 构建。工具、引擎及外部素材各自适用其许可。
- 新建工程脚本生成空 C++ 骨架。游戏内容由代理依据愿望开发。打包脚本默认 Win64 Development。没有承诺任意题材自动完成、无人评审即可上架或无显卡渲染。

## 给维护者的复现入口

在仓库根目录使用空闲的外部路径。各测试用新目录，防止旧构建掩盖失败。普通用户可以直接让代理执行。

```powershell
$lab = Join-Path $env:TEMP ([guid]::NewGuid().ToString())
./tests/preflight.ps1 -Work "$lab/preflight"
./tests/negative.ps1 -Work "$lab/negative"
./tests/run.ps1 -Work "$lab/scene" -Package
./examples/tide/run.ps1 -Work "$lab/game" -Package
./examples/orchard/run.ps1 -Work "$lab/farm" -Package
```

| 场景 | 具体断言 |
|---|---|
| 环境预检 | 缺失、破损、错误版本、旧工程和重复检查 |
| 失败保护 | 拒绝覆盖现有项目、拒绝散列不匹配的缓存包、拒绝黑屏及冻结帧 |
| 三维航标 | Blender 构造 FBX，UE 导入与二次进程重载，校验尺寸、引用、离屏画面和媒体编码，独立包复验 |
| Tide | 实际发送 UE 控制器按下和释放事件，检查七步状态、操作次数、胜利锁定、重置和两张截图 |

`-Package` 生成 Win64 Development 包。可玩的入口是 `game/Dist/Windows/Tide.exe`。1、2、3 操作，R 重置，Esc 退出。三维航标是渲染检测用例。三个样本均无声。

![Orchard 实机](evidence/orchard.png)

经营样本 `farm/Dist/Windows/Orchard.exe`。B 花 2 枚金币种一棵树，S 按当天标价卖出全部并结束一天，空格等待，R 重开。目标为五天内攒够 24 枚金币。自动保存，测试与玩家使用不同存档。

## 开源许可

MIT 适用于本仓库原创代码和文档。仓库不包含 UE 引擎、游戏二进制、安装包或第三方资产库。
