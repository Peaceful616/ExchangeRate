export class Currency {
  code: string;        // 货币代码 (USD, CNY, JPY等)
  name: string;        // 货币名称
  symbol: string;      // 货币符号
  country: string;     // 国家名称
  flag: string;        // 国旗图片或emoji

  constructor(code: string, name: string, symbol: string, country: string) {
    this.code = code;
    this.name = name;
    this.symbol = symbol;
    this.country = country;
    this.flag = this.getFlagEmoji(code);
  }

  private getFlagEmoji(code: string): string {
    const flagMap: Record<string, string> = {
      'USD': '🇺🇸', 'CNY': '🇨🇳', 'JPY': '🇯🇵', 'EUR': '🇪🇺',
      'GBP': '🇬🇧', 'KRW': '🇰🇷', 'HKD': '🇭🇰', 'AUD': '🇦🇺',
      'CAD': '🇨🇦', 'SGD': '🇸🇬', 'CHF': '🇨🇭', 'INR': '🇮🇳',
      'RUB': '🇷🇺', 'THB': '🇹🇭', 'MYR': '🇲🇾', 'IDR': '🇮🇩',
      'PHP': '🇵🇭', 'VND': '🇻🇳', 'MOP': '🇲🇴', 'TWD': '🇹🇼'
    };
    return flagMap[code] || '🏳️';
  }
}
