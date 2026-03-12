# 极简汇率换算器

一个极简的实时汇率换算单页Web应用，包含前端界面和Python后端API。

## 功能特点

- 🚀 **实时汇率**：从多个免费API获取最新汇率数据
- 💫 **极简设计**：现代化、响应式界面
- 🔄 **智能缓存**：30分钟缓存，减少API调用
- 📱 **移动友好**：完全响应式设计
- 🔧 **RESTful API**：提供完整的汇率数据接口
- 🛡️ **错误恢复**：API失败时使用备用数据

## 技术栈

### 前端
- HTML5 / CSS3 (Flexbox & Grid)
- Vanilla JavaScript (ES6+)
- Font Awesome 图标
- 响应式设计

### 后端
- Python 3.8+
- Flask Web框架
- Flask-CORS 跨域支持
- Requests HTTP客户端
- Gunicorn WSGI服务器

## 快速开始

### 1. 环境要求
- Python 3.8 或更高版本
- pip (Python包管理器)

### 2. 安装依赖
```bash
pip install -r requirements.txt
```

### 3. 运行开发服务器
```bash
python app.py
```

访问 http://localhost:5000

### 4. 生产环境部署
```bash
# 使用gunicorn运行
gunicorn -w 4 -b 0.0.0.0:5000 app:app

# 或使用系统服务
sudo cp currency-converter.service /etc/systemd/system/
sudo systemctl daemon-reload
sudo systemctl enable currency-converter
sudo systemctl start currency-converter
```

## 项目结构

```
currency-converter/
├── app.py              # Flask后端应用
├── index.html          # 前端主页面
├── styles.css          # 样式文件
├── script.js           # 前端交互逻辑
├── requirements.txt    # Python依赖
├── README.md           # 项目文档
├── deploy.sh           # 部署脚本
├── nginx.conf          # Nginx配置示例
├── currency-converter.service  # Systemd服务文件
└── .gitignore          # Git忽略文件
```

## API文档

### 健康检查
```
GET /api/health
```
检查服务状态

### 获取汇率数据
```
GET /api/exchange-rates?base=CNY
```
获取以CNY为基准的汇率数据

### 货币换算
```
POST /api/convert
Content-Type: application/json

{
  "amount": 100,
  "from": "CNY",
  "to": "USD"
}
```

### 获取支持的货币
```
GET /api/currencies
```

### 获取API状态
```
GET /api/status
```

## 部署指南

### 使用部署脚本
```bash
# 修改部署脚本中的服务器信息
chmod +x deploy.sh
./deploy.sh
```

### 手动部署步骤

1. **服务器准备**
   ```bash
   # 更新系统
   sudo apt update && sudo apt upgrade -y
   
   # 安装Python和pip
   sudo apt install python3 python3-pip python3-venv -y
   
   # 安装Nginx
   sudo apt install nginx -y
   ```

2. **项目部署**
   ```bash
   # 克隆项目
   git clone <repository-url>
   cd currency-converter
   
   # 创建虚拟环境
   python3 -m venv venv
   source venv/bin/activate
   
   # 安装依赖
   pip install -r requirements.txt
   ```

3. **配置系统服务**
   ```bash
   # 复制服务文件
   sudo cp currency-converter.service /etc/systemd/system/
   
   # 启用并启动服务
   sudo systemctl daemon-reload
   sudo systemctl enable currency-converter
   sudo systemctl start currency-converter
   ```

4. **配置Nginx反向代理**
   ```bash
   # 复制Nginx配置
   sudo cp nginx.conf /etc/nginx/sites-available/currency-converter
   
   # 启用站点
   sudo ln -s /etc/nginx/sites-available/currency-converter /etc/nginx/sites-enabled/
   
   # 测试并重启Nginx
   sudo nginx -t
   sudo systemctl restart nginx
   ```

## 配置选项

可以通过修改 `app.py` 中的 `CONFIG` 字典来调整：

- `port`: 服务端口 (默认: 5000)
- `cache_timeout`: 缓存超时时间 (默认: 1800秒)
- `default_rates`: 默认汇率数据
- `api_keys`: 汇率API端点

## 汇率数据源

应用使用多个免费汇率API，包括：
1. ExchangeRate-API (主API)
2. Frankfurter.app (备用API)
3. 内置默认汇率 (所有API都失败时使用)

## 故障排除

### 常见问题

1. **API无法连接**
   - 检查网络连接
   - 验证API端点是否可用
   - 查看应用日志获取详细信息

2. **汇率数据不更新**
   - 检查缓存时间设置
   - 手动刷新汇率数据
   - 查看API响应状态

3. **服务无法启动**
   - 检查端口是否被占用
   - 验证Python依赖是否正确安装
   - 查看系统日志：`journalctl -u currency-converter`

### 日志查看
```bash
# 查看应用日志
sudo journalctl -u currency-converter -f

# 查看Nginx访问日志
sudo tail -f /var/log/nginx/access.log

# 查看Nginx错误日志
sudo tail -f /var/log/nginx/error.log
```

## 性能优化

- ✅ 汇率数据缓存30分钟
- ✅ 使用LRU缓存减少API调用
- ✅ 静态文件由Nginx直接服务
- ✅ Gunicorn多worker处理并发请求
- ✅ 前端防抖优化用户体验

## 安全性

- ✅ CORS配置限制跨域访问
- ✅ 输入验证和清理
- ✅ API错误处理
- ✅ 安全的默认配置
- ✅ 生产环境禁用调试模式

## 许可证

MIT License

## 贡献

欢迎提交Issue和Pull Request！

1. Fork项目
2. 创建功能分支
3. 提交更改
4. 推送到分支
5. 创建Pull Request

## 联系

如有问题或建议，请通过以下方式联系：
- 提交GitHub Issue
- 发送电子邮件

---

**数据声明**: 汇率数据仅供参考，实际汇率以银行公布为准。