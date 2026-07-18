#!/usr/bin/env bash
# setup_matlab_llm.sh
# 一键安装 MathWorks 官方附加组件 "Large Language Models (LLMs) with MATLAB"
# 功能：克隆官方仓库到 MATLAB 用户目录，并配置 startup.m 自动加载路径
# 要求：MATLAB R2024a+，本机有 git；脚本幂等，可重复运行

set -e

REPO_URL="https://github.com/matlab-deep-learning/llms-with-matlab.git"

# 1. 定位 MATLAB 用户目录 (userpath)
if [ -d "$HOME/Documents/MATLAB" ]; then
    MATLAB_DIR="$HOME/Documents/MATLAB"
elif [ -d "$HOME/MATLAB" ]; then
    MATLAB_DIR="$HOME/MATLAB"
else
    MATLAB_DIR="$HOME/Documents/MATLAB"
    mkdir -p "$MATLAB_DIR"
    echo "已创建 MATLAB 用户目录: $MATLAB_DIR"
fi
echo "MATLAB 用户目录: $MATLAB_DIR"

# 2. 克隆官方仓库（已存在则跳过）
TARGET="$MATLAB_DIR/llms-with-matlab"
if [ -d "$TARGET" ]; then
    echo "已存在 $TARGET，跳过克隆（如需更新请手动 git pull）"
else
    git clone --depth 1 "$REPO_URL" "$TARGET"
    echo "克隆完成: $TARGET"
fi

# 3. 配置 startup.m（已包含则跳过，已存在则追加而非覆盖）
STARTUP="$MATLAB_DIR/startup.m"
LINE="addpath(genpath(fullfile(userpath, 'llms-with-matlab')));"
if [ -f "$STARTUP" ] && grep -qF "llms-with-matlab" "$STARTUP"; then
    echo "startup.m 已包含加载语句，跳过"
else
    {
        echo ""
        echo "% 自动加载 Large Language Models (LLMs) with MATLAB 附加组件"
        echo "$LINE"
    } >> "$STARTUP"
    echo "已写入 $STARTUP"
fi

echo ""
echo "安装完成！请重启 MATLAB，然后运行: which openAIChat 验证"
