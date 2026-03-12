# 极简汇率换算器 - 部署指南

本文档提供将极简汇率换算器部署到云服务器的详细步骤。

## 📦 项目文件清单

部署前请确保以下文件存在：
- `app.py` - Flask后端应用
- `index.html` - 前端主页面
- `styles.css` - 样式文件
- `script.js` - 前端交互逻辑
- `requirements.txt` - Python依赖
- `README.md` - 项目文档
- `deploy.sh` - 自动化部署脚本
- `currency-converter.service` - Systemd服务文件
- `nginx.conf` - Nginx配置文件

## 🚀 快速部署（推荐）

### 步骤1：准备部署脚本
```bash
# 修改部署脚本中的服务器信息
chmod +x deploy.sh
```

编辑 `deploy.sh` 文件，修改以下变量：
```bash
SERVER_IP="你的服务器IP地址"
USERNAME="你的服务器用户名"  # 通常是 ubuntu 或 root
DOMAIN="你的域名（可选）"
```

### 步骤2：执行部署
```bash
./deploy.sh
```

脚本将自动完成：
1. 上传文件到服务器
2. 安装系统依赖
3. 配置Python虚拟环境
4. 设置Systemd服务
5. 配置Nginx反向代理
6. 启动应用

## 🔧 手动部署步骤

### 1. 服务器准备（Ubuntu/Debian）
```bash
# 更新系统
sudo apt update && sudo apt upgrade -y

# 安装必要软件
sudo apt install -y python3 python3-pip python3-venv nginx git

# 创建应用目录
sudo mkdir -p /opt/currency-converter
sudo chown -R $USER:www-data /opt/currency-converter
sudo chmod -R 755 /opt/currency-converter
```

### 2. 上传项目文件
```bash
# 本地执行
scp -r app.py index.html styles.css script.js requirements.txt README.md \
    username@your_server_ip:/opt/currency-converter/
```

### 3. 安装Python依赖
```bash
# 在服务器上执行
cd /opt/currency-converter
python3 -m venv venv
source venv/bin/activate
pip install -r requirements.txt
```

### 4. 配置Systemd服务
```bash
# 复制服务文件
sudo cp currency-converter.service /etc/systemd/system/

# 启用服务
sudo systemctl daemon-reload
sudo systemctl enable currency-converter
sudo systemctl start currency-converter

# 检查服务状态
sudo systemctl status currency-converter
```

### 5. 配置Nginx
```bash
# 复制Nginx配置
sudo cp nginx.conf /etc/nginx/sites-available/currency-converter

# 启用站点
sudo ln -s /etc/nginx/sites-available/currency-converter /etc/nginx/sites-enabled/

# 删除默认站点
sudo rm -f /etc/nginx/sites-enabled/default

# 测试配置
sudo nginx -t

# 重启Nginx
sudo systemctl restart nginx
```

## 🌐 访问应用

部署完成后，可以通过以下方式访问：

1. **直接IP访问**: `http://你的服务器IP`
2. **域名访问**（如果配置了域名）: `http://你的域名`
3. **本地测试**（如果允许）: `http://localhost`

## ⚙️ 配置说明

### 修改应用端口
编辑 `app.py`，修改 `CONFIG` 字典中的 `port` 值：
```python
CONFIG = {
    'port': 5000,  # 修改为想要的端口
    # ... 其他配置
}
```

### 修改支持的货币
编辑 `app.py`，修改 `default_rates` 字典：
```python
'default_rates': {
    'CNY': 1.0,
    'USD': 0.14,
    'EUR': 0.13,
    # 添加或删除货币
}
```

### 修改缓存时间
```python
'cache_timeout': 1800,  # 30分钟，单位：秒
```

## 🔍 故障排除

### 查看日志
```bash
# 查看应用日志
sudo journalctl -u currency-converter -f

# 查看Nginx访问日志
sudo tail -f /var/log/nginx/access.log

# 查看Nginx错误日志
sudo tail -f /var/log/nginx/error.log
```

### 常见问题

1. **端口被占用**
   ```bash
   # 查看占用端口的进程
   sudo netstat -tulpn | grep :5000
   
   # 停止占用进程或修改应用端口
   ```

2. **权限问题**
   ```bash
   # 修复目录权限
   sudo chown -R www-data:www-data /opt/currency-converter
   sudo chmod -R 755 /opt/currency-converter
   ```

3. **Python依赖问题**
   ```bash
   # 重新安装依赖
   cd /opt/currency-converter
   source venv/bin/activate
   pip install --upgrade -r requirements.txt
   ```

4. **Nginx配置错误**
   ```bash
   # 测试配置
   sudo nginx -t
   
   # 查看错误详情
   sudo nginx -T | grep -A 5 -B 5 "error"
   ```

## 🔒 安全建议

1. **启用防火墙**
   ```bash
   sudo ufw allow 80/tcp
   sudo ufw allow 443/tcp  # 如果启用HTTPS
   sudo ufw enable
   ```

2. **配置HTTPS**（推荐）
   - 使用Let's Encrypt获取免费SSL证书
   - 修改 `nginx.conf` 中的HTTPS配置
   - 设置HTTP重定向到HTTPS

3. **定期更新**
   ```bash
   # 更新系统
   sudo apt update && sudo apt upgrade -y
   
   # 更新Python依赖
   pip install --upgrade -r requirements.txt
   ```

4. **备份数据**
   ```bash
   # 备份应用目录
   tar -czf currency-converter-backup-$(date +%Y%m%d).tar.gz /opt/currency-converter
   
   # 备份Nginx配置
   cp /etc/nginx/sites-available/currency-converter ~/backup/
   ```

## 📈 性能监控

### 查看资源使用
```bash
# 查看内存和CPU使用
top -p $(pgrep -f "gunicorn\|python")

# 查看磁盘空间
df -h /opt
```

### 监控服务状态
```bash
# 设置监控脚本
*/5 * * * * /usr/bin/curl -s http://localhost/api/health > /dev/null || systemctl restart currency-converter
```

## 🔄 更新应用

### 小版本更新
```bash
# 1. 上传新文件
scp app.py index.html styles.css script.js username@server:/opt/currency-converter/

# 2. 重启服务
sudo systemctl restart currency-converter
```

### 大版本更新
```bash
# 1. 停止服务
sudo systemctl stop currency-converter

# 2. 备份当前版本
cd /opt
tar -czf currency-converter-backup-$(date +%Y%m%d).tar.gz currency-converter

# 3. 上传新版本
scp -r * username@server:/opt/currency-converter/

# 4. 更新依赖
cd /opt/currency-converter
source venv/bin/activate
pip install -r requirements.txt

# 5. 重启服务
sudo systemctl start currency-converter
```

## 📞 支持与帮助

如果遇到问题：

1. **检查日志**：首先查看应用和Nginx日志
2. **测试API**：使用 `curl` 测试API端点
3. **简化测试**：尝试直接运行 `python app.py` 测试
4. **查阅文档**：查看 `README.md` 获取更多信息

---

**部署完成！** 🎉

您的极简汇率换算器现在应该可以通过服务器IP或域名访问了。如有问题，请参考上述故障排除步骤。