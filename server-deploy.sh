#!/bin/bash

# 极简汇率换算器 - 服务器端部署脚本
# 请在服务器上执行此脚本：49.233.245.223
# 使用方法：将本脚本上传到服务器，然后执行：bash server-deploy.sh

set -e

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# 配置变量
APP_NAME="currency-converter"
APP_DIR="/opt/$APP_NAME"
VENV_DIR="$APP_DIR/venv"
USERNAME=$(whoami)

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

# 检查是否为root或sudo权限
check_permissions() {
    if [ "$EUID" -ne 0 ]; then
        print_warning "需要root权限执行部分操作"
        print_info "将使用sudo执行需要权限的命令"
    fi
}

# 安装系统依赖
install_system_deps() {
    print_info "安装系统依赖..."
    
    sudo apt update
    sudo apt install -y python3 python3-pip python3-venv nginx
    
    print_success "系统依赖安装完成"
}

# 创建应用目录
create_app_directory() {
    print_info "创建应用目录..."
    
    sudo mkdir -p "$APP_DIR"
    sudo chown -R "$USERNAME:www-data" "$APP_DIR"
    sudo chmod -R 755 "$APP_DIR"
    
    print_success "应用目录创建完成: $APP_DIR"
}

# 这里需要您手动上传文件
# 请将以下文件上传到 $APP_DIR/ 目录：
# - app.py
# - index.html  
# - styles.css
# - script.js
# - requirements.txt
# - README.md

# 设置Python环境
setup_python_env() {
    print_info "设置Python虚拟环境..."
    
    cd "$APP_DIR"
    python3 -m venv venv
    source venv/bin/activate
    
    pip install --upgrade pip
    pip install -r requirements.txt
    
    print_success "Python环境设置完成"
}

# 创建Systemd服务文件
create_service_file() {
    print_info "创建Systemd服务文件..."
    
    sudo tee /etc/systemd/system/$APP_NAME.service > /dev/null << EOF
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
    
    print_success "Systemd服务文件创建完成"
}

# 配置Systemd服务
configure_systemd_service() {
    print_info "配置Systemd服务..."
    
    sudo systemctl daemon-reload
    sudo systemctl enable $APP_NAME
    
    print_success "Systemd服务配置完成"
}

# 创建Nginx配置
create_nginx_config() {
    print_info "创建Nginx配置文件..."
    
    sudo tee /etc/nginx/sites-available/$APP_NAME > /dev/null << EOF
server {
    listen 80;
    server_name _;
    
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
    
    print_success "Nginx配置文件创建完成"
}

# 配置Nginx
configure_nginx() {
    print_info "配置Nginx..."
    
    # 启用站点配置
    sudo ln -sf /etc/nginx/sites-available/$APP_NAME /etc/nginx/sites-enabled/
    
    # 删除默认站点
    sudo rm -f /etc/nginx/sites-enabled/default
    
    # 测试Nginx配置
    sudo nginx -t
    
    print_success "Nginx配置完成"
}

# 启动服务
start_services() {
    print_info "启动服务..."
    
    # 重启Nginx
    sudo systemctl restart nginx
    
    # 启动应用服务
    sudo systemctl start $APP_NAME
    
    # 等待服务启动
    sleep 3
    
    print_success "服务启动完成"
}

# 验证部署
verify_deployment() {
    print_info "验证部署..."
    
    # 检查服务状态
    print_info "检查Systemd服务状态..."
    sudo systemctl status $APP_NAME --no-pager | head -20
    
    # 测试健康检查
    print_info "测试API健康检查..."
    if curl -s http://localhost/api/health 2>/dev/null | grep -q "healthy"; then
        print_success "API健康检查通过"
    else
        print_warning "API健康检查失败，服务可能仍在启动中"
    fi
    
    # 测试主页面
    print_info "测试主页面访问..."
    if curl -s -I http://localhost 2>/dev/null | head -1 | grep -q "200"; then
        print_success "主页面访问正常"
    else
        print_warning "主页面访问测试失败"
    fi
}

# 显示部署信息
show_deployment_info() {
    local server_ip=$(curl -s ifconfig.me || hostname -I | awk '{print $1}')
    
    echo ""
    echo "========================================="
    echo "         部署信息汇总"
    echo "========================================="
    echo "服务器IP:      $server_ip"
    echo "用户名:        $USERNAME"
    echo "应用名称:      $APP_NAME"
    echo "应用目录:      $APP_DIR"
    echo "虚拟环境:      $VENV_DIR"
    echo ""
    echo "访问地址:      http://$server_ip"
    echo "              http://localhost"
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
    echo "  货币换算:    curl -X POST http://localhost/api/convert \\"
    echo "               -H 'Content-Type: application/json' \\"
    echo "               -d '{\"amount\": 100, \"from\": \"CNY\", \"to\": \"USD\"}'"
    echo "========================================="
}

# 主函数
main() {
    echo ""
    print_info "极简汇率换算器 - 服务器端部署脚本"
    echo "========================================="
    
    # 检查权限
    check_permissions
    
    # 确认部署
    print_warning "此脚本将在服务器上部署极简汇率换算器"
    print_info "部署前请确保："
    print_info "1. 已将项目文件上传到服务器"
    print_info "2. 文件位于正确目录或脚本所在目录"
    echo ""
    read -p "是否继续部署? (y/n): " -n 1 -r
    echo ""
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        print_info "部署已取消"
        exit 0
    fi
    
    # 执行部署步骤
    install_system_deps
    create_app_directory
    setup_python_env
    create_service_file
    configure_systemd_service
    create_nginx_config
    configure_nginx
    start_services
    verify_deployment
    
    # 显示部署信息
    show_deployment_info
    
    echo ""
    print_success "部署完成！"
    print_info "现在可以通过服务器IP访问汇率换算器"
}

# 执行主函数
main "$@"