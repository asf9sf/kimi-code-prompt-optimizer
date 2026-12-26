# Kimi Code 桌面端「提示词优化器」（Prompt Optimizer for Kimi Code Desktop）

> **适用对象**：**Kimi Code 官方桌面端 Desktop**（Windows Electron 应用，进程名 `Kimi Code.exe`），**不是 VS Code 扩展**。

## ⚠️ 重要提醒（旧版用户请先读这里）

本仓库早期发布的 **「18 MB 插件覆盖包」(`KimiCode-PromptOptimizer-Plugin-1.7.2.zip`)、「定制安装包」(`KimiCode-1.7.2-win-x64.exe`)、「免安装包」(`KimiCode-1.7.2-win-x64-portable.zip`) 以及 1.7.2 源码补丁**，都是把插件代码编译进 **1.7.2** 的程序文件（`app.asar` / `desktop-dist`）里：

- 装上以后客户端跑的就是 1.7.2 代码，**版本被锁死在 1.7.2**；
- 官方升级后新文件会把插件**顶掉失效**，不升级又一直停在旧版。

**现在已全部被「外挂式（External）」取代。** 外挂式**不修改官方安装目录里的任何一个字节**，官方版本号保持原样、官方自动更新/手动升级完全不受影响，并且**已在官方原版 1.7.2 和 1.8.0（撰写时上游最新桌面版 `kimi-code-desktop@1.8.0`）真机实测通过**。

---

## 一、唯一推荐：外挂式（External）下载与使用

### 1. 下载（只有约 29 KB）

- **直接下载 zip**：<https://github.com/asf9sf/kimi-code-prompt-optimizer/releases/download/v2.0.0-external.1/KimiCode-PromptOptimizer-External.zip>
- **Release 发布页（含效果图附件与说明）**：<https://github.com/asf9sf/kimi-code-prompt-optimizer/releases/tag/v2.0.0-external.1>
- **zip SHA256**：`7e335b0dd0587537dac697eb648786a1bc591593705be71768467effe88e1aaa`

zip 解压后得到一个文件夹 `KimiCode-PromptOptimizer-External/`，里面只有 6 个纯文本脚本/说明文件（外加 1 个内部校验清单）：

| 文件 | 作用 |
| --- | --- |
| `启动提示词优化.bat` | **日常使用入口**。双击它启动/接管官方 Kimi Code 并注入优化工具条，带状态日志窗口 |
| `后台静默启动.vbs` | 无窗口静默启动（带 `-RestartExisting`，若已运行未开调试端口的客户端会直接优雅重启，不强杀） |
| `停止插件守护.bat` | 停止后台守护补注入（**不会关闭也不影响已打开的 Kimi Code**） |
| `launcher.ps1` | 启动与守护核心（Windows 自带 PowerShell 5.1 即可运行，**零第三方依赖**） |
| `inject.js` | 注入到页面的提示词优化界面与调用逻辑（源码完全公开可读） |
| `使用说明.txt` | 更详细的中文使用说明、防误伤设计与常见问题 |

> **前置条件**：你的电脑里**已经正常安装了官方 Kimi Code 桌面端**。本包**不包含也不分发** Kimi Code 客户端本体——因为根本不需要换客户端，直接用你自己的官方原版！

### 2. 三步开始使用

1. **解压**：把 `KimiCode-PromptOptimizer-External.zip` 完整解压到任意文件夹（例如 `D:\Tools\KimiCode-PromptOptimizer-External\`）。不要只解压单个文件出来跑。
2. **启动**：双击文件夹里的 **`启动提示词优化.bat`**。
   - 会自动从注册表卸载项、默认安装目录、运行中的进程里找到官方 `Kimi Code.exe`；找不到会弹窗让你选一次（选好后记住，下次不再问）。
   - 如果 Kimi Code 已经在运行但没开调试端口，会问你是否重启一次（回车默认是）：
     - 采用正常关闭窗口的方式优雅退出，**绝不强杀进程**；若优雅关闭超时（比如有任务正在跑或弹窗没确认），会**直接取消本次启动并保留你正在运行的客户端**，绝不强制结束。
   - 看到日志 **`已注入提示词优化到窗口`** 即成功。黑色日志窗口可以最小化，**别关**（关掉它只是停止后续刷新补注入，不关闭软件）。
3. **使用**：打开任意会话或新对话，输入框下方会出现工具条 **「提示词优化」**。

> - 想彻底无窗口：以后日常改用 **`后台静默启动.vbs`**（或右键 `启动提示词优化.bat` →「发送到 → 桌面快捷方式」，用它代替官方图标启动）。
> - 想临时用纯官方版不带插件：**直接双击你原来的官方 Kimi Code 图标**即可，和没装本插件一模一样。

### 3. 工具条功能与三种模式

| 控件 | 功能 |
| --- | --- |
| **智能 / 补充 / 重写** | 切换优化模式（自动记忆）：<br>· `smart` 智能：逐句判断，该补充的补充、该重写的重写<br>· `append` 补充：尽量保留你的原句，在末尾补充目标、约束、边界条件与验收标准<br>· `rewrite` 重写：按清晰结构整段重写提示词 |
| **立即优化**（优化中变 **取消**） | 立即用当前会话的模型跑一次优化；进行中可点「取消」或按 **`Esc`** 中止 |
| **自动开 / 自动关** | 开关「空闲自动优化」。开启后，停止输入达到设定秒数就自动优化 |
| **30s**（输入时显示倒计时，如 `25s 后自动`） | 点击在 `15 / 30 / 60 / 120` 秒之间循环切换空闲秒数（也可用启动参数 `-IdleSeconds` 指定初始值） |
| **还原** | 一键恢复本次优化前的原文。只在「刚优化完且你还没继续改动」时出现，一旦你继续打字会自动隐藏，防止覆盖你的手改 |

- **撤销**：回填走的是 ProseMirror 原生 `insertText` 输入事务，所以 **按一次 `Ctrl+Z` 就能单次撤销回原文**（与点「还原」等价，二选一即可）。
- **明细面板**：优化完成后展示「补充 / 新增 / 修改」要点与结果说明，可点「明细(n) / 收起明细」展开折叠，或点 `×` 关闭。
- **取消与透传**：优化进行中按 `Esc` = 取消本次优化并清理临时会话，原文不动；平时（未在优化时）按 `Esc` 完全透传给官方页面原生处理，不拦截。

### 4. 防误伤与安全护栏（为什么放心用）

- **绝不自动发送**：只修改输入框草稿文本，从不点击发送按钮、从不模拟回车发送；结果永远停在输入框里等你确认。
- **临时会话零污染主会话**：
  - 优化草稿时借用的是官方本地 `/api/v1` 接口，在独立临时会话里跑，**绝不往你当前聊天会话里发消息**，不污染主会话上下文、历史和标题。
  - 临时会话带 `permission_mode: 'manual'` 与 `plan_mode: false`（禁止自动执行任何工具；若模型试图请求工具/交互权限，插件立即报错并取消清理，绝不代点批准）。
  - 以 `x-kimi-caller-client-kind: 'vscode'` 请求头创建，对桌面端侧边栏隐藏；用完无论成功、失败、超时还是 `Esc` 取消，都会在 `finally` 中调用 `:cancel` + `:delete` **把临时会话从服务端彻底删除**（还有失败补删队列兜底）。实测结束后服务端会话列表 `total: 0`。
- **自动鉴权、不碰你的密钥**：请求由页面发往官方本地回环服务（强制校验 `127.0.0.1` 且 `http:`），鉴权 `Authorization: Bearer` 由**官方主进程自己的网络注入逻辑**自动附带。插件不读取、不打印、不上传你的 Token，草稿也只发给本机 `127.0.0.1` 官方服务，绝不外发到第三方。
- **只读工作区，不擅自注册目录**：插件只读取当前会话/已有工作区信息；如果新对话页还没关联项目目录，会明确提示「未找到当前工作区」并保留原文，**绝不会擅自调用接口把你的目录注册进工作区列表**。
- **其它细节保护**：
  - 中文输入法拼音选词（composition）期间不计时、不触发；
  - 窗口不可见（最小化/切到别的窗口）时不自动触发，切回来重新给满空闲秒数；
  - 同一段优化后的文本不会反复自动优化（防循环死触发）；
  - 模型生成期间你继续打字，本次结果不会硬盖上去，而是在明细面板提供「填入优化结果」按钮由你决定；
  - 优化回填与输入监听采用「同步写入标志 + 预期文本比对」，不会吞掉你刚敲下的第一个字。

### 5. 官方版本更新怎么办？（核心诉求）

**正常更新，什么都不用顾虑：**

- 客户端弹更新提示就直接点更新，或者去官方渠道下载新版安装包直接覆盖安装——**安装程序校验和替换的都是 100% 官方原版文件，绝不会因为本插件而报错、回滚或锁版本**。
- 版本号始终显示官方真实版本（例如 `1.8.0`），插件不会改版本号、也不会伪造版本信息。
- **唯一要注意的小动作**：官方更新程序重启客户端时，拉起的是官方原版快捷方式（不带 `--remote-debugging-port` 调试参数）。本守护检测到由它启动的客户端退出且 60 秒无调试目标后，会**自动干净退出，不留僵尸黑窗口**。
  → 所以**官方更新完成后，再双击一次「启动提示词优化.bat」（或「后台静默启动.vbs」）即可**在新版本上继续用优化器。
- 如果未来某个官方大版本改了输入框 DOM 结构：插件匹配不到 `.ProseMirror` / 输入容器时会**自动隐藏工具条**，绝不弹报错窗、绝不影响官方软件本身的使用。

### 6. 如何卸载 / 停用外挂式

因为**官方安装目录从头到尾没有被修改过**，卸载极其干净：

1. 双击 `停止插件守护.bat`（或直接关掉守护黑窗口 / 在窗口里按 `Ctrl+C`）。已打开的 Kimi Code 完全不受影响，继续使用。
2. 刷新一下 Kimi Code 窗口（或重启一次官方客户端），界面上的工具条和注入脚本就彻底消失了。
3. 删除解压出来的 `KimiCode-PromptOptimizer-External` 整个文件夹，完事。
   - 文件夹里的 `config.json`（如果你运行过）只是记录了官方 `Kimi Code.exe` 的路径，删掉文件夹即一并清除，没有任何注册表残留或服务残留。

---

## 二、效果预览（官方客户端真实运行截图）

以下 4 张均截自**未改动任何官方文件的外挂式运行环境**（工具条、三种模式、明细面板、自动开、还原、倒计时全部为真实客户端运行效果）。

> **诚实说明**：测试所用环境未登录模型账号，因此截图里模型返回的文字内容是测试时通过 CDP 拦截注入的**模拟模型输出**（所以文字里标有「模拟模型 / 模拟」字样）。界面挂载、按钮交互、回填、撤销、取消、自动触发与防自动发送均为真实运行验证；真实官方服务端会话生命周期见第五节测试报告。

### 1. 智能模式（smart）+ 展开明细面板

![智能模式与明细面板](docs/external-smart-details.png)

### 2. 智能模式紧凑视图（明细收起，工具条贴输入框下方）

![智能模式紧凑视图](docs/external-smart-compact.png)

### 3. 补充模式（append）回填效果

![补充模式回填效果](docs/external-append.png)

### 4. 自动模式：空闲触发后自动回填（未发送，留在输入框）

![自动模式回填效果](docs/external-auto.png)

---

## 三、实现原理与「为什么这次绝对不锁版本」

### 对比：旧方案 vs 新外挂式

| 维度 | 旧版（18 MB 覆盖包 / 定制安装包 / 免安装包 / 源码补丁） | **新版外挂式（v2.0.0-external，唯一推荐）** |
| --- | --- | --- |
| 是否修改官方安装目录 | **是**：替换或打包 `resources/app.asar`、`resources/desktop-dist` | **否**：官方目录零写入、零替换 |
| 软件版本号 | 变成编译基线 `1.7.2`，装完就锁在 1.7.2 | 保持官方原版版本号，1.7.2、1.8.0 或之后新版都跟随官方 |
| 官方自动更新 / 升级 | 升级会顶掉插件失效；不升级则一直停在 1.7.2 | **完全不受影响**，升级后重开启动器即可 |
| 分发体积 | 18 MB ~ 204 MB（甚至分发整个客户端） | **约 29 KB**（不含客户端本体，用用户自己的官方客户端） |
| 卸载 / 还原 | 需要跑还原脚本从备份恢复文件 | 停止守护 + 删除文件夹即可，**无需还原任何文件** |
| 运行依赖 | 定制客户端 | 仅 Windows 自带 PowerShell 5.1 + 官方自带 Electron |

### 外挂式工作链路

```text
启动提示词优化.bat
        │  调用 Windows 自带 powershell.exe（-ExecutionPolicy Bypass -File launcher.ps1）
        ▼
launcher.ps1
  1. 查找官方 Kimi Code.exe（注册表卸载项 / 默认安装路径 / 运行中进程 / 用户选择一次并记忆）
  2. 用官方原版 exe 启动：仅附加 --remote-debugging-port=19277 --no-first-run
     （不加 --user-data-dir，因此用的就是你本人的账号、模型设置与历史会话）
  3. 通过 CDP（http://127.0.0.1:19277/json/list）只锁定主窗口（kimi_desktop=1 / app://renderer/index.html，
     明确排除 screenshot/index.html 与 browser-overlay.html 等辅助页面）：
       - Page.addScriptToEvaluateOnNewDocument（后续新文档自动带）
       - Runtime.evaluate（当前页面立即生效）
  4. 每 3 秒守护巡检一次：检测页面刷新或 __KPO_INSTANCE__ 丢失时自动补注入。
        ▼
inject.js（运行在官方页面上下文内）
  · UI：在 .ProseMirror 输入容器下方插入 .kpo-bar 工具条与明细面板。
  · 上下文：从 location.search 的 kimi_origin 取得官方本地服务地址（强校验 loopback http），
    从路由 /sessions/{id} 读取当前会话模型（GET /sessions/{id} + POST /sessions/{id}/profile），
    非会话页回退到默认模型（GET /config 的 default_model）与已存在工作区（GET /workspaces，只读）。
  · 调模型：POST /api/v1/sessions（agent_config.model + permission_mode=manual，header x-kimi-caller-client-kind: vscode）
    → PUT /sessions/{tmp}/prompts/{pid}（携带当前模式指令 + <user_draft> 原文）→ POST ...:wait / 轮询 turns。
    官方主进程 installEmbeddedServerAuthInjection 自动为页面到本地服务的请求注入 Bearer Token。
  · 清理：finally 内 POST ...:cancel + POST ...:delete，并记录补删队列失败重试。
  · 回填：pm.focus() + Range.selectNodeContents + document.execCommand('insertText', false, text)
    （失败兜底重建 <p> + InputEvent），触发官方编辑器与草稿状态同步，支持原生 Ctrl+Z。
```

### 关于 `-RestartExisting`、`-NoLaunch` 等进阶参数

`launcher.ps1` 支持的完整参数（可直接在 PowerShell 中调用，或传给 `启动提示词优化.bat`）：

```text
-ExePath "D:\path\to\Kimi Code.exe"   手动指定官方 exe 路径（优先于自动查找）
-DebugPort 19277                      调试端口（默认 19277；被占用时可换 19388 等）
-IdleSeconds 30                       初始空闲秒数（默认 30）
-Mode smart                           初始模式 smart / append / rewrite（默认 smart）
-RestartExisting                      已运行的无调试端口客户端直接优雅重启（不弹询问）
-NoLaunch                             只挂载注入，绝不启动或关闭任何客户端（需目标已开调试端口）
-Once                                 首次注入成功后守护立即退出（之后页面刷新不再补注入）
-MaxRunMinutes N                      守护最多运行 N 分钟后自动退出（0 = 不限，默认 0）
-ExtraArgs "..."                      追加给 exe 的额外参数（仅供高级调试；切勿乱加 --user-data-dir，
                                      否则会启动一个全新空配置环境导致看起来“未登录”）
```

源码直接在仓库 [`external-plugin/`](external-plugin/) 目录，每一行都可以审查后再运行。在 Windows 上 `git clone` 仓库后，`external-plugin/` 下的文件（CRLF 行尾）与 zip 内对应文件逐字节一致；若单独从网页下载 raw 单文件，git 可能统一输出 LF 行尾导致哈希略有差异（内容文本相同），属正常换行符行为，以 Release zip 附件校验为准。

---

## 四、常见问题 FAQ

**Q1：Kimi Code 自带的 `/plugins install` 不能直接装它吗？**
不能。官方 `kimi.plugin.json` 声明式插件机制只支持 `skills`、`agents`、`mcpServers`、`hooks`、`commands` 等能力，明确不支持往桌面输入框注入 UI 控件、监听 UI 空闲计时、回填编辑器并接管撤销。外挂式通过官方 Electron 自带的 Chromium 调试接口在页面层实现，因此既不用改官方文件，也跨版本通用。

**Q2：为什么提示「未找到当前工作区」？**
你在「新对话」页且还没选择任何项目目录。请先在左侧点开一个已有项目/会话（或点「添加项目」选好目录），再点「立即优化」。插件只读工作区，不会擅自帮你注册目录。

**Q3：提示「未配置可用模型 / 鉴权未完成」或「模型回合执行失败」？**
说明你当前官方客户端还没登录模型、没选模型，或模型服务/额度暂时不可用。请在官方界面正常登录并选好模型后重试。失败时**原文一字不动，临时会话也已彻底删除**。插件不会修改你的模型或登录配置。

**Q4：为什么有时候等了 30 秒没自动触发？**
正常保护机制在工作：你可能还在拼音选词中、切去了别的窗口（页面不可见）、刚自动优化过同一文本还没手动改过，或者你把「自动开」点成了「自动关」。这些情况下不自动触发是为了不打扰你、不浪费模型额度；随时可以点「立即优化」手动跑。

**Q5：第一次运行时安全软件拦截 PowerShell 脚本？**
zip 内全部是纯文本 `.ps1 / .js / .bat / .vbs`，没有可执行二进制、没有加壳混淆，源码就在仓库里可逐行对照。启动器只用系统自带 `powershell.exe` 和 .NET `ClientWebSocket` 连接本机 `127.0.0.1` 调试端口。如你的组织策略禁用了本地脚本，请在确认信任后按你自己的 PowerShell 策略运行 `launcher.ps1`。

---

## 五、测试与验证摘要（已在官方原版 1.7.2 与 1.8.0 实测）

### 1. 官方文件零改动证据（SHA256 前后完全一致）

测试全程直接运行从官方安装包原样解出的 `Kimi Code.exe`，仅以 `--user-data-dir` 和 `KIMI_CODE_HOME` 指向 F 盘隔离目录避免污染测试机个人配置：

| 官方版本 | 官方 `resources/app.asar` SHA256（测试前 = 测试后） | 结果 |
| --- | --- | --- |
| 官方原版 **1.7.2** | `d7f4c28aece75e26ac78eb8492612fe5603084ee305eb22aa8bf404404c46241`（大小 26,956,642 字节） | **完全一致，未改动** |
| 官方原版 **1.8.0**（上游当前最新 `kimi-code-desktop@1.8.0`） | `f10beae65acc6e72e4188c55369b9221f91aba858be4d52e8a884688aafce82f`（大小 27,119,937 字节） | **完全一致，未改动** |

测试结束后两个客户端均通过 CDP `Browser.close` 优雅退出（退出码 `0`），守护进程响应 `stop.flag` 正常退出（退出码 `0`），系统无残留 `Kimi Code` 进程。

### 2. 真实官方服务端链路（未 Mock，直接打真服务端）

在官方原版页面内直接调用本机 `kimi_origin` 的 `/api/v1` 接口（鉴权由官方主进程自动注入，跨域预检由官方 CORS 放行）实测通过：

- 真实 HTTP 状态记录：
  - `POST /api/v1/sessions -> 200`
  - `PUT /api/v1/sessions/{id}/prompts/{pid} -> 200`
  - `POST /api/v1/sessions/{id}:wait -> 200`
  - `OPTIONS /api/v1/sessions/{id}:cancel -> 204`、`POST ...:cancel -> 200`
  - `POST /api/v1/sessions/{id}:delete -> 200`
- 测试机未登录模型，因此回合结束 `last_turn_outcome` 为 `'failed'`：插件正确给出友好提示（「模型回合执行失败（可能是未登录/未配置模型、模型服务暂时不可用或额度限制）」）、**输入框草稿一字未变**、临时会话被 `:cancel` + `:delete` 清理。
- 结束后回查 `GET /api/v1/sessions`：返回 **`total: 0`**，无任何「提示词优化」标题临时会话残留。

### 3. 模型输出与完整交互回归（CDP Fetch Mock 模型回合）

由于测试环境未登录模型、不消耗任何真实用户模型额度，模型回复内容由 CDP `Fetch` 域模拟返回（仅替换模型文本结果，会话管理以外的断言全部真实执行），**1.7.2 与 1.8.0 上均全部通过（`allPassed: true`）**：

1. 启动器首次自动注入成功（版本 `2.0.0-external`）；
2. 真实服务端临时会话全生命周期 HTTP 200 + 失败后原文不变 + 服务端 `total: 0` 零残留；
3. `M1` 手动智能模式：代码块包裹 JSON 容错解析、忽略 `reasoning` 项只取助手正文、读取模型名正确、`permission_mode='manual'`、`callerKind='vscode'`、临时会话 `deleted=true`、回填后**未自动发送**；
4. `M1` `Ctrl+Z` 按一次即撤销回原文；
5. `M1` 点「还原」恢复原文且按钮随即隐藏；
6. `M2` `append` 模式指令下发正确（含 `<user_draft>` 原文标签与补充模式特征）；
7. `M2` `rewrite` 模式指令下发正确（重写模式特征）；
8. `M3` 优化中按 `Esc` 取消：发送 `:cancel`、临时会话全部 `deleted`、草稿保持不变；
9. `M3` 平时（非优化中）按 `Esc` 完全透传冒泡到页面监听器；
10. `M4` 优化刚完成用户立即继续打字（无竞态窗口）：用户新文字完整保留、不被吞掉，「还原」按钮立即隐藏；
11. `M5` 自动开关关闭/开启均生效；开启后空闲（测试设为 5s）自动触发并回填；额外再等 7 秒不重复触发（`submitsDuringExtra7sWait: 0`）；草稿仍在输入框未被发送；
12. `neverAutoSent`：全部 prompt 提交 **100% 发往临时会话，发往非临时会话次数 = 0**；所有临时会话（8 个）最终 `deleted` 均为 `true`；
13. `M6` 页面强制刷新（`Page.reload`）后守护 3 秒内自动检测丢失并补注入成功。

---

## 六、旧版存档（不推荐 · 会把客户端锁定在 1.7.2）

> **再次警告**：本节所有产物都绑定官方 **1.7.2** 的程序文件或源码 commit。仅为存档与审查保留，**新用户与想跟随官方更新的用户请勿下载使用**。旧版 Release 页面也已加上同样的警告并附上了新的外挂包方便直接切换。

### 1. 旧版包含什么（全部来自旧 Release `v1.7.2-promptopt.1`）

- `KimiCode-PromptOptimizer-Plugin-1.7.2.zip`（约 18 MB 覆盖包）：替换 `resources/app.asar` + `resources/desktop-dist` 为带插件的 1.7.2 版本。
- `KimiCode-1.7.2-win-x64.exe`（约 148 MB 定制安装包）与 `KimiCode-1.7.2-win-x64-portable.zip`（约 204 MB 免安装包）：本身就是 1.7.2 客户端。
- `kimi-code-prompt-optimizer.patch` 与 `patches/`、`scripts/`、`plugin-overlay/`：源码补丁与一键构建脚本，基于官方 commit `33e51cc68f9a2ed4e019ea5d4fcd4088dc2abff7`（`v1.7.2`）。用它自行构建出来的客户端同样就是 1.7.2，不属于「跟随官方最新版」的方案。

### 2. 如果你已经装过旧覆盖包 / 定制包，怎么干净切回官方最新版 + 外挂式？

**情况 A：装的是 18 MB 覆盖包（`KimiCode-PromptOptimizer-Plugin-1.7.2.zip`）**

1. **完全退出 Kimi Code**（包括右下角托盘图标 → 右键退出，确认任务管理器里没有 `Kimi Code`）。
2. 用旧覆盖包里的 **`RESTORE-OFFICIAL.bat`** 还原（或用本仓库 [`plugin-overlay/RESTORE-OFFICIAL.bat`](plugin-overlay/RESTORE-OFFICIAL.bat) / `restore.ps1`）：
   - 脚本会先严格校验备份 `resources/prompt-optimizer-backup/app.asar` 的 SHA256 等于官方 1.7.2 原版哈希 `d7f4c28a…46241` 才执行覆盖，恢复后自动删除备份目录；**登录态、历史会话与个人配置都不受影响**。
   - 若提示找不到备份，也可以直接去官方渠道下载**官方最新版安装包**覆盖安装，同样会把 `app.asar` 等全部替换回官方原版。
3. 打开官方 Kimi Code，让它正常升级到最新官方版（或直接用官方最新安装包覆盖安装），确认关于页版本号已是官方最新版本。
4. 之后只用本 README 第一节的**外挂式 zip** 启动即可，再也不用碰任何覆盖包。

**情况 B：装的是定制安装包 `KimiCode-1.7.2-win-x64.exe` 或用了免安装包**

- 免安装包：直接退出并删除解压目录即可（它从未覆盖你的官方安装目录）。
- 定制安装包：去官方渠道下载**官方最新版安装包**直接覆盖安装（个人登录与配置存在用户数据目录，常规覆盖安装不会清掉；重要会话如有顾虑可先备份用户数据目录）。装完确认版本号已不是 1.7.2，再使用外挂式即可。

---

## 七、SHA256 校验

`KimiCode-PromptOptimizer-External.zip`：

```text
7e335b0dd0587537dac697eb648786a1bc591593705be71768467effe88e1aaa  KimiCode-PromptOptimizer-External.zip
```

Windows 校验命令（PowerShell 或 CMD 均可）：

```text
certutil -hashfile KimiCode-PromptOptimizer-External.zip SHA256
```

包内每个文件单独的 SHA256 见压缩包内的 `SHA256SUMS.txt`（对应 zip 内的 CRLF 字节内容；若单独下载 raw 文本为 LF 行尾，请按文本内容审查或直接校验 Release zip 整体哈希）。

## 八、仓库目录结构

```text
external-plugin/        ★ 当前唯一推荐：外挂式全部源码（launcher.ps1 / inject.js / bat / vbs / 使用说明.txt）
docs/                   效果图（external-*.png 为外挂版真实截图，其余为早期旧版存档截图）
plugin-overlay/         【存档·锁1.7.2】旧覆盖包安装与官方还原脚本（RESTORE-OFFICIAL.bat 仍可用于恢复官方文件）
patches/                【存档·锁1.7.2】1.7.2 源码补丁
scripts/                【存档·锁1.7.2】旧源码补丁应用/回滚与构建脚本
README.md               本说明
SHA256SUMS.txt          发布产物哈希清单
```

## 九、许可证与免责声明

- 上游 Kimi Code 官方仓库为 MIT License（见 `LICENSE`）。
- 本项目为第三方社区工具，与 Moonshot AI 官方无隶属关系。外挂式不修改官方文件、不分发官方二进制；官方客户端及其升级服务均归官方所有。
