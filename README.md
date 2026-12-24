# Kimi Code 桌面端「提示词优化器」（Prompt Optimizer for Kimi Code Desktop）

> **在 Kimi Code 桌面端输入提示词后，30 秒无继续输入，自动用当前会话模型优化并补充到输入框；也可手动一键优化。支持「智能 / 补充 / 重写」三种模式、一键还原、`Ctrl+Z` 单次撤销、`Esc` 取消，绝不自动发送。**

> **适配对象说明**：本项目适配的是 **Kimi Code 官方桌面客户端（Kimi Code Desktop，Electron 应用，`Kimi Code.exe`）**，基于官方开源仓库 [`MoonshotAI/kimi-code`](https://github.com/MoonshotAI/kimi-code)（版本 **1.7.2**，基线 commit `33e51cc68f9a2ed4e019ea5d4fcd4088dc2abff7`）源码定制。
> **不是 VS Code 扩展，也不修改 `apps/vscode`。** 官方仓库是一个 monorepo（同时包含 `apps/desktop` 桌面端和 `apps/vscode` 扩展目录），本项目所有改动都在桌面端共用的 `packages/` 与 `apps/desktop` 运行链路里。

## 效果预览（Kimi Code 桌面端真实运行截图）

> 以下全部截图均来自打包后的 **Kimi Code 桌面端（`Kimi Code.exe`）真实运行窗口**（标题栏 `Kimi Code`、主标志 `KIMI〈Code〉`），在干净的隔离环境（未登录任何账号，无隐私数据）中截取。
> 其中「优化完成回填」的几张图，演示文案通过拦截本地 `/prompt-optimization` 接口模拟模型返回，**输入框 diff 回填、摘要提示条、明细标签展开、「还原原文」等全部界面与编辑器链路均为客户端真实逻辑运行结果**（未联网调用模型）。

### 1. 智能模式（smart）优化完成并自动回填后

输入原稿：
`帮我看看登录接口为什么响应慢，顺便把超时和报错处理也加上`

AI 优化后直接回填到输入框（不发送），上方出现摘要提示条与「还原原文」，展开「明细」可看到每一处改动属于 **补充 / 重写 / 新增**：

![智能模式优化回填与明细展开](docs/screenshot-smart-applied.png)

整窗效果（完整 Kimi Code 桌面端主窗口 + 优化回填后的输入框）：

![Kimi Code 桌面端智能模式优化完成整窗图](docs/screenshot-smart-applied-window.png)

### 2. 补充模式（append）：原文一字不改，只在末尾追加

工具栏模式胶囊切到 **「补充」** 后，原文完整保留在第一行，模型认为需要补充的排查范围、超时参数、错误码规范和验收标准自动追加在下方：

![补充模式：保留原文并在末尾追加](docs/screenshot-append-applied.png)

### 3. 重写模式（rewrite）：按结构整段重写

工具栏模式胶囊切到 **「重写」**（胶囊变蓝高亮）后，整段重写为带量化目标、分点要求和验收标准的结构化任务说明：

![重写模式：整段结构化重写](docs/screenshot-rewrite-applied.png)

> 三种模式回填后都可以 **点「还原原文」一键拿回优化前的原稿**，或者在刚优化完还没继续打字时按一次 **`Ctrl+Z`** 撤销整次优化；按 **`Esc`** 可取消正在进行的优化，**绝不自动发送**。

### 4. 30 秒无输入自动倒计时

![Kimi Code 桌面端整体效果](docs/screenshot-desktop.png)

输入提示词后底部工具栏「自动」胶囊上出现实时秒数倒计时（下图 `28` 表示距离自动优化还剩 28 秒，每敲一个字都会重新从 30 秒计起）：

![输入框工具栏倒计时特写](docs/screenshot-composer.png)

---

## 一、怎么安装 / 怎么「载入」这个插件

### 先说明：为什么不能直接用 `/plugins install` 载入？

很多人第一反应是放到 Kimi Code 的 `/plugins` 插件管理器里安装。这里要如实说明：

Kimi Code 内置的插件包机制（`kimi.plugin.json`）**只支持打包 Skills（技能）、Agents、自定义斜杠命令、Hooks、MCP servers 和系统提示词注入**。官方插件文档与源码（`manifest.ts`）明确写了 `inject`、`tools` 等运行时注入字段**不支持、会被忽略**——**原生插件没有改桌面端输入框 UI、加工具栏按钮、监听输入框空闲或局部回填文本的接口**。

所以本项目做的是 **Kimi Code 桌面端的定制补丁 / 定制客户端**，不能作为一个空壳 `kimi.plugin.json` 放进 `/plugins` 里用（硬放进去只会显示一个什么效果都没有的插件）。

请按下面几种正确方式任选一种载入使用（**已经装了官方 Kimi Code 1.7.2 的人，直接用「方式 A」**）：

| 你的情况 | 推荐方式 | 下载体积 | 操作成本 |
| --- | --- | --- | --- |
| **电脑上已经有官方 Kimi Code 1.7.2（最常见）** | **方式 A：插件覆盖包（只换 2 个资源文件，不重装客户端）** | **约 18 MB** | 解压 → 双击 `INSTALL.bat`，10 秒搞定，可一键还原 |
| 没装过 / 不想动官方安装目录 | **方式 B：下载完整定制客户端**（安装包或免安装 zip） | 141 MB / 194 MB | 安装或解压运行 |
| 想审查代码 / 自己编译 / 其他平台 | **方式 C：把源码补丁打到官方源码自行构建** | 补丁 184 KB | 打补丁 + 跑一键构建脚本 |

---

### 方式 A：插件覆盖包（已经装了官方 Kimi Code 1.7.2 的人用这个，推荐）

**它只替换你已有官方 Kimi Code 里的两个已编译资源文件**（`resources/app.asar` 和 `resources/desktop-dist`），**不需要重装 141 MB 的 Kimi Code**，也不动你的登录态、历史会话、模型设置。

1. 打开 [Releases 页面](https://github.com/asf9sf/kimi-code-prompt-optimizer/releases/latest)，下载
   **`KimiCode-PromptOptimizer-Plugin-1.7.2.zip`**（约 **18 MB**）。
2. **完全退出 Kimi Code**（注意托盘图标 → 右键 → 退出）。
3. 把 zip **全部解压**到任意目录（不要在压缩软件里直接双击运行），然后双击目录里的 **`INSTALL.bat`**。
   - 脚本会自动查找你的 Kimi Code 安装目录、校验版本确实是官方 1.7.2 原版、把官方文件备份到 `resources\prompt-optimizer-backup\` 后再覆盖。
   - 找不到目录时手动指定：`INSTALL.bat -InstallDir "D:\你的\Kimi Code 安装目录"`。
   - Windows 弹出“无法验证发布者”提示时点「仍要运行」即可（脚本无联网、无后台行为，`.bat` 与 `.ps1` 都是纯文本可自行查看）。
4. 重新打开 Kimi Code，输入框底部出现 **「✨ 智能」「● 自动」「优化」** 三个胶囊按钮即生效。
5. **还原官方版**：退出 Kimi Code，双击同目录下的 **`RESTORE-OFFICIAL.bat`**，从自动备份恢复官方原版文件。
   - 如果备份目录被删，用官方 1.7.2 安装包覆盖安装一次也能回到官方版（聊天记录与登录态不受影响）。

> 适用版本与注意：本覆盖包**严格适配官方 Kimi Code 1.7.2**，安装脚本会校验目标机器的版本号与 `app.asar` 原始哈希，**版本不符（例如已升级到 1.8.0）会拒绝覆盖**，不会弄坏客户端。Kimi Code 自动更新后本插件会失效变回官方界面，这是正常现象；需要重新构建对应新版本的覆盖包。
> 原理：官方 1.7.2 客户端没有开启 Electron 的 asar 完整性校验（`EnableEmbeddedAsarIntegrityValidation = 0`），因此替换这两个资源文件可以正常工作（已实测通过）。

---

### 方式 B：下载完整定制客户端（没装过官方版的用这个）

#### 方式 B1：Releases 预编译安装包（装上即生效）

1. 打开本仓库的 Releases 页面：
   **<https://github.com/asf9sf/kimi-code-prompt-optimizer/releases/latest>**
2. 下载 `KimiCode-1.7.2-win-x64.exe`（约 141 MB）。
3. **先退出正在运行的官方 Kimi Code 桌面端**，然后双击运行该安装包。
   - 它的应用 ID 与官方正式版一致（`com.kimi.code.desktop`），会直接覆盖升级官方 1.7.2，**保留你的登录状态、历史会话和模型设置**。
4. 打开 Kimi Code 桌面端，进入任意会话（或新建会话）。
5. **确认已载入成功**：看输入框底部工具栏，出现 **「✨ 智能」「● 自动」「优化」** 三个按钮就是生效了。
6. **试一下**：在输入框输入一句需求（至少 8 个字，例如 `帮我看看登录接口为什么慢`），**不要按回车**：
   - 要么等着「自动」按钮上的倒计时从 30 秒归零，它会自动调用你当前选中的模型优化并回填；
   - 要么直接点一下「优化」按钮立刻优化。
   - 优化只改输入框文字，**绝不会替你按发送**。

> **关于 Windows 蓝色拦截提示（SmartScreen）**：安装包没有购买商业代码签名证书，首次运行若弹出「Windows 已保护你的电脑」，点击 **「更多信息」→「仍要运行」** 即可。不放心预编译包的用户可以直接用 [方式 C](#方式-c把补丁载入官方源码自行构建) 自己审查补丁并从官方源码编译。

---

#### 方式 B2：免安装 zip 绿色版（不覆盖官方安装）

1. 从同一个 [Releases 页面](https://github.com/asf9sf/kimi-code-prompt-optimizer/releases/latest) 下载 `KimiCode-1.7.2-win-x64-portable.zip`（约 194 MB）。
2. 退出官方 Kimi Code，把 zip 解压到任意目录（建议非 C 盘）。
3. 双击解压目录里的 `Kimi Code.exe` 运行，输入框出现三个胶囊按钮即成功。
4. **卸载**：退出程序后直接删除整个解压目录即可。

> 注意：免安装版与官方版共用同一个 Electron 用户配置目录（登录态互通）。**请不要同时运行官方版和本定制版**。

### 如何卸载 / 恢复到官方原版？

- 直接用官方原版 Kimi Code 1.7.2 安装包重新安装覆盖一次即可（个人数据与登录不受影响）。
- 官方原版下载地址：<https://www.kimi.com/code> 或官方仓库 Release。

---

### 方式 C：把补丁「载入」官方源码自行构建

适合想自己看代码、改参数，或者不使用预编译包的用户。

#### 前置环境

- Windows（本文脚本针对 Windows；核心补丁代码本身跨平台，但 Mac/Linux 未实测）
- **Git for Windows**（自带 `git.exe` 与 `bash.exe`）
- **Node.js >= 24.16** 与 **pnpm 10.33.0**
- 不需要 MSVC C++ 编译器（`node-pty` 自带 N-API 预编译原生模块，一键脚本会自动跳过需要 MSVC 的截图浮层辅助程序）

#### 3.1 手动用 `git apply` 载入补丁

```bash
# 1) 克隆官方源码并切到本补丁验证过的基线 commit（务必切到这个 commit，其他版本可能有冲突）
git clone https://github.com/MoonshotAI/kimi-code.git
cd kimi-code
git checkout 33e51cc68f9a2ed4e019ea5d4fcd4088dc2abff7

# 2) 下载补丁并应用（二选一）
# 方法 A：直接下载本仓库补丁文件
curl -L -o kimi-code-prompt-optimizer.patch \
  https://raw.githubusercontent.com/asf9sf/kimi-code-prompt-optimizer/main/patches/kimi-code-prompt-optimizer.patch
git apply --check kimi-code-prompt-optimizer.patch
git apply kimi-code-prompt-optimizer.patch

# 方法 B：clone 本仓库后使用带幂等与冲突保护的脚本（Windows CMD 下也可运行 scripts\apply-patch.bat）
bash /path/to/kimi-code-prompt-optimizer/scripts/apply-patch.sh "$(pwd)"
```

#### 3.2 载入后怎么跑起来（两种选择）

**选择 A：开发模式直接运行桌面端（免打包，适合先试用）**

> 注意：不要直接跑 `pnpm run dev`——它的 `predev` 钩子会用 MSVC `cl.exe` 编译截图辅助工具，没装 Visual Studio C++ 工具链的机器会失败。请按下面命令直接跑底层 dev 脚本：

```bash
# 在 kimi-code 仓库根目录执行（--ignore-scripts 避免原生模块重编）
pnpm install --frozen-lockfile --ignore-scripts
cd apps/desktop

# 手动补齐 Electron 二进制与内置 windows-bash（ignore-scripts 跳过了它们的下载脚本）
node node_modules/electron/install.js
node scripts/prepare-windows-bash.mjs

# 启动开发模式桌面端（自动起 vite 渲染层 + tsdown 主进程 + Electron 窗口）
node scripts/dev.mjs
```

如果 Electron 窗口里输入框下方能看到「智能 / 自动 / 优化」，就说明补丁已经成功载入运行。

**选择 B：一键打包成 Windows 安装包（全自动处理依赖、缓存、打补丁）**

本仓库自带的 `scripts/build-desktop.sh` / `.bat` 会自动：克隆官方源码到非 C 盘目录 → 切到基线 commit → 打补丁 → 准备 Node24/pnpm/Electron/内置 bash → 跳过需要 MSVC 的组件 → 打包 NSIS 安装包。

在 CMD / PowerShell 或 Git Bash 中运行（clone 本仓库后）：

```bat
REM CMD / PowerShell（双击或命令行运行均可）
scripts\build-desktop.bat
```

```bash
# Git Bash
bash scripts/build-desktop.sh
```

常用环境变量（均有非 C 盘默认值，且脚本强制拒绝 C 盘路径）：

| 变量 | 默认值 | 说明 |
| --- | --- | --- |
| `KIMI_SRC_DIR` | `F:/jubensha2/src/kimi-code-prompt-opt` | 官方源码克隆/构建目录（非 C 盘） |
| `KIMI_BUILD_CACHE` | `F:/jubensha2/.cache/kimi-prompt-opt-build` | 所有依赖、pnpm store、Electron 缓存、`TEMP/TMP` 根目录（非 C 盘） |
| `WIN_TARGETS` | `nsis` | electron-builder 打包目标，例如设为 `"nsis zip"` 同时产出 zip |
| `SKIP_PNPM_INSTALL` | `0` | 依赖已装好且目录不变时设为 `1` 可加速重复打包 |

打包完成后产物在 `<KIMI_SRC_DIR>/apps/desktop/dist-app/` 下。

#### 3.3 卸载补丁（回滚官方源码）

如果补丁未被手工二次修改，可干净回滚并清除新增文件：

```bash
bash scripts/revert-patch.sh /path/to/kimi-code
# 或 CMD: scripts\revert-patch.bat "你的源码路径"
# 或纯 git 命令（在源码仓库根目录）：git apply -R /path/to/kimi-code-prompt-optimizer.patch
```

如果打补丁后你又手动改过这些文件导致无法干净反向 apply，回滚脚本会拒绝强滚并给出提示，避免误删你的修改。

---

## 二、功能与使用说明

### 1. 输入框工具栏的三个按钮

| 控件 | 默认值 | 说明 |
| --- | --- | --- |
| **「✨ 智能」胶囊** | `智能`（smart） | 点击循环切换模式：**智能 → 补充 → 重写**，选择自动记忆 |
| **「● 自动」胶囊** | 开启 | 点击开关「30 秒无输入自动优化」；开启且计时中时按钮上显示实时倒计时秒数（30 → 1） |
| **「优化」胶囊** | 可用 | **立即**用当前会话模型优化（不必等 30 秒，关闭自动开关也能手动用）；优化中变为「取消」 |

### 2. 三种优化模式的区别

三种模式都不改变你的核心意图和技术选型、不编造不存在的文件路径/函数名/参数、原样保留 `@文件` 引用、URL、代码片段和命令，输出语言与草稿一致，并且**不会执行或回答你草稿里的指令**（防提示词注入）。

- **智能 `smart`（默认）**：AI **逐句自主判断**每一句怎么处理：
  - 已经清楚具体的句子 → 一字不改保留；
  - 方向明确但缺细节的句子 → 句内或紧随其后补充 1~2 个关键约束（不改掉原句主干）；
  - 含糊、有歧义、前后矛盾的句子 → 整句重写替换为明确可执行的指令；
  - 整段缺关键要素（如验收标准、验证方式）→ 末尾最多追加 3~4 条简短补充。
- **补充 `append`**：绝不改写或重排任何原句，只把缺失的背景、约束、边界、验收标准追加 3~5 条到必要位置；原稿已经很完整就直接返回原文。
- **重写 `rewrite`**：在完整保留意图的前提下重新组织整段语言和结构（自然分段，消除口语重复和歧义）。

### 3. 撤销、还原与明细

- **优化成功后**：输入框上方出现一条结果栏，显示一句话摘要，以及三个操作：
  - **明细 / 收起**：展开最多 5 条具体改动说明，按 `补充`（句内填充）、`重写`（整句重写）、`新增`（末尾追加）分类标注。
  - **还原原文**：一键恢复为本次优化前的原文，并设置防循环保护（不会马上又自动改回去）。
    - 小提醒：如果优化后你又手动加了字，点「还原原文」会整体恢复到优化前的原文。
  - **×**：只收起提示条，保留优化后的文字。
- **`Ctrl+Z`**：优化作为一个独立的撤销步写入编辑器历史。刚优化完还没继续打字时，按 **一次 `Ctrl+Z`** 即可一步撤销整次优化。如果你优化后又敲了字，`Ctrl+Z` 会先按正常编辑器逻辑撤销你刚敲的部分。
- **`Esc` / 「取消」**：优化进行中按 `Esc` 或点「取消」，前端立即中止等待，同时通知后端中断该次模型调用。优化过程中你只要继续敲键盘，也会自动取消在途请求，防止模型结果覆盖你新输入的文字。

### 4. 自动触发规则与防打扰（为什么有时候等 30 秒没反应？）

自动触发必须同时满足以下全部条件：

1. 「自动」开关开着。
2. 连续 **30 秒没有任何输入**（每敲一个字都会重置为 30 秒重新倒计时）。
3. 文本去掉首尾空白后 **≥ 8 个字**。
4. 总长度 **≤ 12,000 字符**。
5. **不以 `/`（斜杠命令）或 `!`（shell 命令）开头**。
6. 不在输入法候选组合输入中（拼音还没上屏时不计时，上屏后才重新计 30 秒）。
7. 输入框上方的 `/` 菜单、`@` 提及菜单、附件菜单等弹窗都没有展开。
8. 窗口处于可见状态（最小化或切到后台标签页会暂停，切回来重新计 30 秒）。
9. 位于**主会话输入框**（侧边聊天 Side Chat 不支持，避免打扰子对话），且不处于禁用提交/会话启动中状态。
10. 不命中防循环保护：
    - 自动优化成功后，对「原文」和「优化后的文本」都做了指纹记录——只要你手动改回原文或按 `Ctrl+Z` 撤回，不会马上又自动改回去；直到你做出新的修改、切换模式/模型或发送消息后才重新武装。
    - 点「还原原文」也会写入防循环指纹并清掉倒计时。

**失败不打扰**：自动优化时如果遇到网络抖动、模型超时或返回格式问题，会**静默放弃本次自动优化**，不弹错误条、不修改你的原文。手动点「优化」遇到错误才会在输入框上方显示中文错误原因（如「提示词优化超时，请重试」「模型返回格式无法解析，请重试」）。

### 5. 模型与隐私说明

- **只用当前会话模型**：使用你在 Kimi Code 模型菜单里当前选中的模型，以及软件已有的 provider 登录凭据；不需要另填 API Key 或 Base URL。若指定模型不可用会依次回退到全局默认模型、目录首个别名。
- **不污染会话**：优化请求是独立的单次模型调用，不创建会话、不写入对话历史、不带任何工具（`tools: []`），日志对请求体做脱敏处理（`sensitive: true`）。
- 不传自定义 `temperature`；思考档位自动取该模型支持的最低非关闭档（减少等待时间与 token 消耗），输出上限不超过 8192 token。
- 后端模型调用 deadline 为 **45 秒**，前端 HTTP 超时为 **60 秒**；结果返回前会再次检查你这段时间有没有改过文字或切换会话，有变化则丢弃结果，绝不覆盖你的新输入。
- 「自动开关」与「模式」保存在浏览器本地存储 `kimi.promptOptimization.settings.v1`，下次启动自动恢复。

---

## 三、常见问题（FAQ）

1. **安装后打开没看到「智能 / 自动 / 优化」按钮？**
   - 先确认当前看的是主会话输入框（不是侧边聊天面板），且官方进程已完全退出后再安装的。
   - 确认工具栏是否太窄被折叠：把窗口拉宽一点看看。
2. **为什么敲了字倒计时在走，到 0 却没调用模型？**
   - 检查是不是少于 8 个字、以 `/` 或 `!` 开头、拼音输入法还在候选中、或者刚才自动优化完你一直没改内容（防循环）。
3. **提示「当前会话模型不可用，请先在模型菜单中选择模型」？**
   - 先在输入框附近的模型选择菜单里确认已登录并选中了一个可用模型（例如 Kimi 官方模型），再点「优化」。
4. **提示「模型返回格式无法解析，请重试」？**
   - 代码对模型输出做了 JSON 提取与纯文本兜底，并拒绝写入残缺 JSON 片段，偶尔模型输出不稳定时会触发。手动重试一次通常即可；自动模式下遇到会直接跳过不乱写。
5. **在 VS Code 或 Kimi Code 内置终端里跑 `node scripts/dev.mjs` 报 `bad option` 或启动异常？**
   - 某些 Electron 系 IDE 的终端会默认注入 `ELECTRON_RUN_AS_NODE=1`，导致 `electron` 被当成 Node 解释器运行。请先清除该变量再启动：
     - CMD：`set ELECTRON_RUN_AS_NODE=` 然后 `node scripts/dev.mjs`
     - PowerShell：`Remove-Item Env:ELECTRON_RUN_AS_NODE -ErrorAction SilentlyContinue` 然后 `node scripts/dev.mjs`
     - Git Bash：`unset ELECTRON_RUN_AS_NODE` 然后 `node scripts/dev.mjs`
6. **Mac / Linux 能用吗？**
   - 本次预编译安装包只提供并实测了 **Windows x64**。补丁改的 `agent-core-v2`、`kap-server`、`app-client`、`app-composer`、`Composer.vue` 都是跨平台代码，Mac/Linux 用户可自行 clone 官方对应 commit 后 `git apply` 补丁并自行构建桌面端（未在 Mac/Linux 实测，遇到问题欢迎提 Issue）。
7. **官方 Kimi Code 升级新版本后这个补丁还能直接用吗？**
   - 本补丁严格针对 `v1.7.2`（commit `33e51cc`）编写和测试。官方更新后 `Composer.vue` 等文件如有变动，直接 `git apply` 可能会报冲突。欢迎在本仓库提 Issue 说明版本号。

---

## 四、实现原理与仓库结构

```text
├── README.md                                  # 本文档
├── LICENSE                                    # MIT 许可证（含上游 Moonshot AI 版权声明）
├── SHA256SUMS.txt                             # 仓库内文件 SHA256
├── docs/
│   ├── screenshot-desktop.png                 # Kimi Code 桌面端整体运行截图
│   └── screenshot-composer.png                # 输入框与倒计时按钮特写
├── patches/
│   └── kimi-code-prompt-optimizer.patch       # 完整 git 补丁（19 改 + 12 新 = 31 文件）
├── plugin-overlay/                            # 方式 A 插件覆盖包的安装/还原脚本源文件（透明可审查）
│   ├── INSTALL.bat / install.ps1              # 自动定位、版本+哈希双校验、备份原文件后覆盖
│   ├── RESTORE-OFFICIAL.bat / restore.ps1     # 一键从备份还原官方 1.7.2 原版文件
│   └── 使用说明.txt                           # 覆盖包内说明（含原理与限制）
└── scripts/
    ├── apply-patch.sh / .bat                  # 应用补丁脚本（幂等、带冲突检查）
    ├── revert-patch.sh / .bat                 # 安全回滚脚本（防误删手工改动）
    └── build-desktop.sh / .bat                # 一键从官方源码克隆、打补丁、构建 Windows 安装包
```

### 方式 A 覆盖包的原理（下载体积只有 18 MB 的原因）

- 官方 1.7.2 的 `resources/app.asar` 与本插件版只差 `out/main.cjs`、`out/preload.cjs` 两处（后端 prompt-optimization 路由注册），`resources/desktop-dist/` 是带三按钮/明细/还原的渲染层产物。
- `Kimi Code.exe` 的 Electron fusebox 里 `EnableEmbeddedAsarIntegrityValidation = 0`、`OnlyLoadAppFromAsar = 0`（已从 exe fuse 字节确认），没有开启 asar 完整性校验，所以只替换 `app.asar` + `desktop-dist` 就能正常生效——已用官方 1.7.2 解包副本完整实测：覆盖后启动插件出现，`RESTORE-OFFICIAL.bat` 可还原。
- 安装脚本只接受「官方 1.7.2 原版 app.asar 哈希 `d7f4c28a…`」的目标，重复安装会提示已装过，文件被动过会拒绝覆盖，避免弄坏已有客户端；官方升级到 1.8.0 后自动失效（脚本会校验版本号拒绝覆盖）。

### 技术链路

- **核心优化服务（`packages/agent-core-v2`）**：新增 `promptOptimization` feature，通过 `IProviderCatalogService` 调当前会话模型生成严格 JSON（`optimized` / `summary` / `changes`），带宽容 JSON 提取和防残缺 JSON 的纯文本兜底解析，45 秒 deadline 与取消管理。
- **本地接口层（`packages/kap-server`）**：新增 `POST /api/v1/prompt-optimization` 和 `POST /api/v1/prompt-optimization/cancel` 两个 REST 接口，客户端 HTTP 断开时自动取消后端模型调用；仅新增接口，`apiLevel` 仍为 2，已同步刷新 `openapi.json` 与契约哈希测试。
- **客户端控制与 API（`packages/app-core`、`packages/app-client`）**：HTTP 客户端标记 `sensitive: true` 脱敏日志、路由到本地内嵌 server；新增 `createPromptOptimizationController` 状态机（倒计时、IME/弹窗/可见性守卫、竞态与取消、防循环、反向 hunk 还原、localStorage 持久化）。
- **富文本局部回填（`packages/app-composer`）**：新增基于行的 LCS `computeTextHunks`（纯函数）与 `buildTextHunksTransaction`，通过 ProseMirror 单次事务只替换变化的文本块——未改动的 `@文件` 胶囊保持原 DOM 节点不动；若 hunk 落在 mention 胶囊原子节点内部则整体原子拒绝写入，不写半截；用 `closeHistory` 隔离为一次撤销组支持单次 `Ctrl+Z` 撤回。
- **界面（`packages/app-components` / `packages/app-i18n`）**：在 `Composer.vue` 工具栏嵌入三个胶囊按钮与结果/明细/错误提示条，支持 `Esc` 取消；内置中英文案，跟随界面语言自动切换。

---

## 五、测试与质量验证摘要

全部改动在上游 `33e51cc` 上完成了以下验证：

- **新增测试 87 例全部通过**：核心优化与解析逻辑 34 例、前端 30s 控制器状态机 21 例、文本 hunk 计算 21 例、编辑器事务/撤销重做/胶囊保留 3 例、REST 路由校验与断连取消 8 例。
- **回归测试**：相关模块共 35 个测试文件合并运行（`--maxWorkers=4 --testTimeout=30000`）**685/685 用例全部通过**。
  - 注：上游已有的 `packages/app-client/test/client-api.test.ts` 有一条 `await import('../src/client/useKimiWebClient')` 未自定义 timeout（默认 5s），该动态 import 在上游原版冷加载耗时就在 4.3~5.0s 之间。交替 A/B 实测（各 4 轮默认 5s 超时）：未打补丁原版第 1 轮即 5006ms 超时失败（中位数 4571ms），含补丁版 4/4 全过（中位数 4424ms），属上游测试固有边界耗时而非补丁回归；自行跑测试加 `--testTimeout=30000` 即可。
- **类型检查与门禁**：`agent-core-v2` / `kap-server` / 桌面端主进程 `tsc`、渲染层 `vue-tsc` 均 0 错误；oxlint ratchet 及仓库其余 11 项边界/注释/依赖门禁全部通过。
- **安装包核验**：已解包检查确认编译产物包含新 REST 路由、渲染层模式代码、`node-pty` 的 `pty.node` 和内置 `windows-bash`，并实际启动桌面端验证了工具栏按钮与 30 秒倒计时功能正常。

### 关于 `screenshot-window-list.exe` 的说明

本次预编译包构建机没有安装 MSVC C++ 工具链，因此未包含上游截图浮层的辅助程序 `screenshot-window-list.exe`（上游对此有日志告警降级）。**它只影响 Windows 截图浮层的原生窗口贴边定位细节，完全不影响提示词优化器、终端、对话等任何功能**。你用自己的机器运行 `scripts/build-desktop` 时，若本机装有 MSVC，脚本会自动编译并打入。

---

## 六、SHA256 校验（核对下载的安装包）

下载后可在 PowerShell 执行 `Get-FileHash -Algorithm SHA256 文件路径` 核对以下哈希：

```text
KimiCode-1.7.2-win-x64.exe
  sha256: c1ae25c7245697e5c983474347f69ccc60f564e62a398dad186316f68ae51e8f

KimiCode-1.7.2-win-x64-portable.zip
  sha256: 98d84fd90f31a3066fd889227e13364968c33805b8b4a1791dd867e3b9b8d6ea

kimi-code-prompt-optimizer.patch
  sha256: f3ba3d833470de040ccc738d0d87cd7b1d5b46972065165b3601b4f7af868ed1
```

Git Bash / Linux 用户也可直接下载 Release 中的 `SHA256SUMS-release.txt` 后执行 `sha256sum -c SHA256SUMS-release.txt` 批量校验。

---

## 七、许可证与免责声明

- 本项目的补丁修改与脚本采用 **MIT License**（见 [LICENSE](LICENSE)）。
- 上游软件 Kimi Code 版权归 **Moonshot AI** 所有，同样基于 MIT License 开源。预编译安装包中包含上游第三方开源组件（Electron、node-pty 等），其版权与许可归各自权利人所有。
- 本项目是**社区个人定制的非官方修改版**，与 Moonshot AI 官方无关。使用预编译版本或修改源码产生的任何问题与 Moonshot AI 官方无关，请勿将本定制版的问题直接反馈给官方仓库；欢迎在本仓库提 Issue 反馈。

欢迎 Star、提 Issue 或 PR 改进！
