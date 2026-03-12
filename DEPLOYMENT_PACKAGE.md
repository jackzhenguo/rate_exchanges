# 极简汇率换算器 - 部署包

## 📦 部署文件清单

本目录包含以下文件，用于部署到您的云服务器 `49.233.245.223`：

### 核心应用文件
1. `app.py` - Flask后端应用
2. `index.html` - 前端主页面
3. `styles.css` - 样式文件
4. `script.js` - 前端交互逻辑
5. `requirements.txt` - Python依赖列表

### 部署脚本
6. `server-deploy.sh` - **服务器端部署脚本**（主要使用）
7. `deploy.sh` - 本地自动化部署脚本（需要SSH密钥）
8. `deploy-auto.sh` - 自动化部署脚本（备用）

### 配置文件
9. `currency-converter.service` - Systemd服务文件
10. `nginx.conf` - Nginx配置文件

### 文档
11. `README.md` - 项目文档
12. `DEPLOYMENT_GUIDE.md` - 详细部署指南
13. `DEPLOYMENT_PACKAGE.md` - 本文件

## 🚀 快速部署指南

### 方法一：服务器端一键部署（推荐）

**步骤1：上传文件到服务器**
```bash
# 从本地计算机执行
scp -r app.py index.html styles.css script.js requirements.txt server-deploy.sh zhen@49.233.245.223:/home/zhen/
```

**步骤2：在服务器上执行部署**
```bash
# 登录到服务器
ssh zhen@49.233.245.223

# 在服务器上执行
cd /home/zhen
chmod +x server-deploy.sh
sudo bash server-deploy.sh
```

### 方法二：分步手动部署

**步骤1：登录服务器**
```bash
ssh zhen@49.233.245.223
```

**步骤2：创建应用目录**
```bash
sudo mkdir -p /opt/currency-converter
sudo chown -R zhen:www-data /opt/currency-converter
sudo chmod -R 755 /opt/currency-converter
```

**步骤3：上传文件到服务器**
从本地计算机执行：
```bash
scp app.py index.html styles.css script.js requirements.txt zhen@49.233.245.223:/opt/currency-converter/
```

**步骤4：安装系统依赖**
在服务器上执行：
```bash
sudo apt update
sudo apt install -y python3 python3-pip python3-venv nginx
```

**步骤5：设置Python环境**
```bash
cd /opt/currency-converter
python3 -m venv venv
source venv/bin/activate
pip install --upgrade pip
pip install -r requirements.txt
```

**步骤6：配置Systemd服务**
```bash
sudo tee /etc/systemd/system/currency-converter.service > /dev/null << 'EOF'
[Unit]
Description=Currency Converter Web Application
After=network.target

[Service]
User=zhen
Group=www-data
WorkingDirectory=/opt/currency-converter
Environment="PATH=/opt/currency-converter/venv/bin"
ExecStart=/opt/currency-converter/venv/bin/gunicorn -w 4 -b 127.0.0.1:5000 app:app
Restart=always
RestartSec=10
StandardOutput=journal
StandardError=journal

[Install]
WantedBy=multi-user.target
EOF

sudo systemctl daemon-reload
sudo systemctl enable currency-converter
```

**步骤7：配置Nginx**
```bash
sudo tee /etc/nginx/sites-available/currency-converter > /dev/null << 'EOF'
server {
    listen 80;
    server_name _;
    
    location / {
        proxy_pass http://127.0.0.1:5000;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
        
        proxy_http_version 1.1;
        proxy_set_header Upgrade $http_upgrade;
        proxy_set_header Connection "upgrade";
    }
    
    location /static/ {
        alias /opt/currency-converter/;
        expires 30d;
        add_header Cache-Control "public, immutable";
    }
    
    add_header X-Frame-Options "SAMEORIGIN" always;
    add_header X-Content-Type-Options "nosniff" always;
    add_header X-XSS-Protection "1; mode=block" always;
    
    gzip on;
    gzip_vary on;
    gzip_min_length 1024;
    gzip_types text/plain text/css text/xml text/javascript application/javascript application/xml+rss application/json;
}
EOF

sudo ln -sf /etc/nginx/sites-available/currency-converter /etc/nginx/sites-enabled/
sudo rm -f /etc/nginx/sites-enabled/default
sudo nginx -t
```

**步骤8：启动服务**
```bash
sudo systemctl restart nginx
sudo systemctl start currency-converter
```

**步骤9：验证部署**
```bash
# 检查服务状态
sudo systemctl status currency-converter

# 测试API
curl http://localhost/api/health
curl http://localhost/api/exchange-rates

# 测试网页访问
curl -I http://localhost
```

## 🔧 部署后配置

### 查看服务状态
```bash
# 查看应用日志
sudo journalctl -u currency-converter -f

# 查看Nginx日志
sudo tail -f /var/log/nginx/error.log

# 检查服务状态
sudo systemctl status currency-converter
```

### 管理命令
```bash
# 重启应用
sudo systemctl restart currency-converter

# 停止应用
sudo systemctl stop currency-converter

# 启动应用
sudo systemctl start currency-converter

# 重载Nginx配置
sudo systemctl reload nginx
```

### 测试应用功能
```bash
# 健康检查
curl http://49.233.245.223/api/health

# 获取汇率数据
curl http://49.233.245.223/api/exchange-rates

# 货币换算示例
curl -X POST http://49.233.245.223/api/convert \
  -H "Content-Type: application/json" \
  -d '{"amount": 100, "from": "CNY", "to": "USD"}'
```

## 🐛 故障排除

### 常见问题及解决方案

**问题1：端口被占用**
```bash
# 查看占用5000端口的进程
sudo netstat -tulpn | grep :5000

# 如果被占用，可以修改app.py中的端口
# 修改 CONFIG['port'] = 5001
```

**问题2：权限问题**
```bash
# 修复目录权限
sudo chown -R zhen:www-data /opt/currency-converter
sudo chmod -R 755 /opt/currency-converter
```

**问题3：Python依赖问题**
```bash
cd /opt/currency-converter
source venv/bin/activate
pip install --upgrade -r requirements.txt
```

**问题4：Nginx配置错误**
```bash
# 测试配置
sudo nginx -t

# 查看详细错误
sudo nginx -T | grep -A 5 -B 5 "error"
```

**问题5：服务启动失败**
```bash
# 查看详细错误日志
sudo journalctl -u currency-converter --no-pager -n 50

# 手动测试应用
cd /opt/currency-converter
source venv/bin/activate
python app.py
```

## 🔒 安全配置建议

### 1. 配置防火墙
```bash
# 允许HTTP端口
sudo ufw allow 80/tcp
sudo ufw allow 443/tcp  # 如果启用HTTPS

# 启用防火墙
sudo ufw enable
```

### 2. 启用HTTPS（可选）
```bash
# 安装Certbot
sudo apt install -y certbot python3-certbot-nginx

# 获取SSL证书（需要域名）
sudo certbot --nginx -d your-domain.com

# 自动续期证书
sudo certbot renew --dry-run
```

### 3. 安全更新
```bash
# 定期更新系统
sudo apt update && sudo apt upgrade -y

# 更新Python依赖
cd /opt/currency-converter
source venv/bin/activate
pip install --upgrade -r requirements.txt
```

## 📊 监控和维护

### 查看资源使用
```bash
# 查看内存和CPU使用
top -p $(pgrep -f "gunicorn\|python")

# 查看磁盘空间
df -h /opt

# 查看服务运行时间
systemctl status currency-converter | grep -i "active"
```

### 备份应用
```bash
# 备份整个应用目录
sudo tar -czf /backup/currency-converter-$(date +%Y%m%d).tar.gz /opt/currency-converter

# 备份Nginx配置
sudo cp /etc/nginx/sites-available/currency-converter /backup/
```

### 更新应用
```bash
# 1. 备份当前版本
sudo systemctl stop currency-converter
sudo tar -czf /backup/currency-converter-backup-$(date +%Y%m%d).tar.gz /opt/currency-converter

# 2. 上传新文件
# 从本地执行
scp app.py index.html styles.css script.js requirements.txt zhen@49.233.245.223:/opt/currency-converter/

# 3. 更新依赖
cd /opt/currency-converter
source venv/bin/activate
pip install -r requirements.txt

# 4. 重启服务
sudo systemctl start currency-converter
```

## 🌐 访问应用

部署完成后，可以通过以下方式访问：

1. **通过服务器IP**：`http://49.233.245.223`
2. **本地测试**：`http://localhost`（在服务器上）
3. **域名访问**：如果您有域名，可以配置Nginx使用域名

## 📞 技术支持

如果部署遇到问题：

1. **查看日志**：
   ```bash
   sudo journalctl -u currency-converter -n 100
   sudo tail -f /var/log/nginx/error.log
   ```

2. **测试API**：
   ```bash
   curl -v http://localhost/api/health
   curl -v http://localhost/api/exchange-rates
   ```

3. **简化测试**：
   ```bash
   cd /opt/currency-converter
   source venv/bin/activate
   python app.py
   # 然后在浏览器访问 http://服务器IP:5050
   ```

4. **检查网络**：
   ```bash
   # 检查端口是否开放
   sudo netstat -tulpn | grep :80
   sudo netstat -tulpn | grep :5000
   
   # 检查防火墙
   sudo ufw status
   ```

---

## ✅ 部署检查清单

- [ ] 已上传所有必要文件到服务器
- [ ] 已安装系统依赖（Python3, Nginx）
- [ ] 已创建Python虚拟环境并安装依赖
- [ ] 已配置Systemd服务
- [ ] 已配置Nginx反向代理
- [ ] 已启动所有服务
- [ ] 已通过浏览器访问测试
- [ ] 已测试API端点

---

**部署状态**：等待执行  
**服务器IP**：49.233.245.223  
**用户名**：zhen  
**应用目录**：/opt/currency-converter  
**访问地址**：http://49.233.245.223

**下一步**：请按照"方法一：服务器端一键部署"开始部署。