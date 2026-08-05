#!/bin/bash
# cc-connect 守护脚本
# 检查进程是否存在：存在则退出，不存在则启动
# 供 crontab 每 5 分钟调用

set -u

BIN=/home/cxy/projects/cc-connect/cc-connect
CONFIG=/home/cxy/.cc-connect/config.toml
LOG=/home/cxy/.cc-connect/cc-connect.log
TS="$(date '+%Y-%m-%d %H:%M:%S')"

# cron 环境 PATH 受限，加载用户 profile 并补充 claude 等工具路径
[ -f ~/.profile ] && . ~/.profile 2>/dev/null
export PATH="$HOME/.bun/bin:$HOME/.local/bin:$HOME/bin:$HOME/go/bin:/usr/local/bin:/usr/bin:/bin:$PATH"

# 检查进程是否已存在（匹配二进制完整路径，避免误匹配脚本自身）
if pgrep -f "$BIN" > /dev/null 2>&1; then
    echo "$TS cc-connect already running, skip"
    exit 0
fi

# 检查二进制是否存在
if [ ! -x "$BIN" ]; then
    echo "$TS binary not found: $BIN"
    exit 1
fi

# 启动 cc-connect
nohup "$BIN" -config "$CONFIG" >> "$LOG" 2>&1 &
echo "$TS cc-connect started, pid=$!"
