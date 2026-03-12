#!/usr/bin/env python3
"""
极简汇率换算器 - Flask 后端API
提供实时汇率数据和换算功能
"""

import os
import json
import time
import requests
from datetime import datetime
from flask import Flask, request, jsonify, send_from_directory
from flask_cors import CORS
from functools import lru_cache
import logging

# 配置日志
logging.basicConfig(
    level=logging.INFO,
    format='%(asctime)s - %(name)s - %(levelname)s - %(message)s'
)
logger = logging.getLogger(__name__)

# 创建 Flask 应用
app = Flask(__name__, static_folder='.', static_url_path='')
CORS(app)  # 启用跨域资源共享

# 配置
CONFIG = {
    'port': 5050,
    'host': '0.0.0.0',
    'debug': True,
    'cache_timeout': 1800,  # 30分钟缓存
    'api_keys': {
        # 免费汇率API，不需要API密钥
        'exchange_rate_api': 'https://api.exchangerate-api.com/v4/latest/CNY',
        'backup_api': 'https://api.frankfurter.app/latest'
    },
    'default_rates': {
        'CNY': 1.0,
        'USD': 0.138,   # 1 CNY = 0.138 USD
        'EUR': 0.128,   # 1 CNY = 0.128 EUR
        'JPY': 15.2,    # 1 CNY = 15.2 JPY
        'GBP': 0.109,   # 1 CNY = 0.109 GBP
        'HKD': 1.09     # 1 CNY = 1.09 HKD
    }
}

# 汇率缓存
exchange_rates_cache = {
    'rates': {},
    'timestamp': 0,
    'base': 'CNY'
}

class ExchangeRateAPI:
    """汇率API管理类"""
    
    def __init__(self):
        self.cache_timeout = CONFIG['cache_timeout']
        self.api_urls = CONFIG['api_keys']
    
    def is_cache_valid(self):
        """检查缓存是否有效"""
        current_time = time.time()
        cache_age = current_time - exchange_rates_cache['timestamp']
        return cache_age < self.cache_timeout and exchange_rates_cache['rates']
    
    @lru_cache(maxsize=1)
    def fetch_exchange_rates(self, force_refresh=False):
        """获取汇率数据"""
        
        # 如果缓存有效且不强制刷新，返回缓存数据
        if not force_refresh and self.is_cache_valid():
            logger.info("使用缓存的汇率数据")
            return exchange_rates_cache['rates']
        
        logger.info("正在获取实时汇率数据...")
        
        # 尝试多个API源
        api_sources = [
            ('exchange_rate_api', self.api_urls['exchange_rate_api']),
            ('backup_api', f"{self.api_urls['backup_api']}?base=CNY"),
        ]
        
        for source_name, api_url in api_sources:
            try:
                logger.info(f"尝试从 {source_name} 获取数据: {api_url}")
                response = requests.get(api_url, timeout=10)
                
                if response.status_code == 200:
                    data = response.json()
                    
                    # 解析不同API的响应格式
                    if source_name == 'exchange_rate_api':
                        rates = data.get('rates', {})
                        base = data.get('base', 'CNY')
                    elif source_name == 'backup_api':
                        rates = data.get('rates', {})
                        base = data.get('base', 'CNY')
                    else:
                        rates = {}
                        base = 'CNY'
                    
                    # 确保包含我们支持的货币
                    supported_rates = {}
                    for currency in CONFIG['default_rates'].keys():
                        if currency in rates:
                            supported_rates[currency] = rates[currency]
                        else:
                            # 使用默认值作为后备
                            supported_rates[currency] = CONFIG['default_rates'][currency]
                    
                    # 更新缓存
                    exchange_rates_cache['rates'] = supported_rates
                    exchange_rates_cache['timestamp'] = time.time()
                    exchange_rates_cache['base'] = base
                    
                    logger.info(f"成功从 {source_name} 获取汇率数据")
                    logger.info(f"汇率数据: {supported_rates}")
                    
                    return supported_rates
                    
            except requests.exceptions.RequestException as e:
                logger.warning(f"API {source_name} 请求失败: {e}")
                continue
            except json.JSONDecodeError as e:
                logger.warning(f"API {source_name} 响应解析失败: {e}")
                continue
        
        # 所有API都失败，使用默认汇率
        logger.warning("所有API请求失败，使用默认汇率数据")
        exchange_rates_cache['rates'] = CONFIG['default_rates']
        exchange_rates_cache['timestamp'] = time.time()
        exchange_rates_cache['base'] = 'CNY'
        
        return CONFIG['default_rates']
    
    def convert_currency(self, amount, from_currency, to_currency):
        """货币换算"""
        
        # 获取汇率数据
        rates = self.fetch_exchange_rates()
        
        # 检查货币是否支持
        if from_currency not in rates or to_currency not in rates:
            return None, None
        
        # 以CNY为基准进行换算
        if from_currency == 'CNY':
            cny_amount = amount
        else:
            # 将源货币转换为CNY
            cny_amount = amount / rates[from_currency]
        
        # 将CNY转换为目标货币
        if to_currency == 'CNY':
            result = cny_amount
        else:
            result = cny_amount * rates[to_currency]
        
        # 计算直接汇率
        rate = rates[to_currency] / rates[from_currency] if from_currency != to_currency else 1.0
        
        return result, rate

# 创建API管理器实例
api_manager = ExchangeRateAPI()

# API路由
@app.route('/')
def index():
    """主页面"""
    return send_from_directory('.', 'index.html')

@app.route('/api/health')
def health_check():
    """健康检查端点"""
    return jsonify({
        'status': 'healthy',
        'service': 'currency-converter-api',
        'timestamp': datetime.now().isoformat(),
        'version': '1.0.0'
    })

@app.route('/api/exchange-rates')
def get_exchange_rates():
    """获取汇率数据"""
    try:
        base_currency = request.args.get('base', 'CNY')
        
        # 目前只支持以CNY为基准
        if base_currency != 'CNY':
            return jsonify({
                'success': False,
                'error': f'Currently only support CNY as base currency'
            }), 400
        
        rates = api_manager.fetch_exchange_rates()
        
        return jsonify({
            'success': True,
            'base': 'CNY',
            'rates': rates,
            'timestamp': exchange_rates_cache['timestamp'],
            'date': datetime.fromtimestamp(exchange_rates_cache['timestamp']).isoformat()
        })
        
    except Exception as e:
        logger.error(f"获取汇率数据时出错: {e}")
        return jsonify({
            'success': False,
            'error': str(e)
        }), 500

@app.route('/api/convert', methods=['POST'])
def convert_currency():
    """货币换算"""
    try:
        data = request.get_json()
        
        # 验证输入
        required_fields = ['amount', 'from', 'to']
        for field in required_fields:
            if field not in data:
                return jsonify({
                    'success': False,
                    'error': f'Missing required field: {field}'
                }), 400
        
        amount = float(data['amount'])
        from_currency = data['from'].upper()
        to_currency = data['to'].upper()
        
        # 验证金额
        if amount < 0:
            return jsonify({
                'success': False,
                'error': 'Amount must be positive'
            }), 400
        
        # 执行换算
        result, rate = api_manager.convert_currency(amount, from_currency, to_currency)
        
        if result is None:
            return jsonify({
                'success': False,
                'error': f'Unsupported currency pair: {from_currency} to {to_currency}'
            }), 400
        
        return jsonify({
            'success': True,
            'amount': amount,
            'from': from_currency,
            'to': to_currency,
            'result': round(result, 4),
            'rate': round(rate, 6),
            'timestamp': time.time()
        })
        
    except ValueError as e:
        logger.error(f"输入验证失败: {e}")
        return jsonify({
            'success': False,
            'error': 'Invalid input format'
        }), 400
    except Exception as e:
        logger.error(f"货币换算时出错: {e}")
        return jsonify({
            'success': False,
            'error': str(e)
        }), 500

@app.route('/api/currencies')
def get_supported_currencies():
    """获取支持的货币列表"""
    rates = api_manager.fetch_exchange_rates()
    
    currencies = [
        {'code': code, 'name': self._get_currency_name(code)}
        for code in rates.keys()
    ]
    
    return jsonify({
        'success': True,
        'currencies': currencies,
        'count': len(currencies)
    })
    
    def _get_currency_name(self, code):
        """获取货币名称"""
        names = {
            'CNY': '人民币',
            'USD': '美元',
            'EUR': '欧元',
            'JPY': '日元',
            'GBP': '英镑',
            'HKD': '港币'
        }
        return names.get(code, code)

@app.route('/api/status')
def get_api_status():
    """获取API状态"""
    cache_age = time.time() - exchange_rates_cache['timestamp']
    cache_valid = cache_age < CONFIG['cache_timeout']
    
    return jsonify({
        'success': True,
        'status': 'operational' if cache_valid else 'stale',
        'cache_age_seconds': round(cache_age, 2),
        'cache_valid': cache_valid,
        'rates_count': len(exchange_rates_cache['rates']),
        'last_updated': datetime.fromtimestamp(exchange_rates_cache['timestamp']).isoformat() if exchange_rates_cache['timestamp'] > 0 else None,
        'base_currency': exchange_rates_cache['base']
    })

# 错误处理
@app.errorhandler(404)
def not_found(error):
    return jsonify({
        'success': False,
        'error': 'Resource not found'
    }), 404

@app.errorhandler(500)
def internal_error(error):
    logger.error(f"服务器内部错误: {error}")
    return jsonify({
        'success': False,
        'error': 'Internal server error'
    }), 500

if __name__ == '__main__':
    # 预加载汇率数据
    logger.info("启动应用，预加载汇率数据...")
    api_manager.fetch_exchange_rates()
    
    # 启动服务器
    logger.info(f"启动汇率换算器服务在 {CONFIG['host']}:{CONFIG['port']}")
    app.run(
        host=CONFIG['host'],
        port=CONFIG['port'],
        debug=CONFIG['debug']
    )