# cc-connect 钉钉使用指南

cc-connect 是一个桥梁，将 Claude Code 等 AI 编程助手接入钉钉，让你通过钉钉机器人远程与 AI 协作编程。

## 架构概览

```
钉钉 App ──WebSocket──▶ 钉钉 Stream Gateway ──WebSocket──▶ cc-connect ──stdin/stdout──▶ claude CLI
```

- cc-connect 通过钉钉 **Stream 模式**（WebSocket 长连接）收发消息，无需公网 IP
- cc-connect 启动 `claude` CLI 作为子进程，通过 stdin/stdout JSON 流双向通信
- 每次对话对应一个 `claude` 子进程会话

---

## 一、接入钉钉（已完成可跳过）

### 1. 创建钉钉应用

访问 [钉钉开放平台](https://open.dingtalk.com/)，创建应用并获取 `AppKey`（即 client_id）和 `AppSecret`（即 client_secret）。

### 2. 配置机器人

在应用详情页 →「机器人配置」→ 启用机器人。

### 3. 申请权限

需申请以下 4 个权限：

| 权限 | 用途 |
|------|------|
| `qyapi_get_member` | 获取用户信息 |
| `qyapi_chat_manage_send` | 发送消息 |
| `qyapi_robot_message_send` | 机器人发消息 |
| `qyapi_get_chat_message` | 读取消息 |

### 4. 配置事件订阅

选择「Stream 模式」，订阅事件：
- `chat_add_user` — 机器人被加入会话
- `chat_add_message` — 收到消息

### 5. 发布应用

在「版本管理与发布」中创建版本并发布。

### 6. 添加机器人到钉钉

- **单聊**：点击右上角「+」→「添加机器人」，搜索你的机器人
- **群聊**：群设置 →「群机器人」→ 添加

---

## 二、配置文件

配置文件默认路径：`~/.cc-connect/config.toml`

```toml
language = "en"                    # 界面语言：en / zh

[log]
level = "debug"                    # debug / info / warn / error

[display]
mode = "full"                      # full / compact / quiet
thinking_messages = true           # 显示思考过程
tool_messages = true               # 显示工具调用

[[projects]]
name = "my-project"
admin_from = "*"                   # 允许执行特权命令的用户，"*" 为全部
allow_from = "*"                   # 允许使用机器人的用户，"*" 为全部

[projects.agent]
type = "claudecode"

[projects.agent.options]
work_dir = "/Users/guixueliang.1/projects/"
mode = "default"

[[projects.platforms]]
type = "dingtalk"

[projects.platforms.options]
client_id = "dingxxxxxxxxxxxxxxx"
client_secret = "your_secret"
reaction_emoji = "Thinking"        # 处理中表情，设为 "none" 禁用
done_emoji = "Done"                # 完成表情，设为 "none" 禁用
```

### 关键配置说明

| 配置 | 作用 |
|------|------|
| `admin_from` | 控制谁能用特权命令（`/dir` `/shell` `/restart` 等），`"*"` 允许所有人 |
| `allow_from` | 控制谁能用机器人，`"*"` 允许所有人 |
| `reaction_emoji` | 收到消息后贴的表情，表示正在处理 |
| `done_emoji` | 回复完成后贴的表情 |
| `mode` | `default`(需确认权限) / `auto`(自动批准) / `plan`(只读规划) / `bypassPermissions`(跳过所有确认) |

### 多项目配置

一个 cc-connect 可以管理多个项目，每个 `[[projects]]` 绑定不同的工作目录：

```toml
[[projects]]
name = "project-a"
admin_from = "*"
allow_from = "*"

[projects.agent]
type = "claudecode"
[projects.agent.options]
work_dir = "/path/to/project-a"
mode = "default"

[[projects.platforms]]
type = "dingtalk"
[projects.platforms.options]
client_id = "dingxxx"
client_secret = "xxx"
```

---

## 三、启动与运行

### 启动

```bash
# 直接启动（使用默认配置 ~/.cc-connect/config.toml）
cc-connect

# 指定配置文件
cc-connect -config /path/to/config.toml
```

### 后台运行（macOS launchd）

```bash
# 安装为 launchd 服务
cc-connect daemon install

# 启动服务
cc-connect daemon start

# 查看状态
cc-connect daemon status

# 停止服务
cc-connect daemon stop
```

### 验证运行

启动后看到以下日志说明成功：

```
level=INFO msg="dingtalk: stream connected" client_id=dingxxxxxxxxxxxxxxx
level=INFO msg="platform started" project=my-project platform=dingtalk
level=INFO msg="cc-connect is running" projects=1
```

---

## 四、命令参考

在钉钉聊天框中输入 `/` 开头的命令即可。所有命令按类别分组如下。

### 会话管理

| 命令 | 说明 | 示例 |
|------|------|------|
| `/new [名称]` | 开启新会话 | `/new debug-session` |
| `/list [页码]` | 列出历史会话 | `/list` `/list 2` |
| `/search <关键词>` | 搜索会话 | `/search bug-fix` |
| `/switch <序号>` | 切换到指定会话 | `/switch 3` |
| `/delete <序号>` | 删除会话，支持范围和逗号分隔 | `/delete 2` `/delete 1,3-5` `/delete all` |
| `/name [序号] <名称>` | 给会话命名 | `/name 3 api-debug` |
| `/current` | 查看当前活跃会话 | `/current` |
| `/history [条数]` | 查看最近消息（默认 10 条） | `/history` `/history 20` |
| `/compress` | 压缩上下文，减少 token 消耗 | `/compress` |

### Agent 配置

| 命令 | 说明 | 示例 |
|------|------|------|
| `/model` | 查看可用模型 | `/model` |
| `/model switch <名称>` | 切换模型 | `/model switch opus` |
| `/mode [名称]` | 查看/切换权限模式 | `/mode` `/mode auto` |
| `/provider list` | 查看 API 提供商 | `/provider list` |
| `/memory` | 查看 agent 记忆 | `/memory` |
| `/memory add <内容>` | 添加记忆 | `/memory add 项目用Go1.21` |
| `/lang [en\|zh]` | 切换界面语言 | `/lang zh` |
| `/reasoning [level]` | 查看/设置推理强度 | `/reasoning high` |
| `/quiet` | 切换安静模式（减少输出） | `/quiet` |
| `/tts [模式]` | 切换语音合成模式 | `/tts voice_only` |

### 工具与自动化（需 admin 权限）

| 命令 | 说明 | 示例 |
|------|------|------|
| `!<命令>` | 执行 shell 命令（`/shell` 的快捷方式） | `!git status` `!ls -la` |
| `/shell <命令>` | 执行 shell 命令 | `/shell npm run build` |
| `/show <路径>` | 查看文件/目录内容 | `/show main.go:42` `/show src/` |
| `/dir` | 查看当前工作目录 | `/dir` |
| `/dir <路径>` | 切换工作目录 | `/dir ../other-project` |
| `/dir reset` | 重置到初始目录 | `/dir reset` |
| `/diff` | 查看代码变更 | `/diff` |
| `/cron list` | 查看定时任务 | `/cron list` |
| `/cron add` | 添加定时任务 | 见下方定时任务说明 |
| `/timer add` | 添加延迟任务 | `/timer add --delay 2h --prompt "检查PR"` |
| `/timer list` | 查看延迟任务 | `/timer list` |
| `/commands` | 管理自定义命令 | `/commands add` |
| `/alias add <别名> <命令>` | 添加命令别名 | `/alias add 状态 /status` |

### 系统管理（需 admin 权限）

| 命令 | 说明 | 示例 |
|------|------|------|
| `/status` | 查看系统状态 | `/status` |
| `/doctor` | 运行系统诊断 | `/doctor` |
| `/whoami` | 查看你的用户 ID | `/whoami` |
| `/restart` | 重启 agent 会话 | `/restart` |
| `/upgrade` | 检查并升级 cc-connect | `/upgrade` |
| `/config` | 查看/修改运行时配置 | `/config get debug` |
| `/version` | 查看版本号 | `/version` |
| `/help [分类]` | 查看帮助 | `/help` `/help tools` |
| `/stop` | 停止当前执行中的任务 | `/stop` |

### 特权命令说明

以下命令需要 `admin_from` 授权才能使用：
`/shell` `/show` `/dir` `/restart` `/upgrade` `/web` `/diff` `/ps`

---

## 五、日常使用场景

### 代码分析与开发

```
你: 帮我分析一下这个项目的结构
你: 这段代码有什么问题？[附代码]
你: 帮我写一个处理用户登录的函数
你: 重构一下这个文件，拆分成更小的模块
```

### 执行命令

```
你: !git log --oneline -10
你: !npm test
你: !docker ps
你: /shell cat /etc/hosts
```

### 文件操作

```
你: /show main.go
你: /show src/handler.go:42-80
你: /dir /path/to/another/project
你: /diff
```

### 定时任务

```
你: 每天早上9点帮我拉取最新代码并运行测试
你: 每周五下午5点生成项目周报

# 查看定时任务
你: /cron list

# 删除定时任务
你: /cron del <job-id>
```

### 延迟提醒

```
你: 30分钟后提醒我检查部署状态
你: 明天早上9点提醒我开会

# 查看延迟任务
你: /timer list
```

### 会话管理

```
# 不同话题用不同会话
你: /new debug-login-bug
你: /list
你: /switch 2
你: /name 2 api-refactor
你: /delete 5
```

### 多项目切换

如果你配置了多个 `[[projects]]`，每个项目绑定不同目录，在不同钉钉群/单聊中添加对应机器人即可。

---

## 六、Agent 让 Claude 自己做的事

由于 cc-connect 注入了功能提示（`append-system-prompt`），Claude 知道自己可以调用这些能力：

### 发送附件

当 Claude 生成了图片或文件，会自动使用：
```bash
cc-connect send --image /path/to/chart.png
cc-connect send --file /path/to/report.pdf
```

### 创建定时任务

当你要求定时执行某事时，Claude 会自动创建 cron 任务：
```bash
cc-connect cron add --cron "0 6 * * *" --prompt "收集 GitHub trending" --desc "每日汇总"
```

### 创建延迟任务

```bash
cc-connect timer add --delay 2h --prompt "检查 PR 状态" --desc "PR 检查"
```

### 与其他 Bot 通信

```bash
cc-connect relay send --to other-project "请帮我查一下数据库状态"
```

---

## 七、显示模式

通过 `[display]` 配置或 `/quiet` 命令切换：

| 模式 | 说明 |
|------|------|
| `full` | 完整显示，思考和工具调用分条发送 |
| `compact` | 隐藏思考和工具调用，文本分条发送 |
| `quiet` | 最简洁，所有文本合并到一张卡片 |

---

## 八、故障排查

### 连接失败

```
# 检查日志中的错误信息
# 常见原因：
# 1. client_id / client_secret 配置错误
# 2. 权限未申请或未通过
# 3. 事件订阅未配置
# 4. 应用未发布
```

### 消息无响应

1. 确认 cc-connect 正在运行且 stream 已连接
2. 检查机器人是否已添加到会话
3. 发送 `/status` 检查系统状态
4. 查看 cc-connect 日志排查

### 权限不足

- 发送 `/whoami` 获取你的用户 ID
- 在 `config.toml` 的 `admin_from` 中添加你的 ID，或设为 `"*"`

### 查看日志

```bash
# 实时查看日志（debug 级别）
# 在 config.toml 中设置 log.level = "debug"

# 或启动时指定
cc-connect 2>&1 | tee cc-connect.log
```

### 重启服务

```bash
# 在钉钉中发送
/restart

# 或在终端
cc-connect daemon restart
```
