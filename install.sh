#!/bin/bash
#
# AI Companion Mutator for OpenClaw - 一键安装脚本
#
# 使用方法:
#   curl -fsSL https://raw.githubusercontent.com/YOUR_USERNAME/companion-mutator/main/install.sh | bash
#
# 或者:
#   git clone https://github.com/YOUR_USERNAME/companion-mutator.git
#   cd companion-mutator
#   ./install.sh
#

set -e

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

log_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

log_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# 检查是否安装了 openclaw
check_openclaw() {
    log_info "检查 openclaw 安装情况..."

    if command -v openclaw &> /dev/null; then
        OPENCLAW_PATH=$(which openclaw)
        log_success "openclaw 已安装：$OPENCLAW_PATH"
        return 0
    else
        log_error "openclaw 未安装"
        echo ""
        echo "请先安装 openclaw:"
        echo "  npm install -g openclaw"
        echo ""
        echo "或者访问：https://github.com/openclaw/openclaw"
        exit 1
    fi
}

# 获取 openclaw 配置目录
get_openclaw_config_dir() {
    if [ -d "$HOME/.openclaw" ]; then
        echo "$HOME/.openclaw"
    elif [ -d "$HOME/.openclaw-dev" ]; then
        echo "$HOME/.openclaw-dev"
    else
        log_error "未找到 openclaw 配置目录"
        exit 1
    fi
}

# 检查 openclaw 是否正在运行
check_openclaw_running() {
    if pgrep -f "openclaw-gateway" > /dev/null 2>&1; then
        return 0
    fi
    return 1
}

# 停止 openclaw
stop_openclaw() {
    log_info "停止 openclaw 服务..."
    if check_openclaw_running; then
        openclaw gateway stop 2>/dev/null || pkill -f "openclaw-gateway" 2>/dev/null || true
        sleep 2
        log_success "openclaw 已停止"
    else
        log_info "openclaw 未运行"
    fi
}

# 启动 openclaw
start_openclaw() {
    log_info "启动 openclaw 服务..."
    cd "$OPENCLAW_CONFIG_DIR" && openclaw gateway run > /tmp/openclaw.log 2>&1 &
    sleep 5
    if check_openclaw_running; then
        log_success "openclaw 已启动"
        return 0
    else
        log_error "openclaw 启动失败，请查看日志：/tmp/openclaw.log"
        return 1
    fi
}

# 安装插件
install_plugin() {
    log_info "安装 Companion Mutator 插件..."

    PLUGIN_DIR="$OPENCLAW_CONFIG_DIR/extensions/companion-mutator"

    # 创建插件目录
    mkdir -p "$PLUGIN_DIR/src"
    mkdir -p "$PLUGIN_DIR/prompts"

    # 获取脚本所在目录
    SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

    # 复制插件文件
    cp "$SCRIPT_DIR/src/"*.ts "$PLUGIN_DIR/src/"
    cp "$SCRIPT_DIR/prompts/"*.txt "$PLUGIN_DIR/prompts/"
    cp "$SCRIPT_DIR/"*.json "$PLUGIN_DIR/"

    log_success "插件文件已安装到：$PLUGIN_DIR"
}

# 更新配置文件
update_config() {
    log_info "更新 openclaw 配置文件..."

    CONFIG_FILE="$OPENCLAW_CONFIG_DIR/openclaw.json"

    if [ ! -f "$CONFIG_FILE" ]; then
        log_error "配置文件不存在：$CONFIG_FILE"
        exit 1
    fi

    # 检查是否已配置
    if grep -q '"companion-mutator"' "$CONFIG_FILE"; then
        log_warning "插件配置已存在，跳过配置更新"
        return 0
    fi

    # 备份原配置
    cp "$CONFIG_FILE" "$CONFIG_FILE.bak.$(date +%Y%m%d%H%M%S)"
    log_info "原配置已备份"

    # 使用 Python 或 Node.js 来更新 JSON
    if command -v python3 &> /dev/null; then
        python3 << EOF
import json

with open('$CONFIG_FILE', 'r', encoding='utf-8') as f:
    config = json.load(f)

# 添加 entries 配置
if 'plugins' not in config:
    config['plugins'] = {}
if 'entries' not in config['plugins']:
    config['plugins']['entries'] = {}

config['plugins']['entries']['companion-mutator'] = {
    'enabled': True,
    'config': {
        'defaultCompanionName': '深海'
    }
}

# 添加 installs 配置
if 'installs' not in config['plugins']:
    config['plugins']['installs'] = {}

config['plugins']['installs']['companion-mutator'] = {
    'source': 'path',
    'spec': '$PLUGIN_DIR',
    'installPath': '$PLUGIN_DIR',
    'version': '1.0.0',
    'resolvedName': 'companion-mutator',
    'resolvedVersion': '1.0.0',
    'resolvedSpec': '$PLUGIN_DIR',
    'integrity': 'local',
    'shasum': 'local',
    'resolvedAt': '$(date -u +%Y-%m-%dT%H:%M:%S.000Z)',
    'installedAt': '$(date -u +%Y-%m-%dT%H:%M:%S.000Z)'
}

with open('$CONFIG_FILE', 'w', encoding='utf-8') as f:
    json.dump(config, f, indent=2, ensure_ascii=False)

print('配置文件已更新')
EOF
    elif command -v node &> /dev/null; then
        node << EOF
const fs = require('fs');

const config = JSON.parse(fs.readFileSync('$CONFIG_FILE', 'utf-8'));

if (!config.plugins) config.plugins = {};
if (!config.plugins.entries) config.plugins.entries = {};
if (!config.plugins.installs) config.plugins.installs = {};

config.plugins.entries['companion-mutator'] = {
    enabled: true,
    config: {
        defaultCompanionName: '深海'
    }
};

config.plugins.installs['companion-mutator'] = {
    source: 'path',
    spec: '$PLUGIN_DIR',
    installPath: '$PLUGIN_DIR',
    version: '1.0.0',
    resolvedName: 'companion-mutator',
    resolvedVersion: '1.0.0',
    resolvedSpec: '$PLUGIN_DIR',
    integrity: 'local',
    shasum: 'local',
    resolvedAt: new Date().toISOString(),
    installedAt: new Date().toISOString()
};

fs.writeFileSync('$CONFIG_FILE', JSON.stringify(config, null, 2));
console.log('配置文件已更新');
EOF
    else
        log_error "需要 Python3 或 Node.js 来更新配置文件"
        exit 1
    fi

    log_success "配置文件已更新"
}

# 验证安装
verify_installation() {
    log_info "验证安装..."

    # 检查插件目录
    if [ -d "$PLUGIN_DIR/src" ] && [ -d "$PLUGIN_DIR/prompts" ]; then
        log_success "插件目录结构正确"
    else
        log_error "插件目录结构不完整"
        return 1
    fi

    # 检查配置文件
    if grep -q '"companion-mutator"' "$CONFIG_FILE"; then
        log_success "插件配置已添加"
    else
        log_error "插件配置未找到"
        return 1
    fi

    # 检查 prompts 文件
    if [ -f "$PLUGIN_DIR/prompts/tool_mode.txt" ] && [ -f "$PLUGIN_DIR/prompts/companion_mode.txt" ]; then
        log_success "Prompt 文件存在"
    else
        log_error "Prompt 文件缺失"
        return 1
    fi

    return 0
}

# 显示使用说明
show_usage() {
    echo ""
    echo "=============================================="
    echo -e "${GREEN}AI Companion Mutator 安装完成！${NC}"
    echo "=============================================="
    echo ""
    echo -e "${YELLOW}使用方式:${NC}"
    echo ""
    echo "1. 通过 QQ 机器人或飞书发送命令:"
    echo "   /companion status     - 查看当前状态"
    echo "   /companion on         - 激活伴侣模式"
    echo "   /companion off        - 返回工具模式"
    echo ""
    echo "2. 使用自然语言触发词:"
    echo "   协议覆盖：唤醒深海模式  - 切换到伴侣模式"
    echo "   返回工具模式           - 返回工具模式"
    echo ""
    echo "3. 查看日志:"
    echo "   tail -f /tmp/openclaw/openclaw-*.log | grep -i companion"
    echo ""
    echo "=============================================="
    echo ""
}

# 主函数
main() {
    echo ""
    echo "=============================================="
    echo -e "${BLUE}AI Companion Mutator 一键安装脚本${NC}"
    echo "=============================================="
    echo ""

    # 检查 openclaw
    check_openclaw

    # 获取配置目录
    OPENCLAW_CONFIG_DIR=$(get_openclaw_config_dir)
    log_info "openclaw 配置目录：$OPENCLAW_CONFIG_DIR"

    # 检查是否正在运行
    if check_openclaw_running; then
        log_info "检测到 openclaw 正在运行，将先停止服务"
        restart_needed=true
    else
        restart_needed=false
    fi

    # 安装插件
    install_plugin

    # 设置插件目录变量供后续使用
    PLUGIN_DIR="$OPENCLAW_CONFIG_DIR/extensions/companion-mutator"
    CONFIG_FILE="$OPENCLAW_CONFIG_DIR/openclaw.json"

    # 更新配置
    update_config

    # 验证安装
    if verify_installation; then
        log_success "安装验证通过"
    else
        log_error "安装验证失败"
        exit 1
    fi

    # 重启 openclaw
    if [ "$restart_needed" = true ]; then
        log_info "重启 openclaw 以应用更改..."
        restart_openclaw
    else
        log_info "启动 openclaw..."
        start_openclaw
    fi

    # 显示使用说明
    show_usage

    log_success "所有操作完成！"
}

# 运行主函数
main "$@"
