#!/bin/bash

# 极简汇率换算器 - 自动部署脚本
# 专门为 zhen@49.233.245.223 服务器配置

set -e

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# 服务器配置
SERVER_IP="49.233.245.223"
USERNAME="zhen"
APP_NAME="currency-converter"
APP_DIR="/opt/$APP_NAME"
VENV_DIR="$APP_DIR/venv"
SERVICE_FILE="$APP_NAME.service"
NGINX_CONF="$APP_NAME.conf"

# 打印带颜色的消息
print_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

print_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# 检查SSH连接
check_ssh_connection() {
    print_info "检查SSH连接到服务器..."
    
    # 尝试多种SSH密钥
    local ssh_keys=(
        "$HOME/.ssh/id_rsa"
        "$HOME/.ssh/id_ed25519"
        "$HOME/.ssh/id_rsa_file"
        "$HOME/.ssh/LightsailDefaultKey-ap-southeast-1.pem"
        "$HOME/.ssh/sh_ubuntu.pem"
    )
    
    local connected=false
    
    for key_file in "${ssh_keys[@]}"; do
        if [ -f "$key_file" ]; then
            print_info "尝试使用密钥: $key_file"
            if ssh -o ConnectTimeout=10 -o BatchMode=yes -i "$key_file" "$USERNAME@$SERVER_IP" "echo 'SSH连接成功'" 2>/dev/null; then
                SSH_KEY="$key_file"
                connected=true
                print_success "SSH连接成功，使用密钥: $key_file"
                break
            fi
        fi
    done
    
    if [ "$connected" = false ]; then
        print_error "无法建立SSH连接"
        print_info "请确保："
        print_info "1. 服务器正在运行"
        print_info "2. SSH服务已启动"
        print_info "3. 防火墙允许SSH连接（端口22）"
        print_info "4. 正确的SSH密钥已添加到服务器"
        exit 1
    fi
}

# SSH命令包装
run_ssh() {
    if [ -z "$SSH_KEY" ]; then
        ssh "$USERNAME@$SERVER_IP" "$@"
    else
        ssh -i "$SSH_KEY" "$USERNAME@$SERVER_IP" "$@"
    fi
}

# SCP命令包装
run_scp() {
    local src="$1"
    local dst="$2"
    
    if [ -z "$SSH_KEY" ]; then
        scp "$src" "$USERNAME@$SERVER_IP:$dst"
    else
        scp -i "$SSH_KEY" "$src" "$USERNAME@$SERVER_IP:$dst"
    fi
}

# 检查本地文件
check_local_files() {
    print_info "检查本地项目文件..."
    
    local required_files=("app.py" "index.html" "styles.css" "script.js" "requirements.txt")
    local missing_files=()
    
    for file in "${required_files[@]}"; do
        if [ ! -f "$file" ]; then
            missing_files+=("$file")
        fi
    done
    
    if [ ${#missing_files[@]} -gt 0 ]; then
        print_error "缺少必要文件: ${missing_files[*]}"
        exit 1
    fi
    
    print_success "所有必要文件检查通过"
}

# 生成服务文件
generate_service_file() {
    print_info "生成Systemd服务文件..."
    
    cat > "$SERVICE_FILE" << EOF
[Unit]
Description=Currency Converter Web Application
After=network.target

[Service]
User=$USERNAME
Group=www-data
WorkingDirectory=$APP_DIR
Environment="PATH=$VENV_DIR/bin"
ExecStart=$VENV_DIR/bin/gunicorn -w 4 -b 127.0.0.1:5000 app:app
Restart=always
RestartSec=10
StandardOutput=journal
StandardError=journal

[Install]
WantedBy=multi-user.target
EOF
    
    print_success "服务文件已生成: $SERVICE_FILE"
}

# 生成Nginx配置
generate_nginx_config() {
    print_info "生成Nginx配置文件..."
    
    cat > "$NGINX_CONF" << EOF
server {
    listen 80;
    server_name $SERVER_IP;
    
    location / {
        proxy_pass http://127.0.0.1:5000;
        proxy_set_header Host \$host;
        proxy_set_header X-Real-IP \$remote_addr;
        proxy_set_header X-Forwarded-For \$proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto \$scheme;
        
        proxy_http_version 1.1;
        proxy_set_header Upgrade \$http_upgrade;
        proxy_set_header Connection "upgrade";
    }
    
    location /static/ {
        alias $APP_DIR/;
        expires 30d;
        add_header Cache-Control "public, immutable";
    }
    
    # 安全头
    add_header X-Frame-Options "SAMEORIGIN" always;
    add_header X-Content-Type-Options "nosniff" always;
    add_header X-XSS-Protection "1; mode=block" always;
    
    # Gzip压缩
    gzip on;
    gzip_vary on;
    gzip_min_length 1024;
    gzip_types text/plain text/css text/xml text/javascript application/javascript application/xml+rss application/json;
}
EOF
    
    print_success "Nginx配置已生成: $NGINX_CONF"
}

# 部署到服务器
deploy_to_server() {
    print_info "开始部署到服务器: $SERVER_IP"
    
    # 1. 创建应用目录
    print_info "创建应用目录..."
    run_ssh "sudo mkdir -p $APP_DIR && sudo chown -R $USERNAME:www-data $APP_DIR && sudo chmod -R 755 $APP_DIR"
    
    # 2. 上传核心文件
    print_info "上传项目文件到服务器..."
    run_scp "app.py" "$APP_DIR/"
    run_scp "index.html" "$APP_DIR/"
    run_scp "styles.css" "$APP_DIR/"
    run_scp "script.js" "$APP_DIR/"
    run_scp "requirements.txt" "$APP_DIR/"
    run_scp "README.md" "$APP_DIR/"
    
    # 3. 上传配置文件
    print_info "上传配置文件..."
    run_scp "$SERVICE_FILE" "/tmp/"
    run_scp "$NGINX_CONF" "/tmp/"
    
    # 4. 安装系统依赖
    print_info "安装系统依赖..."
    run_ssh "
        echo '更新系统包列表...'
        sudo apt update
        
        echo '安装Python和Nginx...'
        sudo apt install -y python3 python3-pip python3-venv nginx
        
        echo '创建Python虚拟环境...'
        cd $APP_DIR
        python3 -m venv venv
        source venv/bin/activate
        
        echo '安装Python依赖...'
        pip install --upgrade pip
        pip install -r requirements.txt
    "
    
    # 5. 配置系统服务
    print_info "配置Systemd服务..."
    run_ssh "
        echo '设置Systemd服务...'
        sudo mv /tmp/$SERVICE_FILE /etc/systemd/system/
        sudo systemctl daemon-reload
        sudo systemctl enable $APP_NAME
    "
    
    # 6. 配置Nginx
    print_info "配置Nginx反向代理..."
    run_ssh "
        echo '配置Nginx...'
        sudo mv /tmp/$NGINX_CONF /etc/nginx/sites-available/
        sudo ln -sf /etc/nginx/sites-available/$NGINX_CONF /etc/nginx/sites-enabled/
        
        echo '删除默认站点...'
        sudo rm -f /etc/nginx/sites-enabled/default
        
        echo '测试Nginx配置...'
        sudo nginx -t
    "
    
    # 7. 启动服务
    print_info "启动服务..."
    run_ssh "
        echo '重启Nginx...'
        sudo systemctl restart nginx
        
        echo '启动应用服务...'
        sudo systemctl start $APP_NAME
        
        echo '检查服务状态...'
        sudo systemctl status $APP_NAME --no-pager | head -20
    "
    
    print_success "部署完成！"
}

# 验证部署
verify_deployment() {
    print_info "验证部署结果..."
    
    # 等待服务启动
    sleep 5
    
    # 测试健康检查
    print_info "测试API健康检查..."
    if run_ssh "curl -s http://localhost:5000/api/health 2>/dev/null | grep -q 'healthy'"; then
        print_success "API健康检查通过"
    else
        print_warning "API健康检查失败，但服务可能仍在启动中"
    fi
    
    # 测试主页面
    print_info "测试主页面访问..."
    if run_ssh "curl -s -I http://localhost 2>/dev/null | head -1 | grep -q '200'"; then
        print_success "主页面访问正常"
    else
        print_warning "主页面访问可能有问题，检查Nginx配置"
    fi
}

# 显示部署信息
show_deployment_info() {
    echo ""
    echo "========================================="
    echo "         部署信息汇总"
    echo "========================================="
    echo "服务器IP:      $SERVER_IP"
    echo "用户名:        $USERNAME"
    echo "应用名称:      $APP_NAME"
    echo "应用目录:      $APP_DIR"
    echo "虚拟环境:      $VENV_DIR"
    echo "服务文件:      /etc/systemd/system/$SERVICE_FILE"
    echo "Nginx配置:     /etc/nginx/sites-available/$NGINX_CONF"
    echo ""
    echo "访问地址:      http://$SERVER_IP"
    echo ""
    echo "管理命令:"
    echo "  查看应用日志: sudo journalctl -u $APP_NAME -f"
    echo "  重启应用服务: sudo systemctl restart $APP_NAME"
    echo "  停止应用服务: sudo systemctl stop $APP_NAME"
    echo "  启动应用服务: sudo systemctl start $APP_NAME"
    echo "  应用服务状态: sudo systemctl status $APP_NAME"
    echo ""
    echo "Nginx管理:"
    echo "  测试配置:    sudo nginx -t"
    echo "  重载配置:    sudo systemctl reload nginx"
    echo "  Nginx日志:   sudo tail -f /var/log/nginx/error.log"
    echo ""
    echo "应用测试:"
    echo "  健康检查:    curl http://localhost/api/health"
    echo "  汇率数据:    curl http://localhost/api/exchange-rates"
    echo "========================================="
}

# 清理临时文件
cleanup() {
    print_info "清理临时文件..."
    rm -f "$SERVICE_FILE" "$NGINX_CONF"
    print_success "临时文件已清理"
}

# 主函数
main() {
    echo ""
    print_info "开始极简汇率换算器自动化部署"
    echo "========================================="
    
    # 检查SSH连接
    check_ssh_connection
    
    # 检查本地文件
    check_local_files
    
    # 生成配置文件
    generate_service_file
    generate_nginx_config
    
    # 确认部署
    echo ""
    print_warning "即将部署到服务器: $SERVER_IP"
    read -p "是否继续? (y/n): " -n 1 -r
    echo ""
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        print_info "部署已取消"
        cleanup
        exit 0
    fi
    
    # 执行部署
    deploy_to_server
    
    # 验证部署
    verify_deployment
    
    # 显示部署信息
    show_deployment_info
    
    # 清理临时文件
    cleanup
    
    echo ""
    print_success "自动化部署完成！"
    print_info "您现在可以通过 http://$SERVER_IP 访问汇率换算器"
}

# 执行主函数
main "$@"