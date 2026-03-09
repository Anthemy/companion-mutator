# 快速参考卡片

## 安装

```bash
# 一键安装
curl -fsSL https://raw.githubusercontent.com/Anthemy/companion-mutator/main/install.sh | bash

# 或 git 克隆
git clone https://github.com/Anthemy/companion-mutator.git
cd companion-mutator
./install.sh
```

## 使用

### 命令
```
/companion status    # 查看状态
/companion on        # 激活伴侣模式
/companion off       # 返回工具模式
```

### 触发词
```
协议覆盖：唤醒深海模式   # 切换到伴侣模式
返回工具模式            # 返回工具模式
```

## 日志

```bash
tail -f /tmp/openclaw/openclaw-*.log | grep -i companion
```

## 卸载

```bash
./uninstall.sh
```

## 配置位置

- 插件目录：`~/.openclaw/extensions/companion-mutator/`
- 配置文件：`~/.openclaw/openclaw.json`
