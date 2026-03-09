# 部署到 GitHub 指南

## 第一步：初始化 Git

```bash
cd /home/lv/桌面/Code/companion-mutator-project

# 初始化 git
git init

# 添加所有文件
git add .

# 提交
git commit -m "Initial commit: AI Companion Mutator for OpenClaw

OpenClaw 插件，实现 AI 从工具模式到伴侣模式的切换功能。

功能：
- 触发词检测系统
- 动态 Prompt 管理
- 模式状态机
- 一键安装/卸载"

# 重命名分支
git branch -M main
```

## 第二步：创建 GitHub 仓库

1. 访问 https://github.com/new
2. 仓库名：`companion-mutator`（或其他你喜欢的名字）
3. 可见性：Public
4. 点击 "Create repository"

## 第三步：推送代码

```bash
# 替换 YOUR_USERNAME 为你的 GitHub 用户名
git remote add origin https://github.com/YOUR_USERNAME/companion-mutator.git

# 推送
git push -u origin main
```

## 第四步：更新 README

编辑 `README.md`，替换以下内容：

```
YOUR_USERNAME → 你的 GitHub 用户名
```

例如：
```markdown
# 原来是
curl -fsSL https://raw.githubusercontent.com/YOUR_USERNAME/companion-mutator/main/install.sh | bash

# 修改后（假设你的用户名是 alice）
curl -fsSL https://raw.githubusercontent.com/alice/companion-mutator/main/install.sh | bash
```

## 第五步：创建 Release（可选）

```bash
# 打标签
git tag -a v1.0.0 -m "Initial Release"

# 推送标签
git push origin --tags
```

然后在 GitHub Releases 页面创建 Release。

## 第六步：测试安装

在新环境中测试：

```bash
curl -fsSL https://raw.githubusercontent.com/YOUR_USERNAME/companion-mutator/main/install.sh | bash
```

## 完成！

现在用户可以通过以下方式安装你的插件：

```bash
# 方式一：curl 一键安装
curl -fsSL https://raw.githubusercontent.com/YOUR_USERNAME/companion-mutator/main/install.sh | bash

# 方式二：git 克隆
git clone https://github.com/YOUR_USERNAME/companion-mutator.git
cd companion-mutator
./install.sh
```
