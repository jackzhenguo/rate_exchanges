class CurrencyConverter {
    constructor() {
        const appBase = window.location.pathname.startsWith('/rate-exchanges') ? '/rate-exchanges' : '';
        this.baseUrl = `${window.location.origin}${appBase}/api`;
        this.cacheDuration = 30 * 60 * 1000; // 30分钟缓存
        this.currencies = ['CNY', 'USD', 'EUR', 'JPY', 'GBP', 'HKD'];
        this.exchangeRates = {};
        this.lastUpdated = null;
        
        this.init();
    }
    
    init() {
        this.bindEvents();
        this.checkBackendStatus();
        this.loadExchangeRates();
        
        // 每5分钟检查一次后端状态
        setInterval(() => this.checkBackendStatus(), 5 * 60 * 1000);
        
        // 每30分钟刷新汇率数据
        setInterval(() => this.loadExchangeRates(), 30 * 60 * 1000);
        
        // 初始换算
        this.convert();
    }
    
    bindEvents() {
        // 绑定换算按钮
        document.getElementById('convert-btn').addEventListener('click', () => this.convert());
        
        // 绑定刷新按钮
        document.getElementById('refresh-btn').addEventListener('click', () => {
            this.loadExchangeRates(true);
        });
        
        // 绑定交换按钮
        document.getElementById('swap-btn').addEventListener('click', () => this.swapCurrencies());
        
        // 绑定输入框回车键
        document.getElementById('amount').addEventListener('keypress', (e) => {
            if (e.key === 'Enter') {
                this.convert();
            }
        });
        
        // 绑定货币选择变化
        document.getElementById('from-currency').addEventListener('change', () => this.convert());
        document.getElementById('to-currency').addEventListener('change', () => this.convert());
        
        // 绑定金额输入变化
        document.getElementById('amount').addEventListener('input', () => this.debouncedConvert());
    }
    
    // 防抖函数，避免频繁调用
    debouncedConvert() {
        if (this.debounceTimer) clearTimeout(this.debounceTimer);
        this.debounceTimer = setTimeout(() => this.convert(), 300);
    }
    
    // 检查后端状态
    async checkBackendStatus() {
        try {
            const response = await fetch(`${this.baseUrl}/health`);
            if (response.ok) {
                const data = await response.json();
                document.getElementById('backend-status').textContent = '连接正常';
                document.getElementById('backend-status').className = 'status-value connected';
                return true;
            } else {
                throw new Error('后端响应异常');
            }
        } catch (error) {
            console.error('后端连接失败:', error);
            document.getElementById('backend-status').textContent = '连接失败';
            document.getElementById('backend-status').className = 'status-value disconnected';
            return false;
        }
    }
    
    // 加载汇率数据
    async loadExchangeRates(forceRefresh = false) {
        const cacheKey = 'exchangeRatesCache';
        const cacheTimeKey = 'exchangeRatesTimestamp';
        
        // 检查缓存
        if (!forceRefresh) {
            const cachedRates = localStorage.getItem(cacheKey);
            const cachedTime = localStorage.getItem(cacheTimeKey);
            
            if (cachedRates && cachedTime) {
                const age = Date.now() - parseInt(cachedTime);
                if (age < this.cacheDuration) {
                    this.exchangeRates = JSON.parse(cachedRates);
                    this.lastUpdated = new Date(parseInt(cachedTime));
                    this.updateLastUpdatedDisplay();
                    this.convert();
                    return;
                }
            }
        }
        
        // 显示加载状态
        document.getElementById('rate-info').textContent = '汇率: 加载中...';
        document.getElementById('result').textContent = '--';
        
        try {
            // 尝试从后端API获取汇率
            const response = await fetch(`${this.baseUrl}/exchange-rates?base=CNY`);
            
            if (response.ok) {
                const data = await response.json();
                
                if (data.success && data.rates) {
                    this.exchangeRates = data.rates;
                    this.lastUpdated = new Date();
                    
                    // 缓存数据
                    localStorage.setItem(cacheKey, JSON.stringify(this.exchangeRates));
                    localStorage.setItem(cacheTimeKey, this.lastUpdated.getTime().toString());
                    
                    this.updateLastUpdatedDisplay();
                    this.convert();
                    
                    console.log('汇率数据加载成功:', this.exchangeRates);
                } else {
                    throw new Error(data.error || '数据格式错误');
                }
            } else {
                throw new Error(`HTTP ${response.status}`);
            }
        } catch (error) {
            console.error('汇率数据加载失败:', error);
            
            // 使用备用数据或缓存数据
            document.getElementById('rate-info').textContent = '汇率: 使用缓存数据';
            
            // 如果完全没有数据，使用预设的默认汇率
            if (Object.keys(this.exchangeRates).length === 0) {
                this.useDefaultRates();
            }
            
            this.convert();
        }
    }
    
    // 使用默认汇率（当API不可用时）
    useDefaultRates() {
        this.exchangeRates = {
            CNY: 1,
            USD: 0.14,
            EUR: 0.13,
            JPY: 15.2,
            GBP: 0.11,
            HKD: 1.09
        };
        this.lastUpdated = new Date();
        
        // 缓存默认数据
        localStorage.setItem('exchangeRatesCache', JSON.stringify(this.exchangeRates));
        localStorage.setItem('exchangeRatesTimestamp', this.lastUpdated.getTime().toString());
        
        this.updateLastUpdatedDisplay();
    }
    
    // 更新最后更新时间显示
    updateLastUpdatedDisplay() {
        if (this.lastUpdated) {
            const timeStr = this.lastUpdated.toLocaleTimeString('zh-CN');
            const dateStr = this.lastUpdated.toLocaleDateString('zh-CN');
            document.getElementById('last-updated').textContent = `${dateStr} ${timeStr}`;
        }
    }
    
    // 交换货币
    swapCurrencies() {
        const fromSelect = document.getElementById('from-currency');
        const toSelect = document.getElementById('to-currency');
        
        const tempValue = fromSelect.value;
        fromSelect.value = toSelect.value;
        toSelect.value = tempValue;
        
        this.convert();
    }
    
    // 执行换算
    async convert() {
        const amount = parseFloat(document.getElementById('amount').value);
        const fromCurrency = document.getElementById('from-currency').value;
        const toCurrency = document.getElementById('to-currency').value;
        
        // 验证输入
        if (isNaN(amount) || amount < 0) {
            document.getElementById('result').textContent = '无效金额';
            document.getElementById('rate-info').textContent = '请输入有效的正数金额';
            return;
        }
        
        // 如果货币相同，直接返回
        if (fromCurrency === toCurrency) {
            document.getElementById('result').textContent = amount.toFixed(2);
            document.getElementById('rate-info').textContent = '汇率: 1.0000 (相同货币)';
            return;
        }
        
        // 检查是否有汇率数据
        if (Object.keys(this.exchangeRates).length === 0) {
            document.getElementById('result').textContent = '--';
            document.getElementById('rate-info').textContent = '汇率: 数据加载中...';
            return;
        }
        
        // 计算换算结果
        try {
            // 首先尝试从后端API获取实时换算
            const response = await fetch(`${this.baseUrl}/convert`, {
                method: 'POST',
                headers: {
                    'Content-Type': 'application/json',
                },
                body: JSON.stringify({
                    amount: amount,
                    from: fromCurrency,
                    to: toCurrency
                })
            });
            
            if (response.ok) {
                const data = await response.json();
                
                if (data.success) {
                    this.displayResult(data.result, data.rate, amount, fromCurrency, toCurrency);
                    return;
                }
            }
            
            // 如果API调用失败，使用本地缓存数据计算
            this.calculateWithLocalRates(amount, fromCurrency, toCurrency);
            
        } catch (error) {
            console.error('换算API调用失败:', error);
            // 使用本地缓存数据计算
            this.calculateWithLocalRates(amount, fromCurrency, toCurrency);
        }
    }
    
    // 使用本地汇率数据计算
    calculateWithLocalRates(amount, fromCurrency, toCurrency) {
        // 确保汇率数据存在
        if (!this.exchangeRates[fromCurrency] || !this.exchangeRates[toCurrency]) {
            document.getElementById('result').textContent = '--';
            document.getElementById('rate-info').textContent = '汇率: 缺少汇率数据';
            return;
        }
        
        // 以CNY为基准进行换算
        const cnyAmount = amount / this.exchangeRates[fromCurrency];
        const result = cnyAmount * this.exchangeRates[toCurrency];
        const rate = this.exchangeRates[toCurrency] / this.exchangeRates[fromCurrency];
        
        this.displayResult(result, rate, amount, fromCurrency, toCurrency);
    }
    
    // 显示结果
    displayResult(result, rate, amount, fromCurrency, toCurrency) {
        // 格式化结果
        let formattedResult;
        
        // 根据货币类型调整小数位数
        if (toCurrency === 'JPY') {
            formattedResult = Math.round(result).toLocaleString('zh-CN');
        } else {
            formattedResult = result.toFixed(2).toLocaleString('zh-CN');
        }
        
        document.getElementById('result').textContent = formattedResult;
        
        // 显示汇率信息
        const rateFormatted = rate.toFixed(4);
        document.getElementById('rate-info').textContent = 
            `汇率: 1 ${fromCurrency} = ${rateFormatted} ${toCurrency}`;
        
        // 更新标题显示
        document.title = `${amount} ${fromCurrency} = ${formattedResult} ${toCurrency} | 极简汇率换算器`;
    }
}

// 页面加载完成后初始化
document.addEventListener('DOMContentLoaded', () => {
    const converter = new CurrencyConverter();
    
    // 添加键盘快捷键
    document.addEventListener('keydown', (e) => {
        // Ctrl+R 或 Cmd+R 刷新汇率
        if ((e.ctrlKey || e.metaKey) && e.key === 'r') {
            e.preventDefault();
            converter.loadExchangeRates(true);
        }
        
        // 空格键交换货币
        if (e.key === ' ' && !e.target.matches('input, select, textarea')) {
            e.preventDefault();
            converter.swapCurrencies();
        }
    });
    
    // 初始状态更新
    setTimeout(() => {
        if (converter.lastUpdated) {
            converter.updateLastUpdatedDisplay();
        }
    }, 1000);
});
