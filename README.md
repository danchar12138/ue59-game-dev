# UE59 Game Dev v1.0.0

**用一句话描述想玩的游戏，让 Codex 在本机完成设计、制作、实机验证和打包。**

[下载正式版 ZIP](https://github.com/danchar12138/ue59-game-dev/releases/latest/download/ue59-game-dev.zip) · [版本记录](CHANGELOG.md) · [适用范围](#已验证的范围)

只需描述你想体验的游戏。画风、玩法、受众和禁项都可按需指定。UE59 Game Dev 会保留这些约束，让 AI 自主决定其余设计，包括玩家第一次要做什么、世界如何回应、后续内容怎样变化，以及结尾如何兑现开场的承诺。

适用于 **Windows x64 · Unreal Engine 5.9 · 具备本地文件和执行权限的 Codex**。开发过程由代理在后台操作，无需手写代码、输入终端命令、操作 UE 编辑器或配置 MCP。

## 开始使用

**先自行安装 UE 5.9。** Skill 会识别本机引擎并核对版本。找不到时会提示你提供安装目录或准备引擎，不会替换现有引擎。

在 Codex 中发送下面这句话。

> 将 GitHub 上 danchar12138/ue59-game-dev 的最新正式版安装到我的 Codex 用户技能目录，检查本机 UE 5.9、编译环境和离屏渲染能力，报告实际可用的能力及版本。

安装后，在工作目录打开新会话，直接描述游戏。需要明确指定技能时，在愿望前加 `$ue59-game-dev`。已有工程可直接打开项目目录并说明要保留和修改的部分。

<details>
<summary>手动安装或使用 CC Switch</summary>

- **手动安装**　下载顶部的正式版 ZIP，将完整文件夹解压到 `%USERPROFILE%\.codex\skills\ue59-game-dev\` 或 `%USERPROFILE%\.agents\skills\ue59-game-dev\`。只选一个位置。确认文件夹下直接包含 `SKILL.md`、`scripts`、`references` 和 `assets`，避免多嵌套一层。
- **CC Switch**　在 Skills 中导入正式版 ZIP 或已有本地副本，启用 Codex。若由 CC Switch 统一维护版本，建议关闭 Skill 自动写入。参见 [CC Switch 使用手册](https://github.com/farion1231/cc-switch/blob/main/docs/user-manual/zh/3-extensions/3.3-skills.md)。
- **确认安装**　重新打开会话，发送「`$ue59-game-dev` 只检查技能版本和 UE 环境，不创建工程」。

</details>

## 从愿望到可玩的版本

[完整制作流程](references/orchestration.md)把每项重要要求对应到玩家能亲历的时刻。AI 先在实机上比较关键方案，再把有效的设计扩展到整部作品。它会回看最弱的段落，检查不同选择留下的影响，并在工程内保存继续制作所需的决定与证据。常规创意取舍由 AI 自主完成。

视听评审按当前会话的实际能力分流。能直接读取音视频时，优先看含操作和后果的连续片段。某个通道不可用时，单独补充该通道的图像序列、波形或运行数据，并说明哪些感受仍无法判断。

| 阶段 | AI 的工作 | 你可以检查的结果 |
| --- | --- | --- |
| [创作与选材](references/creative.md) | 从原话提取体验目标，探索不同玩法，比较关键资产来源 | 核心选择、视觉方向、内容变化和授权记录 |
| [工程与制作](references/execution.md) | 识别现有工程，按需准备工具，编译代码，制作并导入[资产与动作](references/assets.md) | 可继续开发的 UE 工程、可编辑源资产与重建方式 |
| [玩法与反馈](references/gameplay.md) | 实际运行游戏，验证操作、失败恢复、进度与关键状态 | 可复现的输入路径、问题记录和修复结果 |
| [音画与性能](references/acceptance.md) | 根据模型实际输入能力复核画面、声音和时序，另测[实时性能](references/benchmark.md) | 对应构建的媒体证据、帧时间与未覆盖项 |
| [交付](references/delivery.md) | 按请求构建独立包，复查入口、资源、配置、存档和署名 | 启动入口、操作说明、构建类型、工程与已知限制 |

一句话新作默认以完整独立游戏为目标。你也可以明确要求原型、局部修改、纯场景或性能诊断。代理会按指定范围工作，常规设计和修复由它自行推进。付费、外发素材和公开上架需要相应授权。

## 环境与版本管理

| 项目 | 自动化范围 |
| --- | --- |
| 编译与渲染 | 使用 Windows PowerShell、兼容的 MSVC 与 Windows SDK。支持已有 AutoSDK，提供 Build Tools 安装入口。渲染验证需要可用 GPU。 |
| 建模与媒体 | 按需核验 Blender 5.3.1、FFmpeg 和 FFprobe 9.1，缺失时只补对应软件包。[安装脚本](scripts/tools.ps1)校验 SHA-256，默认只修改当前进程的 PATH。 |
| 版本更新 | 每次新开发任务启动时[检查正式版](scripts/start.ps1)。符合条件的干净 Git 克隆或完整发行 ZIP 可自动更新。本地改动、受管链接、网络或校验异常会保留当前版本。 |

可以直接说「只检查版本」或「本次离线使用」。长期禁止自动写入可设置 `UE59_AUTO_UPDATE=0`，跳过启动联网检查可设置 `UE59_OFFLINE=1`。自动更新会替换本地技能指令和脚本。无需后台常驻服务。

## 已验证的范围

在 Windows x64 和 UE 5.9.0 上，已完成 Blender 资产导入与重载、骨骼动作采样、多帧率控制回归、跨进程存档恢复，以及 Win64 Shipping 普通入口的操作、失败恢复、通关与设置重载。不同工程和构建分别覆盖这些环节。进程中断测试发生在存档写完后。音量与闪光效果的定量对照来自开发运行。

本仓库可直接作为 Skill 安装。创作工程、回归测试与评测数据独立维护。完整作品的手感、可理解性、内容质量和发行兼容性需要在目标游戏与设备上独立验证。当前仍缺少全新系统的编译器安装、跨设备 Shipping 和真实玩家盲测证据。

## 项目与许可

[技能入口](SKILL.md) · [故障恢复](references/recovery.md) · [提交问题](https://github.com/danchar12138/ue59-game-dev/issues)

本仓库原创代码与文档采用 [MIT 许可](LICENSE)。UE 引擎、外部工具和第三方素材遵循各自许可。发行包不包含引擎、游戏二进制或第三方素材库。
