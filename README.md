# cclaude

**让 Claude Code 在不同终端窗口同时跑不同模型。**

> 搭配 [cc-switch](https://github.com/nicepkg/cc-switch) 使用。cc-switch 负责管理你的模型供应商，cclaude 负责让它们同时在线。

## 为什么需要它

你一定遇到过这个场景——

用 cc-switch 配好了 DeepSeek、智谱 GLM、小米 MiMo 三个供应商，想在三个终端窗口里同时跑。但切换供应商是全局生效的——切到 DeepSeek，所有窗口都变成 DeepSeek。想一边让 GLM 做代码审查，一边让 DeepSeek 做功能开发？做不到。

cc-switch 解决了"管理多个供应商"的问题，但留下了一个缺口：**同一时间只能激活一个供应商**。它是一个切换器，不是一个并行器。

cclaude 从 cc-switch 的数据库中读出你所有供应商的配置，为每个供应商生成一份独立的 Claude Code 配置目录，然后通过官方的 `CLAUDE_CONFIG_DIR` 环境变量隔离启动。不修改任何全局文件，不依赖 hack，不备份恢复。

效果：

```
终端 1:  cclaude deepseek    →  DeepSeek 在跑
终端 2:  cclaude zhipu       →  智谱 GLM 在跑
终端 3:  cclaude mimo        →  小米 MiMo 在跑
```

各跑各的，互不干扰，全局配置全程不被触碰。

**一句话总结：cc-switch 让你可以切模型，cclaude 让你可以在不同终端窗口同时跑不同模型。**

## 从 GitHub 下载后的完整安装流程

以下步骤面向第一次使用 cclaude 的 Windows 用户。安装只需要执行一次。

### 1. 安装并配置依赖

安装 cclaude 之前，电脑上需要准备好以下工具：

| 依赖 | 安装和配置要求 | 验证命令 |
|------|----------------|----------|
| **Git for Windows** | 从 [git-scm.com](https://git-scm.com/download/win) 安装，Git Bash 会随它一起安装 | `git --version` |
| **Python** | 从 [python.org](https://www.python.org/downloads/windows/) 安装；安装时建议勾选 **Add Python to PATH** | `python --version` 或 `py --version` |
| **Claude Code CLI** | 按 [Claude Code 官方文档](https://docs.anthropic.com/en/docs/claude-code/setup) 安装 | `claude --version` |
| **cc-switch** | 从 [cc-switch](https://github.com/nicepkg/cc-switch) 安装，并在其中添加至少一个 Claude 供应商 | 见下面的检查命令 |

打开 PowerShell，依次执行：

```powershell
git --version
python --version
claude --version
Test-Path "$HOME\.cc-switch\cc-switch.db"
Test-Path "$HOME\.claude\settings.json"
```

前三条命令应显示版本号，最后两条命令应显示 `True`。如果 `python --version` 找不到命令，可以改用 `py --version`。

如果 `cc-switch.db` 不存在，请先启动 cc-switch，添加一个 Claude 供应商并将它激活。如果 `settings.json` 不存在，请先启动一次 Claude Code，或者在 cc-switch 中激活一个 Claude 供应商。

> cc-switch 中至少需要一个 `app_type='claude'` 的供应商，并且它的 `settings_config` 包含 `env` 字段。

### 2. 从 GitHub 下载并解压

1. 打开 cclaude 的 GitHub 项目页面。
2. 点击绿色的 **Code** 按钮，再点击 **Download ZIP**。
3. 下载完成后，右键 ZIP 文件，选择 **全部解压**。
4. 打开解压后的 `cclaude-main` 文件夹，确认里面能看到 `install.ps1` 和 `cclaude.sh`。

不要只在压缩包预览窗口中运行文件，必须先完整解压。

### 3. 在项目目录打开 PowerShell

在资源管理器中打开解压后的 `cclaude-main` 文件夹，点击顶部地址栏，输入 `powershell`，然后按回车。这样打开的 PowerShell 已经位于正确目录。

先确认安装文件存在：

```powershell
Get-ChildItem .\install.ps1, .\cclaude.sh
```

两行文件信息都能显示后，再继续安装。

### 4. 运行安装器

执行下面这条命令：

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\install.ps1
```

这条命令只为本次安装临时绕过脚本执行限制，不会修改系统的全局执行策略。安装器同时支持 Windows PowerShell 5.1 和 PowerShell 7，并会为本机已安装的版本分别注册 `cclaude` 命令。

安装脚本会自动完成以下检查和操作：

```
[1/6] Checking Python...       → 自动检测 py / python / python3，缺则报错
[2/6] Checking Git Bash...     → 检测 bash 是否可用
[3/6] Checking Claude Code...  → 检测 claude 命令是否可用
[4/6] Checking cc-switch...    → 检测 ~/.cc-switch/cc-switch.db 是否存在
[5/6] Installing script...     → 复制 cclaude.sh 到 ~/.cclaude/cclaude.sh
                                → 文件内容未变则跳过（Already up-to-date）
[6/6] Registering function...  → 在 PowerShell 5.1 和 7 各自的 profile 中注册命令
                                → 使用标记块安全更新，不重复添加
```

完成后自动执行首次同步，从 cc-switch 数据库读取所有供应商并生成独立配置目录。

> 以后在 cc-switch 中新增或修改了供应商，运行 `cclaude -s` 重新同步即可。

### 5. 打开新终端并验证

看到 `=== Setup complete ===` 后，关闭当前 PowerShell 窗口，再打开一个新的 Windows PowerShell 5.1 或 PowerShell 7 窗口，然后运行：

```powershell
cclaude -l
```

如果显示 cc-switch 中的供应商列表，说明安装成功。

如果不想关闭当前窗口，也可以手动重新加载 profile 后验证：

```powershell
. $PROFILE
cclaude -l
```

### 6. 启动 cclaude

安装完成后不需要再进入项目目录，也不需要重复运行 `install.ps1`。在任意目录打开 PowerShell，直接运行：

```powershell
cclaude
```

命令会显示供应商列表。输入编号并按回车，即可使用该供应商启动 Claude Code。

也可以跳过交互菜单，直接按供应商名称启动：

```powershell
cclaude deepseek
cclaude zhipu
```

以后每次使用时，只需要打开 PowerShell 并运行 `cclaude` 或 `cclaude <供应商名称>`，不需要保留下载目录，也不需要再次运行安装器。

## 使用

### 命令一览

| 命令 | 作用 |
|------|------|
| `cclaude` | 交互菜单选择供应商，选择后启动 Claude Code |
| `cclaude <名称>` | 模糊匹配供应商名称，直接启动（不弹菜单） |
| `cclaude -l` / `--list` | 列出所有可用供应商，不启动 |
| `cclaude -s` / `--sync` | 从 cc-switch 数据库重新同步所有供应商配置 |
| `cclaude -h` / `--help` | 显示帮助信息 |

### 交互模式

不带参数运行时进入交互选择：

```
$ cclaude
Available providers:
  1. Claude Official
  2. DeepSeek
  3. 火山
  4. Xiaomi MiMo
  5. Zhipu GLM (current)
Enter number [5]:
```

- 括号里的编号对应 cc-switch 中当前激活的默认供应商
- 直接回车 = 用默认供应商启动
- 输入编号 = 选对应供应商启动

### 快捷启动

通过名称模糊匹配，不区分大小写：

```powershell
cclaude deepseek       # 匹配 "DeepSeek"
cclaude zhipu          # 匹配 "Zhipu GLM"
cclaude 火山           # 匹配 "火山"
cclaude mimo           # 匹配 "Xiaomi MiMo"
```

匹配规则：
- 匹配到唯一一个 → 直接启动
- 匹配到多个 → 提示冲突，列出所有匹配的名称
- 匹配不到 → 报错，提示用 `cclaude --list` 查看可用名称

### 多终端并行

这是 cclaude 的核心能力——在不同终端窗口同时使用不同供应商，互不干扰：

```
终端窗口 1:  cclaude deepseek    → 使用 DeepSeek
终端窗口 2:  cclaude zhipu       → 使用 智谱 GLM
终端窗口 3:  cclaude mimo        → 使用 小米 MiMo
```

每个窗口独立运行，关闭后全局配置不受影响。

### 同步供应商变更

在 cc-switch 中新增或修改了供应商后，运行一次同步：

```powershell
cclaude -s
```

会重新从数据库读取所有供应商并更新对应的配置目录。

## 工作原理

### 核心机制：CLAUDE_CONFIG_DIR

Claude Code 官方支持 `CLAUDE_CONFIG_DIR` 环境变量，用于指定自定义配置目录。cclaude 利用这一官方特性实现供应商隔离——每个供应商拥有独立的配置目录，各自读取各自的 `settings.json`，互不冲突。

### 调用链路

```
在 PowerShell 中输入 cclaude deepseek
  │
  ├─ PowerShell profile 中的 function cclaude 被调用
  │   └─ bash --login "C:\Users\<用户名>\.cclaude\cclaude.sh" deepseek
  │
  ├─ cclaude.sh 执行
  │   ├─ 自动检测可用的 Python 命令（py / python / python3）
  │   ├─ 读取 cc-switch SQLite 数据库中的供应商列表
  │   ├─ 模糊匹配 "deepseek" → 命中 DeepSeek 供应商
  │   ├─ 同步配置：
  │   │   ├─ 创建 ~/.claude-providers/deepseek/ 目录（如不存在）
  │   │   └─ 生成 settings.json（基于全局配置，替换 env 为 DeepSeek 的配置）
  │   ├─ 清理临时文件（含 API 密钥，确保不留在磁盘上）
  │   └─ 启动 Claude Code：
  │       CLAUDE_CONFIG_DIR=~/.claude-providers/deepseek exec claude
  │
  └─ Claude Code 运行
      ├─ 从独立目录的 settings.json 读取配置
      ├─ 全局 ~/.claude/settings.json 全程不被触碰
      ├─ 退出后独立配置目录保留（下次直接用，无需重新同步）
      └─ 其他终端窗口中的 Claude Code 实例不受影响
```

### 目录结构

安装完成后的文件布局：

```
~/.cclaude/
  cclaude.sh                        # 主脚本（由 install.ps1 安装至此）

~/.claude-providers/
  claude-official/
    settings.json                   # Claude Official 的独立配置
  deepseek/
    settings.json                   # DeepSeek 的独立配置
  xiaomi-mimo/
    settings.json                   # 小米 MiMo 的独立配置
  zhipu-glm/
    settings.json                   # 智谱 GLM 的独立配置
```

每个供应商的 `settings.json` 保留全局配置中的 `enabledPlugins`、`includeCoAuthoredBy` 等字段，只将 `env` 替换为对应供应商的 API 地址、密钥和模型信息。同时自动注入 `CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC=1` 以减少非必要网络请求。

> 供应商目录名（slug）由名称自动生成：英文转小写，非字母数字字符替换为 `-`。若名称不含 ASCII 字符（如纯中文），则使用 cc-switch 中的供应商 ID 作为目录名。

### 安全性

- **不修改全局配置** — `~/.claude/settings.json` 全程不被触碰
- **临时文件即时清理** — 包含 API 密钥的临时文件在 `exec claude` 之前删除，不残留于磁盘
- **只读 cc-switch** — 仅从 cc-switch 数据库读取数据，不做任何写入
- **per-session 隔离** — 每个终端使用独立的 `CLAUDE_CONFIG_DIR`，互不干扰

## 常见问题

### 运行 install.ps1 报错"无法加载，因为在此系统上禁止运行脚本"

PowerShell 默认限制脚本执行。用以下方式绕过：

```powershell
powershell -ExecutionPolicy Bypass -File .\install.ps1
```

或者右键 `install.ps1` → 属性 → 勾选"解除锁定"（从网上下载的文件可能需要此操作）。

### cclaude 命令找不到

Windows PowerShell 5.1 和 PowerShell 7 使用不同的 profile。请在找不到命令的那个 PowerShell 窗口中检查：

```powershell
Get-Command cclaude -ErrorAction SilentlyContinue
$PROFILE
Get-Content $PROFILE -ErrorAction SilentlyContinue
```

profile 中应能看到 `# >>> cclaude installer >>>` 标记块和 `function cclaude { ... }`。如果没有，请重新运行 `.\install.ps1`；从 5.1 或 7 运行均可，安装器会同时更新本机已安装版本的 profile。

当前窗口需要先执行 `. $PROFILE` 或打开新的 PowerShell 窗口才会生效。

### 供应商列表是空的

确认 cc-switch 中存在 `app_type='claude'` 的供应商配置，并且至少有一个供应商的 `settings_config` 中包含 `env` 字段。

### 更新 cclaude

重新下载最新的 `cclaude.sh` 和 `install.ps1`，再次运行 `.\install.ps1`。安装脚本会通过 SHA256 校验自动判断是否需要更新——文件内容未变则跳过，有变化则覆盖。

## 文件说明

| 文件 | 说明 |
|------|------|
| `cclaude.sh` | 主脚本——读取数据库、匹配供应商、生成独立配置、启动 Claude Code |
| `install.ps1` | 安装脚本——环境检测、复制脚本、注册 PowerShell 命令、首次同步 |

## 卸载

1. 从 PowerShell 5.1 和 7 的 profile 中删除 `# >>> cclaude installer >>>` 到 `# <<< cclaude installer <<<` 的标记块（安装时会打印具体路径）
2. 删除脚本和配置目录：

```powershell
Remove-Item -Recurse -Force "$env:USERPROFILE\.cclaude"
Remove-Item -Recurse -Force "$env:USERPROFILE\.claude-providers"
```

## License

MIT
