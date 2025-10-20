# Claude Code 钉钉通知 🔔

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)
[![Shell Script](https://img.shields.io/badge/Shell-Bash-green.svg)](https://www.gnu.org/software/bash/)

一键配置 Claude Code 钉钉通知，让 AI 编程助手的工作进度实时推送到钉钉！

## ✨ 功能特点

- 🚀 **快速安装** - 一行命令完成配置
- 🔔 **实时通知** - 任务开始、需要输入、任务完成时自动提醒
- 🎯 **灵活配置** - 支持全量通知或仅成功提示两种模式
- 🔐 **安全可靠** - 支持钉钉加签验证
- 📦 **零侵入** - 通过 Claude Code Hooks 机制集成
- 🔄 **智能备份** - 自动备份现有配置

## 📋 通知类型

### 模式 1: 全部通知（推荐）
- 🔔 **需要输入时提醒** - Claude 等待你的输入时通知
- 🚀 **开始任务时提醒** - 任务启动时通知
- ✅ **任务完成时提醒** - 任务完成时通知

### 模式 2: 仅成功提示
- ✅ **任务完成时提醒** - 只在任务完成时发送通知
- 适合不希望被频繁打扰的用户

## 🚀 快速开始

### 前置要求

1. **安装 Claude Code**
   ```bash
   # 参考官方文档安装
   # https://docs.anthropic.com/claude-code/install
   ```

2. **安装依赖**
   ```bash
   # macOS
   brew install curl openssl jq

   # Ubuntu/Debian
   sudo apt-get install curl openssl jq

   # CentOS/RHEL
   sudo yum install curl openssl jq
   ```

3. **创建钉钉机器人**
   - 打开钉钉群聊
   - 群设置 → 智能群助手 → 添加机器人
   - 选择"自定义"机器人
   - 设置安全方式（推荐使用"加签"）
   - 复制 Webhook 地址和加签密钥

### 一键安装

#### 方式 1: 远程安装（推荐）

```bash
# 1. 设置环境变量
export DINGTALK_WEBHOOK="https://oapi.dingtalk.com/robot/send?access_token=YOUR_TOKEN"
export DINGTALK_SECRET="YOUR_SECRET"  # 如果启用了加签

# 2. 运行安装脚本
curl -sSL https://raw.githubusercontent.com/dongzhenye/claude-code-dingtalk-notify/main/install.sh | bash
```

#### 方式 2: 本地安装

```bash
# 1. 克隆仓库
git clone https://github.com/dongzhenye/claude-code-dingtalk-notify.git
cd claude-code-dingtalk-notify

# 2. 设置环境变量
export DINGTALK_WEBHOOK="https://oapi.dingtalk.com/robot/send?access_token=YOUR_TOKEN"
export DINGTALK_SECRET="YOUR_SECRET"  # 如果启用了加签

# 3. 运行安装脚本
./install.sh
```

### 快速安装（跳过确认）

```bash
./install.sh -y
```

## 🔧 高级选项

### 命令行参数

```bash
./install.sh [选项]

选项:
  -y, --yes            跳过所有确认提示
  --no-backup          不备份现有配置
  --skip-env-check     跳过环境变量验证
  -h, --help           显示帮助信息
```

### 使用示例

```bash
# 交互式安装
./install.sh

# 快速安装（适合 CI/CD）
./install.sh -y

# 跳过环境变量检查（稍后手动配置）
./install.sh --skip-env-check

# 不备份现有配置
./install.sh --no-backup
```

## 🔐 配置环境变量

### 临时设置（当前会话）

```bash
export DINGTALK_WEBHOOK="https://oapi.dingtalk.com/robot/send?access_token=YOUR_TOKEN"
export DINGTALK_SECRET="YOUR_SECRET"
```

### 永久设置（推荐）

#### Bash 用户

```bash
# 添加到 ~/.bashrc
echo 'export DINGTALK_WEBHOOK="https://oapi.dingtalk.com/robot/send?access_token=YOUR_TOKEN"' >> ~/.bashrc
echo 'export DINGTALK_SECRET="YOUR_SECRET"' >> ~/.bashrc
source ~/.bashrc
```

#### Zsh 用户

```bash
# 添加到 ~/.zshrc
echo 'export DINGTALK_WEBHOOK="https://oapi.dingtalk.com/robot/send?access_token=YOUR_TOKEN"' >> ~/.zshrc
echo 'export DINGTALK_SECRET="YOUR_SECRET"' >> ~/.zshrc
source ~/.zshrc
```

## 🧪 测试通知

安装完成后，运行测试命令验证配置：

```bash
~/.claude/dingtalk-notify.sh test
```

如果配置正确，你将在钉钉群收到测试消息。

## 📁 文件结构

```
~/.claude/
├── settings.json           # Claude Code 配置文件
├── dingtalk-notify.sh      # 通知脚本
└── settings.json.backup.*  # 自动备份文件
```

## 🔄 工作原理

该工具通过 Claude Code 的 [Hooks 机制](https://docs.anthropic.com/claude-code/hooks) 实现：

1. **UserPromptSubmit Hook** - 当你提交任务时触发
2. **Notification Hook** - 当 Claude 需要你输入时触发
3. **Stop Hook** - 当任务完成时触发

配置示例：

```json
{
  "env": {
    "DINGTALK_WEBHOOK": "https://oapi.dingtalk.com/robot/send?access_token=YOUR_TOKEN",
    "DINGTALK_SECRET": "YOUR_SECRET"
  },
  "hooks": {
    "UserPromptSubmit": [{
      "description": "Send DingTalk notification when user submits a prompt",
      "hooks": [{
        "type": "command",
        "command": "~/.claude/dingtalk-notify.sh start"
      }]
    }],
    "Notification": [{
      "description": "Send DingTalk notification when Claude needs input",
      "hooks": [{
        "type": "command",
        "command": "~/.claude/dingtalk-notify.sh notification"
      }]
    }],
    "Stop": [{
      "description": "Send DingTalk notification when task completes",
      "hooks": [{
        "type": "command",
        "command": "~/.claude/dingtalk-notify.sh stop"
      }]
    }]
  }
}
```

## 🛠️ 手动配置

如果你想手动配置而不使用安装脚本：

1. **下载通知脚本**
   ```bash
   curl -sSL https://raw.githubusercontent.com/dongzhenye/claude-code-dingtalk-notify/main/custom/dingtalk-notify.sh \
     -o ~/.claude/dingtalk-notify.sh
   chmod +x ~/.claude/dingtalk-notify.sh
   ```

2. **编辑 settings.json**
   ```bash
   # 创建或编辑配置文件
   vim ~/.claude/settings.json
   # 参考上面的配置示例添加 hooks 和 env
   ```

3. **测试配置**
   ```bash
   ~/.claude/dingtalk-notify.sh test
   ```

## 🔍 故障排除

### 1. 未收到通知

**检查环境变量：**
```bash
echo $DINGTALK_WEBHOOK
echo $DINGTALK_SECRET
```

**检查脚本权限：**
```bash
ls -l ~/.claude/dingtalk-notify.sh
# 应该显示 -rwxr-xr-x
```

**手动测试：**
```bash
~/.claude/dingtalk-notify.sh test
```

### 2. 加签验证失败

确保 `DINGTALK_SECRET` 设置正确：
```bash
export DINGTALK_SECRET="YOUR_SECRET"
```

### 3. 配置文件错误

查看配置文件：
```bash
cat ~/.claude/settings.json | jq .
```

如果 JSON 格式错误，可以使用备份恢复：
```bash
cp ~/.claude/settings.json.backup.* ~/.claude/settings.json
```

### 4. 依赖缺失

重新安装依赖：
```bash
# macOS
brew install curl openssl jq

# Ubuntu/Debian
sudo apt-get install curl openssl jq
```

## 🤝 贡献

欢迎提交 Issue 和 Pull Request！

## 📄 许可证

MIT License - 详见 [LICENSE](LICENSE) 文件

## 🔗 相关链接

- [Claude Code 官方文档](https://docs.anthropic.com/claude-code)
- [Claude Code Hooks 文档](https://docs.anthropic.com/claude-code/hooks)
- [钉钉机器人开发文档](https://open.dingtalk.com/document/robots/custom-robot-access)

## 💡 提示

- 建议使用"加签"安全方式，更加安全可靠
- 如果使用关键词安全方式，确保消息包含配置的关键词
- 可以通过修改 `~/.claude/settings.json` 随时调整通知配置
- 定期备份你的配置文件

---

**Made with ❤️ for Claude Code users**
