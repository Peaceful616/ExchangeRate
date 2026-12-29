// BankApi.ets
import http from '@ohos.net.http';

// 定义接口 - 使用class实现
export class ExchangeRate {
  currency: string = '';      // 货币名称
  code: string = '';         // 货币代码
  buyRate: number = 0;      // 现汇买入价
  sellRate: number = 0;     // 现汇卖出价
  middleRate: number = 0;   // 中间价
  publishTime: string = '';  // 发布时间
  country: string = '';      // 国家/地区
}

export class RateHistory {
  date: string = '';
  buyRate: number = 0;
  sellRate: number = 0;
  middleRate: number = 0;
}

// API响应数据结构
interface ExchangeRateApiResponse {
  provider: string;
  warningUpgradeToV6: string;
  terms: string;
  base: string;
  date: string;
  timeLastUpdated: number;
  rates: Record<string, number>;
}

export class BankApi {
  // 汇率查询API - 使用exchangerate-api.com
  private static readonly EXCHANGE_API: string = 'https://api.exchangerate-api.com/v4/latest/USD';

  private static cacheTimestamp: number = 0;
  private static cacheData: ExchangeRate[] = [];
  private static symbolsCache: Record<string, string> = {};
  private static readonly CACHE_DURATION: number = 30 * 60 * 1000; // 30分钟缓存

  // 货币代码到名称的映射
  private static readonly CURRENCY_NAMES: Record<string, string> = {
    'USD': '美元', 'EUR': '欧元', 'JPY': '日元', 'GBP': '英镑',
    'AUD': '澳大利亚元', 'CAD': '加拿大元', 'CHF': '瑞士法郎',
    'CNY': '人民币', 'HKD': '港币', 'NZD': '新西兰元',
    'SEK': '瑞典克朗', 'KRW': '韩元', 'SGD': '新加坡元',
    'NOK': '挪威克朗', 'MXN': '墨西哥比索', 'INR': '印度卢比',
    'RUB': '俄罗斯卢布', 'ZAR': '南非兰特', 'TRY': '土耳其里拉',
    'BRL': '巴西雷亚尔', 'TWD': '新台币', 'DKK': '丹麦克朗',
    'PLN': '波兰兹罗提', 'THB': '泰铢', 'IDR': '印尼卢比',
    'HUF': '匈牙利福林', 'CZK': '捷克克朗', 'ILS': '以色列新谢克尔',
    'CLP': '智利比索', 'PHP': '菲律宾比索', 'AED': '阿联酋迪拉姆',
    'COP': '哥伦比亚比索', 'SAR': '沙特里亚尔', 'MYR': '马来西亚林吉特',
    'RON': '罗马尼亚列伊', 'BGN': '保加利亚列弗', 'EGP': '埃及镑',
    'ARS': '阿根廷比索', 'QAR': '卡塔尔里亚尔', 'KWD': '科威特第纳尔',
    'VND': '越南盾', 'UAH': '乌克兰格里夫纳', 'NGN': '尼日利亚奈拉',
    'BDT': '孟加拉塔卡', 'PKR': '巴基斯坦卢比', 'IQD': '伊拉克第纳尔',
    'LKR': '斯里兰卡卢比', 'KES': '肯尼亚先令', 'DZD': '阿尔及利亚第纳尔',
    'MAD': '摩洛哥迪拉姆', 'TND': '突尼斯第纳尔', 'UZS': '乌兹别克斯坦苏姆',
    'OMR': '阿曼里亚尔', 'CRC': '哥斯达黎加科朗', 'JOD': '约旦第纳尔',
    'AZN': '阿塞拜疆马纳特', 'BHD': '巴林第纳尔', 'XAF': '中非法郎',
    'XOF': '西非法郎', 'XPF': '太平洋法郎'
  };

  // 货币代码到国家/地区的基本映射
  private static readonly CURRENCY_COUNTRIES: Record<string, string> = {
    'USD': '美国', 'EUR': '欧元区', 'JPY': '日本', 'GBP': '英国',
    'CNY': '中国', 'AUD': '澳大利亚', 'CAD': '加拿大', 'CHF': '瑞士',
    'HKD': '中国香港', 'SGD': '新加坡', 'KRW': '韩国', 'INR': '印度',
    'IDR': '印度尼西亚', 'THB': '泰国', 'MYR': '马来西亚', 'PHP': '菲律宾',
    'VND': '越南', 'TWD': '中国台湾', 'SEK': '瑞典', 'NOK': '挪威',
    'DKK': '丹麦', 'RUB': '俄罗斯', 'PLN': '波兰', 'CZK': '捷克',
    'HUF': '匈牙利', 'RON': '罗马尼亚', 'MXN': '墨西哥', 'BRL': '巴西',
    'ARS': '阿根廷', 'CLP': '智利', 'COP': '哥伦比亚', 'NZD': '新西兰',
    'ZAR': '南非', 'EGP': '埃及', 'NGN': '尼日利亚', 'KES': '肯尼亚',
    'AED': '阿联酋', 'SAR': '沙特阿拉伯', 'TRY': '土耳其', 'ILS': '以色列',
    'QAR': '卡塔尔', 'KWD': '科威特', 'OMR': '阿曼', 'BHD': '巴林',
    'PKR': '巴基斯坦', 'BDT': '孟加拉国', 'LKR': '斯里兰卡', 'NPR': '尼泊尔',
    'UAH': '乌克兰', 'BYN': '白俄罗斯', 'KZT': '哈萨克斯坦', 'UZS': '乌兹别克斯坦',
    'MAD': '摩洛哥', 'DZD': '阿尔及利亚', 'TND': '突尼斯', 'JOD': '约旦',
    'LBP': '黎巴嫩', 'SYP': '叙利亚', 'YER': '也门', 'AFN': '阿富汗',
    'IRR': '伊朗', 'IQD': '伊拉克', 'KGS': '吉尔吉斯斯坦', 'TJS': '塔吉克斯坦',
    'TMT': '土库曼斯坦', 'AMD': '亚美尼亚', 'AZN': '阿塞拜疆', 'GEL': '格鲁吉亚',
    'MDL': '摩尔多瓦', 'RSD': '塞尔维亚', 'BAM': '波黑', 'MKD': '北马其顿',
    'ALL': '阿尔巴尼亚', 'HRK': '克罗地亚', 'BGN': '保加利亚', 'ISK': '冰岛',
    'NIO': '尼加拉瓜', 'CRC': '哥斯达黎加', 'PAB': '巴拿马', 'DOP': '多米尼加',
    'HTG': '海地', 'JMD': '牙买加', 'TTD': '特立尼达和多巴哥', 'BBD': '巴巴多斯',
    'XCD': '东加勒比', 'AWG': '阿鲁巴', 'ANG': '荷属安的列斯', 'VUV': '瓦努阿图',
    'WST': '萨摩亚', 'TOP': '汤加', 'FJ': '斐济', 'PGK': '巴布亚新几内亚',
    'SBD': '所罗门群岛', 'XPF': '太平洋法郎', 'XAF': '中非法郎', 'XOF': '西非法郎',
    'ZMW': '赞比亚', 'ZWL': '津巴布韦'
  };

  // 获取所有可用货币列表
  static async getAllCurrencies(): Promise<Record<string, string>> {
    try {
      // 如果缓存中有数据，直接返回
      if (Object.keys(BankApi.symbolsCache).length > 0) {
        return BankApi.symbolsCache;
      }

      console.log('获取货币列表...');

      // 从API获取最新的货币列表
      const responseData: ExchangeRateApiResponse | null = await BankApi.fetchExchangeRateData();
      if (responseData && responseData.rates) {
        const rates: Record<string, number> = responseData.rates;
        const symbols: Record<string, string> = {};

        // 遍历API返回的所有货币代码
        const currencyCodes: string[] = Object.keys(rates);
        for (let i = 0; i < currencyCodes.length; i++) {
          const code: string = currencyCodes[i];
          // 使用我们的映射表，如果不存在则使用代码本身
          symbols[code] = BankApi.CURRENCY_NAMES[code] || code;
        }

        BankApi.symbolsCache = symbols;
        console.log(`成功获取${Object.keys(BankApi.symbolsCache).length}种货币`);
        return BankApi.symbolsCache;
      } else {
        // 如果API调用失败，返回默认的货币列表
        BankApi.symbolsCache = BankApi.CURRENCY_NAMES;
        console.log(`使用默认货币列表，共${Object.keys(BankApi.symbolsCache).length}种货币`);
        return BankApi.symbolsCache;
      }

    } catch (error) {
      console.error('获取货币列表失败:', JSON.stringify(error));
      // 如果失败，返回默认货币列表
      return BankApi.CURRENCY_NAMES;
    }
  }

  // 从API获取汇率数据
  private static async fetchExchangeRateData(): Promise<ExchangeRateApiResponse | null> {
    let httpRequest: http.HttpRequest | undefined = undefined;
    try {
      httpRequest = http.createHttp();
      const response = await httpRequest.request(
        BankApi.EXCHANGE_API,
        {
          method: http.RequestMethod.GET,
          connectTimeout: 15000,
          readTimeout: 15000,
          header: {
            'Accept': 'application/json',
            'User-Agent': 'ExchangeRateApp/1.0'
          }
        }
      );

      if (response.responseCode === 200) {
        const responseText: string = response.result?.toString() || '{}';
        const data: ExchangeRateApiResponse = JSON.parse(responseText);

        if (data && data.rates) {
          console.log(`从API获取到${Object.keys(data.rates).length}种货币的汇率数据`);
          return data;
        } else {
          console.error('API返回的数据格式不正确');
          return null;
        }
      } else {
        console.error(`API返回错误状态码: ${response.responseCode}`);
        return null;
      }

    } catch (error) {
      console.error('获取汇率数据失败:', JSON.stringify(error));
      return null;
    } finally {
      httpRequest?.destroy();
    }
  }

  // 获取所有货币的实时汇率（支持分页）
  static async getExchangeRates(page: number = 1, pageSize: number = 20): Promise<ExchangeRate[]> {
    try {
      // 检查缓存是否有效
      const now: number = Date.now();
      if (BankApi.cacheData.length > 0 && (now - BankApi.cacheTimestamp) < BankApi.CACHE_DURATION) {
        console.log('使用缓存数据');
        return BankApi.paginateRates(BankApi.cacheData, page, pageSize);
      }

      console.log('获取实时汇率数据...');

      // 从API获取汇率数据
      const responseData: ExchangeRateApiResponse | null = await BankApi.fetchExchangeRateData();

      if (!responseData || !responseData.rates) {
        throw new Error('API返回的数据格式不正确');
      }

      const ratesData: Record<string, number> = responseData.rates;
      const baseCurrency: string = responseData.base || 'USD';
      const publishTime: string = responseData.date ? responseData.date + ' 00:00:00' : new Date().toISOString().split('T')[0] + ' 00:00:00';

      // 构建完整的汇率数据
      const allRates: ExchangeRate[] = [];

      // 获取货币列表
      const currencyNames: Record<string, string> = await BankApi.getAllCurrencies();

      // 遍历所有汇率
      const rateKeys: string[] = Object.keys(ratesData);
      for (let i = 0; i < rateKeys.length; i++) {
        const currencyCode: string = rateKeys[i];
        const rate: number = ratesData[currencyCode];
        const rateNum: number = Number(rate);

        // 跳过无效的汇率
        if (isNaN(rateNum) || rateNum <= 0) {
          continue;
        }

        // 计算买入卖出价（0.5%的点差）
        const spread: number = 0.005;
        const buyRate: number = Number((rateNum * (1 - spread/2)).toFixed(4));
        const sellRate: number = Number((rateNum * (1 + spread/2)).toFixed(4));

        // 获取货币名称
        const currencyName: string = currencyNames[currencyCode] || currencyCode;

        // 获取国家信息
        const country: string = BankApi.CURRENCY_COUNTRIES[currencyCode] || BankApi.guessCountryFromCode(currencyCode);

        const exchangeRate = new ExchangeRate();
        exchangeRate.currency = currencyName;
        exchangeRate.code = currencyCode;
        exchangeRate.buyRate = buyRate;
        exchangeRate.sellRate = sellRate;
        exchangeRate.middleRate = Number(rateNum.toFixed(4));
        exchangeRate.publishTime = publishTime;
        exchangeRate.country = country;

        allRates.push(exchangeRate);
      }

      // 添加基础货币（USD）
      if (!ratesData[baseCurrency]) {
        const usdRate = new ExchangeRate();
        usdRate.currency = currencyNames[baseCurrency] || baseCurrency;
        usdRate.code = baseCurrency;
        usdRate.buyRate = 1.0;
        usdRate.sellRate = 1.0;
        usdRate.middleRate = 1.0;
        usdRate.publishTime = publishTime;
        usdRate.country = BankApi.CURRENCY_COUNTRIES[baseCurrency] || '美国';
        allRates.push(usdRate);
      }

      // 按货币代码排序
      allRates.sort((a: ExchangeRate, b: ExchangeRate) => a.code.localeCompare(b.code));

      // 更新缓存
      BankApi.cacheData = allRates;
      BankApi.cacheTimestamp = now;

      console.log(`成功获取${allRates.length}种货币的实时数据`);
      return BankApi.paginateRates(allRates, page, pageSize);

    } catch (error) {
      console.error('获取汇率数据失败:', JSON.stringify(error));
      // 如果API失败，尝试使用缓存数据
      if (BankApi.cacheData.length > 0) {
        console.log('API调用失败，使用缓存数据');
        return BankApi.paginateRates(BankApi.cacheData, page, pageSize);
      }
      throw new Error('无法获取实时汇率数据，请检查网络连接');
    }
  }

  // 根据货币代码猜测国家
  private static guessCountryFromCode(code: string): string {
    // 国家代码映射（ISO 3166-1 alpha-2）
    const countryCodes: Record<string, string> = {
      'US': '美国', 'CA': '加拿大', 'GB': '英国', 'AU': '澳大利亚',
      'JP': '日本', 'CN': '中国', 'KR': '韩国', 'SG': '新加坡',
      'HK': '中国香港', 'TW': '中国台湾', 'MO': '中国澳门', 'DE': '德国',
      'FR': '法国', 'IT': '意大利', 'ES': '西班牙', 'RU': '俄罗斯',
      'IN': '印度', 'BR': '巴西', 'MX': '墨西哥', 'ZA': '南非',
      'EG': '埃及', 'NG': '尼日利亚', 'KE': '肯尼亚', 'AE': '阿联酋',
      'SA': '沙特阿拉伯', 'TR': '土耳其', 'IL': '以色列', 'QA': '卡塔尔',
      'KW': '科威特', 'OM': '阿曼', 'BH': '巴林', 'PK': '巴基斯坦',
      'BD': '孟加拉国', 'LK': '斯里兰卡', 'NP': '尼泊尔', 'UA': '乌克兰',
      'BY': '白俄罗斯', 'KZ': '哈萨克斯坦', 'UZ': '乌兹别克斯坦', 'MA': '摩洛哥',
      'DZ': '阿尔及利亚', 'TN': '突尼斯', 'JO': '约旦', 'LB': '黎巴嫩',
      'SY': '叙利亚', 'YE': '也门', 'AF': '阿富汗', 'IR': '伊朗',
      'IQ': '伊拉克', 'KG': '吉尔吉斯斯坦', 'TJ': '塔吉克斯坦', 'TM': '土库曼斯坦',
      'AM': '亚美尼亚', 'AZ': '阿塞拜疆', 'GE': '格鲁吉亚', 'MD': '摩尔多瓦',
      'RS': '塞尔维亚', 'BA': '波黑', 'MK': '北马其顿', 'AL': '阿尔巴尼亚',
      'HR': '克罗地亚', 'BG': '保加利亚', 'IS': '冰岛', 'NI': '尼加拉瓜',
      'CR': '哥斯达黎加', 'PA': '巴拿马', 'DO': '多米尼加', 'HT': '海地',
      'JM': '牙买加', 'TT': '特立尼达和多巴哥', 'BB': '巴巴多斯', 'AW': '阿鲁巴',
      'VU': '瓦努阿图', 'WS': '萨摩亚', 'TO': '汤加', 'FJ': '斐济',
      'PG': '巴布亚新几内亚', 'SB': '所罗门群岛'
    };

    // 检查前两个字符
    const countryCode: string = code.substring(0, 2);

    // 直接检查属性是否存在
    const countryValue: string | undefined = countryCodes[countryCode];
    if (countryValue !== undefined) {
      return countryValue;
    }

    return '国际';
  }

  // 获取货币总数
  static async getTotalCurrencies(): Promise<number> {
    try {
      const symbols: Record<string, string> = await BankApi.getAllCurrencies();
      return Object.keys(symbols).length;
    } catch (error) {
      console.error('获取货币总数失败:', JSON.stringify(error));
      // 返回缓存中的货币数量
      return Object.keys(BankApi.symbolsCache).length || Object.keys(BankApi.CURRENCY_NAMES).length;
    }
  }

  // 搜索货币
  static async searchCurrencies(keyword: string, page: number = 1, pageSize: number = 20): Promise<ExchangeRate[]> {
    try {
      // 获取所有货币数据
      const allRates: ExchangeRate[] = await BankApi.getExchangeRates(1, 10000); // 获取所有数据

      const searchTerm: string = keyword.toLowerCase().trim();
      if (!searchTerm) {
        return BankApi.paginateRates(allRates, page, pageSize);
      }

      const filteredRates: ExchangeRate[] = allRates.filter((rate: ExchangeRate) => {
        return rate.currency.toLowerCase().includes(searchTerm) ||
        rate.code.toLowerCase().includes(searchTerm) ||
        rate.country.toLowerCase().includes(searchTerm);
      });

      return BankApi.paginateRates(filteredRates, page, pageSize);

    } catch (error) {
      console.error('搜索货币失败:', JSON.stringify(error));
      throw new Error('搜索货币失败');
    }
  }

  // 获取货币详细信息
  static async getCurrencyDetail(currencyCode: string): Promise<ExchangeRate | null> {
    try {
      // 获取所有货币数据
      const allRates: ExchangeRate[] = await BankApi.getExchangeRates(1, 10000);

      // 使用 for 循环查找
      for (let i = 0; i < allRates.length; i++) {
        const rate: ExchangeRate = allRates[i];
        if (rate.code === currencyCode.toUpperCase()) {
          return rate;
        }
      }

      return null;

    } catch (error) {
      console.error('获取货币详情失败:', JSON.stringify(error));
      throw new Error('获取货币详情失败');
    }
  }

  // 获取历史汇率（注意：exchangerate-api.com 的免费版本不提供历史数据）
  static async getRateHistory(currencyCode: string, days: number = 7): Promise<RateHistory[]> {
    try {
      console.log(`获取${currencyCode}的历史数据: 最近${days}天`);

      // 由于exchangerate-api.com免费版不提供历史数据，
      // 我们模拟生成最近几天的历史数据
      const histories: RateHistory[] = [];
      const today: Date = new Date();

      // 从API获取当前汇率
      const currentRateData: ExchangeRateApiResponse | null = await BankApi.fetchExchangeRateData();
      if (!currentRateData || !currentRateData.rates) {
        return histories;
      }

      const ratesData: Record<string, number> = currentRateData.rates;
      const currentRateValue: number | undefined = ratesData[currencyCode.toUpperCase()];
      const currentRate: number = currentRateValue || 1;

      // 生成模拟历史数据
      for (let i = days - 1; i >= 0; i--) {
        const date: Date = new Date(today);
        date.setDate(date.getDate() - i);
        const dateStr: string = date.toISOString().split('T')[0];

        // 添加一些随机波动（±2%）
        const fluctuation: number = 1 + (Math.random() * 0.04 - 0.02); // -2% 到 +2%
        const dailyRate: number = currentRate * fluctuation;
        const spread: number = 0.005;

        const history: RateHistory = new RateHistory();
        history.date = dateStr;
        history.buyRate = Number((dailyRate * (1 - spread/2)).toFixed(4));
        history.sellRate = Number((dailyRate * (1 + spread/2)).toFixed(4));
        history.middleRate = Number(dailyRate.toFixed(4));

        histories.push(history);
      }

      return histories;

    } catch (error) {
      console.error('获取历史汇率失败:', JSON.stringify(error));
      return [];
    }
  }

  // 获取支持的货币代码列表
  static async getSupportedCurrencies(): Promise<string[]> {
    try {
      const symbols: Record<string, string> = await BankApi.getAllCurrencies();
      return Object.keys(symbols);
    } catch (error) {
      console.error('获取货币列表失败:', JSON.stringify(error));
      // 返回默认货币列表
      return Object.keys(BankApi.CURRENCY_NAMES);
    }
  }

  // 分页功能
  private static paginateRates(rates: ExchangeRate[], page: number, pageSize: number): ExchangeRate[] {
    const start: number = (page - 1) * pageSize;
    const end: number = start + pageSize;
    return rates.slice(start, end);
  }

  // 清除缓存
  static clearCache(): void {
    BankApi.cacheData = [];
    BankApi.cacheTimestamp = 0;
    BankApi.symbolsCache = {};
    console.log('汇率缓存已清除');
  }

  // 获取所有货币数据（不分页）
  static async getAllExchangeRates(): Promise<ExchangeRate[]> {
    try {
      // 检查缓存是否有效
      const now: number = Date.now();
      if (BankApi.cacheData.length > 0 && (now - BankApi.cacheTimestamp) < BankApi.CACHE_DURATION) {
        return BankApi.cacheData;
      }

      // 获取新数据
      return await BankApi.getExchangeRates(1, 10000);

    } catch (error) {
      console.error('获取所有汇率失败:', JSON.stringify(error));
      throw new Error('获取所有汇率失败');
    }
  }

  // 测试API连接
  static async testConnection(): Promise<boolean> {
    try {
      const httpRequest = http.createHttp();
      const response = await httpRequest.request(
        BankApi.EXCHANGE_API,
        {
          method: http.RequestMethod.GET,
          connectTimeout: 10000,
          readTimeout: 10000
        }
      );

      return response.responseCode === 200;

    } catch (error) {
      console.error('API连接测试失败:', JSON.stringify(error));
      return false;
    }
  }
}
