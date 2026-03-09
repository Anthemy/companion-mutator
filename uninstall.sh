#!/bin/bash
#
# AI Companion Mutator for OpenClaw - 一键卸载脚本
#
# 使用方法:
#   ./uninstall.sh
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
        log_error "openclaw 启动失败"
        return 1
    fi
}

# 卸载插件
uninstall_plugin() {
    log_info "卸载 Companion Mutator 插件..."

    PLUGIN_DIR="$OPENCLAW_CONFIG_DIR/extensions/companion-mutator"

    if [ -d "$PLUGIN_DIR" ]; then
        rm -rf "$PLUGIN_DIR"
        log_success "插件目录已删除：$PLUGIN_DIR"
    else
        log_warning "插件目录不存在"
    fi
}

# 清理配置
cleanup_config() {
    log_info "清理配置文件..."

    CONFIG_FILE="$OPENCLAW_CONFIG_DIR/openclaw.json"

    if [ ! -f "$CONFIG_FILE" ]; then
        log_warning "配置文件不存在"
        return 0
    fi

    # 使用 Python 清理配置
    if command -v python3 &> /dev/null; then
        python3 << EOF
import json
import sys

try:
    with open('$CONFIG_FILE', 'r', encoding='utf-8') as f:
        config = json.load(f)

    modified = False

    # 清理 entries
    if 'plugins' in config and 'entries' in config['plugins']:
        if 'companion-mutator' in config['plugins']['entries']:
            del config['plugins']['entries']['companion-mutator']
            modified = True

    # 清理 installs
    if 'plugins' in config and 'installs' in config['plugins']:
        if 'companion-mutator' in config['plugins']['installs']:
            del config['plugins']['installs']['companion-mutator']
            modified = True

    if modified:
        with open('$CONFIG_FILE', 'w', encoding='utf-8') as f:
            json.dump(config, f, indent=2, ensure_ascii=False)
        print('配置文件已更新')
    else:
        print('未找到插件配置')
except Exception as e:
    print(f'错误：{e}')
    sys.exit(1)
EOF
        log_success "配置已清理"
    else
        log_warning "需要 Python3 来更新配置文件"
        log_info "请手动编辑 $CONFIG_FILE 移除 companion-mutator 相关配置"
    fi
}

# 确认操作
confirm() {
    echo -e "${YELLOW}警告：此操作将卸载 AI Companion Mutator 插件${NC}"
    echo ""
    read -p "确定要继续吗？(y/N) " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        log_info "操作已取消"
        exit 0
    fi
}

# 主函数
main() {
    echo ""
    echo "=============================================="
    echo -e "${YELLOW}AI Companion Mutator 卸载脚本${NC}"
    echo "=============================================="
    echo ""

    confirm

    # 获取配置目录
    OPENCLAW_CONFIG_DIR=$(get_openclaw_config_dir)
    log_info "openclaw 配置目录：$OPENCLAW_CONFIG_DIR"

    # 检查是否正在运行
    restart_needed=false
    if check_openclaw_running; then
        restart_needed=true
    fi

    # 卸载插件
    uninstall_plugin

    # 清理配置
    cleanup_config

    # 重启 openclaw
    if [ "$restart_needed" = true ]; then
        log_info "重启 openclaw..."
        start_openclaw
    fi

    echo ""
    echo "=============================================="
    echo -e "${GREEN}卸载完成！${NC}"
    echo "=============================================="
    echo ""
    log_info "如需重新安装，请运行：./install.sh"
    echo ""
}

main "$@"
