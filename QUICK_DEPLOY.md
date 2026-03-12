# 极简汇率换算器 - 快速部署命令

## 🚀 一键部署命令（复制执行）

### 第一步：上传文件到服务器
```bash
# 打开终端，执行以下命令（一次性复制所有命令）
scp app.py index.html styles.css script.js requirements.txt server-deploy.sh zhen@49.233.245.223:/home/zhen/
```

### 第二步：登录服务器并执行部署
```bash
# 登录到您的云服务器
ssh zhen@49.233.245.223

# 在服务器上执行以下命令
cd /home/zhen
chmod +x server-deploy.sh
sudo bash server-deploy.sh
```

## 📋 分步部署命令

### 如果一键部署有问题，使用以下分步命令：

**1. 登录服务器**
```bash
ssh zhen@49.233.245.223
```

**2. 上传文件（从本地另一个终端执行）**
```bash
# 在本地计算机的新终端窗口执行
scp app.py index.html styles.css script.js requirements.txt zhen@49.233.245.223:/home/zhen/
```

**3. 在服务器上执行部署命令**
```bash
# 逐条执行以下命令

# 创建应用目录
sudo mkdir -p /opt/currency-converter
sudo chown -R zhen:www-data /opt/currency-converter
sudo chmod -R 755 /opt/currency-converter

# 复制文件到应用目录
sudo cp /home/zhen/app.py /home/zhen/index.html /home/zhen/styles.css /home/zhen/script.js /home/zhen/requirements.txt /opt/currency-converter/

# 安装系统依赖
sudo apt update
sudo apt install -y python3 python3-pip python3-venv nginx

# 设置Python环境
cd /opt/currency-converter
python3 -m venv venv
source venv/bin/activate
pip install --upgrade pip
pip install -r requirements.txt

# 创建Systemd服务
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

# 创建Nginx配置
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

# 启动服务
sudo systemctl restart nginx
sudo systemctl start currency-converter

# 等待服务启动
sleep 5

# 测试部署
curl http://localhost/api/health
curl -I http://localhost
```

## ✅ 验证部署

部署完成后，执行以下验证：

```bash
# 检查服务状态
sudo systemctl status currency-converter

# 测试API
curl http://49.233.245.223/api/health
curl http://49.233.245.223/api/exchange-rates

# 测试货币换算
curl -X POST http://49.233.245.223/api/convert \
  -H "Content-Type: application/json" \
  -d '{"amount": 100, "from": "CNY", "to": "USD"}'
```

## 🌐 访问应用

在浏览器中打开：
```
http://49.233.245.223
```

## 🔧 管理命令

```bash
# 查看日志
sudo journalctl -u currency-converter -f

# 重启应用
sudo systemctl restart currency-converter

# 查看Nginx日志
sudo tail -f /var/log/nginx/error.log
```

---

**部署总结**：
1. 执行第一步上传文件
2. 执行第二步部署脚本
3. 访问 http://49.233.245.223 验证

**预计时间**：5-10分钟完成部署