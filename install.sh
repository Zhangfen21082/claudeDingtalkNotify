#!/bin/bash

# Claude Code DingTalk Notifications Installer
# https://github.com/dongzhenye/claude-code-dingtalk-notify

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Configuration
REPO_URL="https://raw.githubusercontent.com/dongzhenye/claude-code-dingtalk-notify/main"
CLAUDE_DIR="$HOME/.claude"
SETTINGS_FILE="$CLAUDE_DIR/settings.json"
SCRIPT_FILE="$CLAUDE_DIR/dingtalk-notify.sh"
BACKUP_SUFFIX=".backup.$(date +%Y%m%d_%H%M%S)"

# Detect execution mode (local vs remote)
IS_REMOTE=false
SCRIPT_DIR=""

# Check if script is being piped from curl/wget
if [ -z "${BASH_SOURCE[0]}" ] || [ ! -f "${BASH_SOURCE[0]}" ]; then
    IS_REMOTE=true
else
    SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
    # Additional check: verify local files exist
    if [ ! -d "$SCRIPT_DIR/custom" ]; then
        IS_REMOTE=true
    fi
fi

# Default values
SKIP_CONFIRM=false
NO_BACKUP=false
SKIP_ENV_CHECK=false

# Print banner
print_banner() {
    echo
    echo "╭─────────────────────────────────────────╮"
    echo "│ Claude Code DingTalk Notifications      │"
    echo "│      Get notified on DingTalk!          │"
    echo "╰─────────────────────────────────────────╯"
    echo
}

# Print usage
print_usage() {
    echo "Usage: $0 [OPTIONS]"
    echo
    echo "Options:"
    echo "  -y, --yes            Skip confirmation prompts"
    echo "  --no-backup          Don't backup existing configuration"
    echo "  --skip-env-check     Skip environment variable validation"
    echo "  -h, --help           Show this help message"
    echo
    echo "Examples:"
    echo "  $0                   # Interactive installation"
    echo "  $0 -y                # Quick installation"
    echo "  $0 --skip-env-check  # Install without checking environment variables"
}

# Parse arguments
while [[ $# -gt 0 ]]; do
    case $1 in
        -y|--yes)
            SKIP_CONFIRM=true
            shift
            ;;
        --no-backup)
            NO_BACKUP=true
            shift
            ;;
        --skip-env-check)
            SKIP_ENV_CHECK=true
            shift
            ;;
        -h|--help)
            print_banner
            print_usage
            exit 0
            ;;
        *)
            echo -e "${RED}Unknown option: $1${NC}"
            print_usage
            exit 1
            ;;
    esac
done

# Check dependencies
check_dependencies() {
    echo "Checking dependencies..."

    local missing_deps=()

    # Check curl
    if ! command -v curl &> /dev/null; then
        missing_deps+=("curl")
    fi

    # Check openssl
    if ! command -v openssl &> /dev/null; then
        missing_deps+=("openssl")
    fi

    # Check jq
    if ! command -v jq &> /dev/null; then
        missing_deps+=("jq")
    fi

    if [ ${#missing_deps[@]} -gt 0 ]; then
        echo -e "${YELLOW}⚠ Missing dependencies: ${missing_deps[*]}${NC}"
        echo
        echo "Installation guide:"
        echo "  macOS:   brew install ${missing_deps[*]}"
        echo "  Ubuntu:  sudo apt-get install ${missing_deps[*]}"
        echo "  CentOS:  sudo yum install ${missing_deps[*]}"
        echo

        if [[ "$SKIP_CONFIRM" != true ]]; then
            read -p "Continue anyway? [y/N]: " continue_anyway
            if [[ ! "$continue_anyway" =~ ^[Yy]$ ]]; then
                echo "Installation cancelled"
                exit 1
            fi
        fi
    else
        echo -e "✓ All dependencies installed: ${GREEN}curl, openssl, jq${NC}"
    fi
}

# Check environment variables
check_environment() {
    echo "Checking environment..."

    # Check Claude Code
    if command -v claude &> /dev/null; then
        echo -e "✓ Claude Code: ${GREEN}Found${NC}"
    else
        echo -e "${YELLOW}⚠ Claude Code: Not found in PATH${NC}"
        echo "  Please install Claude Code first:"
        echo "  https://docs.anthropic.com/claude-code/install"
    fi

    # Check environment variables (unless skipped)
    if [[ "$SKIP_ENV_CHECK" != true ]]; then
        if [ -z "$DINGTALK_WEBHOOK" ]; then
            echo -e "${YELLOW}⚠ DINGTALK_WEBHOOK: Not set${NC}"
            echo "  请设置环境变量："
            echo "    ${BLUE}export DINGTALK_WEBHOOK=\"https://oapi.dingtalk.com/robot/send?access_token=YOUR_TOKEN\"${NC}"
        else
            echo -e "✓ DINGTALK_WEBHOOK: ${GREEN}Configured${NC}"
        fi

        if [ -z "$DINGTALK_SECRET" ]; then
            echo -e "${YELLOW}⚠ DINGTALK_SECRET: Not set (optional but recommended)${NC}"
            echo "  推荐设置："
            echo "    ${BLUE}export DINGTALK_SECRET=\"YOUR_SECRET\"${NC}"
        else
            echo -e "✓ DINGTALK_SECRET: ${GREEN}Configured${NC}"
        fi

        if [ -z "$DINGTALK_WEBHOOK" ]; then
            echo
            echo -e "${YELLOW}💡 提示：${NC}"
            echo "  1. 创建钉钉群机器人"
            echo "  2. 设置环境变量"
            echo "  3. 将环境变量添加到 ~/.bashrc 以永久保存"
            echo "  4. 重新运行此安装脚本"
            echo
        fi
    fi

    # Check existing config
    if [[ -f "$SETTINGS_FILE" ]]; then
        echo -e "${YELLOW}⚠ Existing config: $SETTINGS_FILE${NC}"
    else
        echo -e "✓ Config: ${GREEN}No existing configuration${NC}"
    fi

    echo
}

# Handle backup
handle_backup() {
    if [[ -f "$SETTINGS_FILE" ]] && [[ "$NO_BACKUP" != true ]]; then
        local backup_file="${SETTINGS_FILE}${BACKUP_SUFFIX}"

        if [[ "$SKIP_CONFIRM" != true ]]; then
            echo "Found existing configuration:"
            echo "  $SETTINGS_FILE"
            echo
            echo "Options:"
            echo "1) Backup and proceed ✓"
            echo "2) Overwrite (no backup)"
            echo "3) Cancel"
            echo

            read -p "Your choice [1]: " choice
            choice=${choice:-1}

            case $choice in
                1)
                    cp "$SETTINGS_FILE" "$backup_file"
                    echo -e "${GREEN}✓ Backed up to: $backup_file${NC}"
                    ;;
                2)
                    echo -e "${YELLOW}⚠ Proceeding without backup${NC}"
                    ;;
                3)
                    echo "Installation cancelled"
                    exit 0
                    ;;
                *)
                    echo -e "${RED}Invalid choice${NC}"
                    handle_backup
                    ;;
            esac
        else
            cp "$SETTINGS_FILE" "$backup_file"
            echo -e "${GREEN}✓ Backed up to: $backup_file${NC}"
        fi
    fi
}

# Install notification script
install_script() {
    echo "Installing notification script..."

    # Ensure .claude directory exists
    mkdir -p "$CLAUDE_DIR"

    if [ "$IS_REMOTE" = true ]; then
        # Download from GitHub
        echo "  Downloading from GitHub..."
        local script_url="$REPO_URL/custom/dingtalk-notify.sh"

        if curl -sSL "$script_url" -o "$SCRIPT_FILE"; then
            chmod +x "$SCRIPT_FILE"
            echo -e "${GREEN}✓ Script downloaded and installed${NC}"
        else
            echo -e "${RED}✗ Failed to download script${NC}"
            exit 1
        fi
    else
        # Copy from local directory
        if [ -f "$SCRIPT_DIR/custom/dingtalk-notify.sh" ]; then
            cp "$SCRIPT_DIR/custom/dingtalk-notify.sh" "$SCRIPT_FILE"
            chmod +x "$SCRIPT_FILE"
            echo -e "${GREEN}✓ Script installed from local copy${NC}"
        else
            echo -e "${RED}✗ Script not found in local directory${NC}"
            exit 1
        fi
    fi
}

# Ask about notification preferences
ask_notification_preferences() {
    if [[ "$SKIP_CONFIRM" = true ]]; then
        ENABLE_START_NOTIFICATION="yes"
        ENABLE_NOTIFICATION_NOTIFICATION="yes"
        ENABLE_STOP_NOTIFICATION="yes"
        NOTIFICATION_MODE="全部通知"
        return
    fi

    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo "  选择通知类型"
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo
    echo "1) 全部通知"
    echo "   • 🔔 需要输入时提醒"
    echo "   • 🚀 开始任务时提醒"
    echo "   • ✅ 任务完成时提醒"
    echo
    echo "2) 仅成功提示"
    echo "   • ✅ 只在任务完成时通知"
    echo "   • 适合不希望被打扰的用户"
    echo
    read -p "请选择通知类型 [1]: " notification_choice
    notification_choice=${notification_choice:-1}

    case $notification_choice in
        1)
            ENABLE_START_NOTIFICATION="yes"
            ENABLE_NOTIFICATION_NOTIFICATION="yes"
            ENABLE_STOP_NOTIFICATION="yes"
            NOTIFICATION_MODE="全部通知"
            echo -e "${GREEN}✓ 已选择: 全部通知${NC}"
            ;;
        2)
            ENABLE_START_NOTIFICATION="no"
            ENABLE_NOTIFICATION_NOTIFICATION="no"
            ENABLE_STOP_NOTIFICATION="yes"
            NOTIFICATION_MODE="仅成功提示"
            echo -e "${GREEN}✓ 已选择: 仅成功提示${NC}"
            ;;
        *)
            echo -e "${YELLOW}⚠ 无效选择，使用默认: 全部通知${NC}"
            ENABLE_START_NOTIFICATION="yes"
            ENABLE_NOTIFICATION_NOTIFICATION="yes"
            ENABLE_STOP_NOTIFICATION="yes"
            NOTIFICATION_MODE="全部通知"
            ;;
    esac
    echo
}


# Generate hooks configuration based on user preferences
generate_hooks_config() {
    # Prepare commands (统一使用简洁格式)
    local notification_command="~/.claude/dingtalk-notify.sh notification"
    local start_command="~/.claude/dingtalk-notify.sh start"
    local stop_command="~/.claude/dingtalk-notify.sh stop"

    # Build hooks configuration based on user preferences
    local hooks_config=""

    # Add Notification hook if enabled
    if [[ "$ENABLE_NOTIFICATION_NOTIFICATION" = "yes" ]]; then
        hooks_config="${hooks_config}
    \"Notification\": [{
      \"description\": \"Send DingTalk notification when Claude needs input\",
      \"hooks\": [{
        \"type\": \"command\",
        \"command\": \"$notification_command\"
      }]
    }],"
    fi

    # Add UserPromptSubmit hook if enabled
    if [[ "$ENABLE_START_NOTIFICATION" = "yes" ]]; then
        hooks_config="${hooks_config}
    \"UserPromptSubmit\": [{
      \"description\": \"Send DingTalk notification when user submits a prompt\",
      \"hooks\": [{
        \"type\": \"command\",
        \"command\": \"$start_command\"
      }]
    }],"
    fi

    # Add Stop hook if enabled
    if [[ "$ENABLE_STOP_NOTIFICATION" = "yes" ]]; then
        hooks_config="${hooks_config}
    \"Stop\": [{
      \"description\": \"Send DingTalk notification when task completes\",
      \"hooks\": [{
        \"type\": \"command\",
        \"command\": \"$stop_command\"
      }]
    }]"
    fi

    # Remove trailing comma if present
    hooks_config=$(echo "$hooks_config" | sed 's/,$//')
    echo "$hooks_config"
}

# Install configuration
install_config() {
    echo "Installing configuration..."

    # Ask about notification preferences
    ask_notification_preferences

    # Handle backup
    handle_backup

    # Check if jq is available for merging
    if ! command -v jq &> /dev/null; then
        echo -e "${YELLOW}⚠ jq not available, creating new configuration${NC}"
        # Create new configuration with env
        local env_config=""
        if [ -n "$DINGTALK_WEBHOOK" ]; then
            env_config="\"env\": {
    \"DINGTALK_WEBHOOK\": \"$DINGTALK_WEBHOOK\""
            if [ -n "$DINGTALK_SECRET" ]; then
                env_config="$env_config,
    \"DINGTALK_SECRET\": \"$DINGTALK_SECRET\""
            fi
            env_config="$env_config
  },"
        fi

        # Generate hooks configuration
        local hooks_config=$(generate_hooks_config)

        cat > "$SETTINGS_FILE" <<EOF
{
  ${env_config}
  "hooks": {
${hooks_config}
  }
}
EOF
        echo -e "${GREEN}✓ Configuration installed${NC}"
        return
    fi

      # Generate hooks configuration
    local NEW_HOOKS=$(cat <<EOF
{
$(generate_hooks_config)
}
EOF
)

    # Prepare env configuration
    local NEW_ENV="{}"
    if [ -n "$DINGTALK_WEBHOOK" ]; then
        NEW_ENV=$(jq -n \
            --arg webhook "$DINGTALK_WEBHOOK" \
            --arg secret "${DINGTALK_SECRET:-}" \
            'if $secret != "" then {DINGTALK_WEBHOOK: $webhook, DINGTALK_SECRET: $secret} else {DINGTALK_WEBHOOK: $webhook} end')
    fi

    # Check if settings file exists and has valid JSON
    if [[ -f "$SETTINGS_FILE" ]]; then
        # Validate existing JSON
        if jq empty "$SETTINGS_FILE" 2>/dev/null; then
            echo "  Merging with existing configuration..."

            # Read existing settings
            local EXISTING_SETTINGS=$(cat "$SETTINGS_FILE")

            # Merge configurations using jq
            # Strategy: Keep all existing settings, add/update hooks and env
            local MERGED_CONFIG=$(echo "$EXISTING_SETTINGS" | jq \
                --argjson new_hooks "$NEW_HOOKS" \
                --argjson new_env "$NEW_ENV" '
                # Ensure hooks object exists
                if .hooks == null then .hooks = {} else . end |
                # Clear existing hooks that we are configuring
                .hooks |= del(.Notification, .UserPromptSubmit, .Stop) |
                # Merge new hooks with existing hooks
                .hooks += $new_hooks |
                # Merge env variables
                if ($new_env | length) > 0 then
                    if .env == null then .env = {} else . end |
                    .env += $new_env
                else
                    .
                end
            ')

            # Write merged configuration
            echo "$MERGED_CONFIG" > "$SETTINGS_FILE"
            echo -e "${GREEN}✓ Configuration merged with existing settings${NC}"
        else
            echo -e "${YELLOW}⚠ Existing settings.json is invalid, creating new configuration${NC}"
            # Create new configuration with env
            local env_config=""
            if [ -n "$DINGTALK_WEBHOOK" ]; then
                env_config="\"env\": {
    \"DINGTALK_WEBHOOK\": \"$DINGTALK_WEBHOOK\""
                if [ -n "$DINGTALK_SECRET" ]; then
                    env_config="$env_config,
    \"DINGTALK_SECRET\": \"$DINGTALK_SECRET\""
                fi
                env_config="$env_config
  },"
            fi

            # Generate hooks configuration
            local hooks_config=$(generate_hooks_config)

            cat > "$SETTINGS_FILE" <<EOF
{
  ${env_config}
  "hooks": {
${hooks_config}
  }
}
EOF
            echo -e "${GREEN}✓ Configuration installed${NC}"
        fi
    else
        # No existing file, create new
        echo "  Creating new configuration..."
        local env_config=""
        if [ -n "$DINGTALK_WEBHOOK" ]; then
            env_config="\"env\": {
    \"DINGTALK_WEBHOOK\": \"$DINGTALK_WEBHOOK\""
            if [ -n "$DINGTALK_SECRET" ]; then
                env_config="$env_config,
    \"DINGTALK_SECRET\": \"$DINGTALK_SECRET\""
            fi
            env_config="$env_config
  },"
        fi

        # Generate hooks configuration
        local hooks_config=$(generate_hooks_config)

        cat > "$SETTINGS_FILE" <<EOF
{
  ${env_config}
  "hooks": {
${hooks_config}
  }
}
EOF
        echo -e "${GREEN}✓ Configuration installed${NC}"
    fi
}

# Show chosen configuration
show_chosen_config() {
    echo
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo "  安装配置"
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo

    # DingTalk configuration
    if [ -n "$DINGTALK_WEBHOOK" ]; then
        echo "✓ 钉钉 Webhook: ${DINGTALK_WEBHOOK:0:50}..."
        if [ -n "$DINGTALK_SECRET" ]; then
            echo "✓ 钉钉 Secret: ${DINGTALK_SECRET:0:20}... (已启用加签)"
        else
            echo "⚠ 钉钉 Secret: 未设置 (请确保使用关键词安全)"
        fi
        echo "✓ 通知类型: $NOTIFICATION_MODE"
        echo
    fi
}

# Show setup guide
show_setup_guide() {
    echo
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo "  Setup DingTalk Webhook"
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo
    echo "1. Create a DingTalk Custom Robot:"
    echo "   • Open your DingTalk group"
    echo "   • Group Settings → Bots → Add Robot"
    echo "   • Select 'Custom' robot"
    echo "   • Set security (keyword or signature)"
    echo "   • Copy the Webhook URL and Secret"
    echo
    echo "2. Set environment variables:"
    echo "   ${BLUE}export DINGTALK_WEBHOOK=\"https://oapi.dingtalk.com/robot/send?access_token=YOUR_TOKEN\"${NC}"
    echo "   ${BLUE}export DINGTALK_SECRET=\"YOUR_SECRET\"${NC}"
    echo
    echo "3. Add to shell profile (~/.bashrc or ~/.zshrc):"
    echo "   ${BLUE}echo 'export DINGTALK_WEBHOOK=\"...\"' >> ~/.bashrc${NC}"
    echo "   ${BLUE}echo 'export DINGTALK_SECRET=\"...\"' >> ~/.bashrc${NC}"
    echo "   ${BLUE}source ~/.bashrc${NC}"
    echo
    echo "4. Test the notification:"
    echo "   ${BLUE}~/.claude/dingtalk-notify.sh test${NC}"
    echo
}

# Show completion message
show_completion() {
    echo
    echo -e "${GREEN}✅ Installation Complete!${NC}"
    echo

    if [ -n "$DINGTALK_WEBHOOK" ]; then
        echo "Your DingTalk notifications are configured!"
        echo
        echo "Test notification:"
        echo "  ${BLUE}~/.claude/dingtalk-notify.sh test${NC}"
        echo
        echo "All configuration is saved in:"
        echo "  ${BLUE}$SETTINGS_FILE${NC}"
        echo
    else
        echo -e "${YELLOW}⚠ 钉钉环境变量未设置${NC}"
        echo "请设置环境变量后重新运行安装脚本："
        echo "  ${BLUE}export DINGTALK_WEBHOOK=\"https://oapi.dingtalk.com/robot/send?access_token=YOUR_TOKEN\"${NC}"
        echo "  ${BLUE}export DINGTALK_SECRET=\"YOUR_SECRET\"${NC}"
        echo "  ${BLUE}./install.sh${NC}"
        echo
    fi

    echo "Documentation:"
    echo "  https://github.com/dongzhenye/claude-code-dingtalk-notify"
    echo
}

# Main installation flow
main() {
    print_banner
    check_dependencies
    check_environment

    # Confirm installation
    if [[ "$SKIP_CONFIRM" != true ]]; then
        echo "This will install:"
        echo "  1. Notification script: $SCRIPT_FILE"
        echo "  2. Claude Code hooks: $SETTINGS_FILE"
        echo
        read -p "Continue? [Y/n]: " confirm
        if [[ ! "$confirm" =~ ^[Yy]([Ee][Ss])?$|^$ ]]; then
            echo "Installation cancelled"
            exit 0
        fi
        echo
    fi

    # Install
    install_script
    install_config

    # Show chosen configuration
    show_chosen_config

    # Show completion
    show_completion
}

# Run main function
main
