export class ExchangeRate {
  fromCurrency: string;     // 基础货币
  toCurrency: string;       // 目标货币
  rate: number;            // 汇率
  updateTime: string;      // 更新时间
  change: number;         // 涨跌幅

  constructor(fromCurrency: string, toCurrency: string, rate: number, updateTime: string) {
    this.fromCurrency = fromCurrency;
    this.toCurrency = toCurrency;
    this.rate = rate;
    this.updateTime = updateTime;
    this.change = 0;
  }
}

export class RateHistory {
  date: string;
  rate: number;

  constructor(date: string, rate: number) {
    this.date = date;
    this.rate = rate;
  }
}
