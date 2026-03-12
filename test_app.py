#!/usr/bin/env python3
"""
极简汇率换算器 - 测试脚本
"""

import requests
import json
import sys

def test_health_check():
    """测试健康检查"""
    print("测试健康检查端点...")
    try:
        response = requests.get("http://127.0.0.1:5050/api/health", timeout=5)
        if response.status_code == 200:
            data = response.json()
            print(f"  ✓ 健康检查通过: {data['status']}")
            return True
        else:
            print(f"  ✗ 健康检查失败: HTTP {response.status_code}")
            return False
    except Exception as e:
        print(f"  ✗ 健康检查异常: {e}")
        return False

def test_exchange_rates():
    """测试汇率数据"""
    print("测试汇率数据端点...")
    try:
        response = requests.get("http://127.0.0.1:5050/api/exchange-rates", timeout=5)
        if response.status_code == 200:
            data = response.json()
            if data['success'] and 'rates' in data:
                print(f"  ✓ 汇率数据获取成功")
                print(f"     基准货币: {data['base']}")
                print(f"     支持货币数量: {len(data['rates'])}")
                return True
            else:
                print(f"  ✗ 汇率数据格式错误")
                return False
        else:
            print(f"  ✗ 汇率数据请求失败: HTTP {response.status_code}")
            return False
    except Exception as e:
        print(f"  ✗ 汇率数据异常: {e}")
        return False

def test_currency_conversion():
    """测试货币换算"""
    print("测试货币换算端点...")
    
    test_cases = [
        {"amount": 100, "from": "CNY", "to": "USD"},
        {"amount": 50, "from": "USD", "to": "CNY"},
        {"amount": 1000, "from": "CNY", "to": "JPY"},
        {"amount": 100, "from": "EUR", "to": "USD"},
    ]
    
    all_passed = True
    
    for i, test_case in enumerate(test_cases, 1):
        try:
            response = requests.post(
                "http://127.0.0.1:5050/api/convert",
                json=test_case,
                timeout=5
            )
            
            if response.status_code == 200:
                data = response.json()
                if data['success']:
                    print(f"  ✓ 测试用例 {i}: {test_case['amount']} {test_case['from']} → {data['result']:.2f} {test_case['to']}")
                else:
                    print(f"  ✗ 测试用例 {i} 失败: {data.get('error', '未知错误')}")
                    all_passed = False
            else:
                print(f"  ✗ 测试用例 {i} HTTP错误: {response.status_code}")
                all_passed = False
                
        except Exception as e:
            print(f"  ✗ 测试用例 {i} 异常: {e}")
            all_passed = False
    
    return all_passed

def test_main_page():
    """测试主页面"""
    print("测试主页面...")
    try:
        response = requests.get("http://127.0.0.1:5050/", timeout=5)
        if response.status_code == 200:
            content = response.text
            if "<title>极简汇率换算器</title>" in content:
                print("  ✓ 主页面加载成功")
                return True
            else:
                print("  ✗ 主页面内容异常")
                return False
        else:
            print(f"  ✗ 主页面请求失败: HTTP {response.status_code}")
            return False
    except Exception as e:
        print(f"  ✗ 主页面异常: {e}")
        return False

def test_api_status():
    """测试API状态"""
    print("测试API状态端点...")
    try:
        response = requests.get("http://127.0.0.1:5050/api/status", timeout=5)
        if response.status_code == 200:
            data = response.json()
            if data['success']:
                print(f"  ✓ API状态正常")
                print(f"     缓存年龄: {data['cache_age_seconds']}秒")
                print(f"     缓存有效: {data['cache_valid']}")
                print(f"     汇率数量: {data['rates_count']}")
                return True
            else:
                print(f"  ✗ API状态返回失败")
                return False
        else:
            print(f"  ✗ API状态请求失败: HTTP {response.status_code}")
            return False
    except Exception as e:
        print(f"  ✗ API状态异常: {e}")
        return False

def main():
    """主测试函数"""
    print("=" * 60)
    print("极简汇率换算器 - 系统测试")
    print("=" * 60)
    
    # 检查服务器是否运行
    print("检查服务器状态...")
    try:
        requests.get("http://127.0.0.1:5050/", timeout=2)
        print("  ✓ 服务器正在运行")
    except:
        print("  ✗ 服务器未运行，请先启动服务器")
        print("    命令: python app.py")
        sys.exit(1)
    
    # 执行测试
    tests = [
        ("健康检查", test_health_check),
        ("主页面", test_main_page),
        ("汇率数据", test_exchange_rates),
        ("货币换算", test_currency_conversion),
        ("API状态", test_api_status),
    ]
    
    results = []
    
    for test_name, test_func in tests:
        print(f"\n{test_name}:")
        result = test_func()
        results.append((test_name, result))
    
    # 显示测试结果
    print("\n" + "=" * 60)
    print("测试结果汇总:")
    print("=" * 60)
    
    passed = 0
    total = len(results)
    
    for test_name, result in results:
        status = "✓ 通过" if result else "✗ 失败"
        print(f"  {test_name:15} {status}")
        if result:
            passed += 1
    
    print(f"\n总计: {passed}/{total} 项测试通过")
    
    if passed == total:
        print("🎉 所有测试通过！应用运行正常。")
        return 0
    else:
        print("⚠️  部分测试失败，请检查应用配置。")
        return 1

if __name__ == "__main__":
    sys.exit(main())