import { BankApi, ExchangeRate, RateHistory } from '../model/BankApi';
import { DeepSeekApi, ChatMessage } from '../model/DeepseekApi';
import router from '@ohos.router';

// 历史汇率项类型
interface RateHistoryItem {
  date: string;
  rate: number;
}

// 路由参数类型
interface RouteParams {
  code?: string;
  name?: string;
}

// 国家信息类型
interface CountryInfo {
  name: string;
  capital?: string;
  population?: number;
  area?: number;
  currency: string;
  language?: string;
  timezone?: string;
  description: string;
}

@Entry
@Component
struct CurrencyDetailPage {
  @State currencyCode: string = '';
  @State currencyName: string = '';
  @State exchangeRate: ExchangeRate | null = null;
  @State isLoading: boolean = true;
  @State hasError: boolean = false;
  @State errorMessage: string = '';
  @State activeTab: 'rate' | 'history' | 'calculator' = 'rate';
  @State rateHistory: RateHistoryItem[] = [];
  @State isLoadingHistory: boolean = false;
  @State amount: number = 100;
  @State convertedAmount: number = 0;
  @State showRateDetail: boolean = true;
  @State showHistoryChart: boolean = false;
  @State showCalculator: boolean = false;

  // AI 国家信息
  @State countryInfo: CountryInfo | null = null;
  @State isLoadingCountryInfo: boolean = false;
  @State showChat: boolean = false;
  @State userInput: string = '';
  @State chatMessages: ChatMessage[] = [];
  @State conversationId: string = '';

  aboutToAppear(): void {
    const params: RouteParams = router.getParams() as RouteParams;
    if (params && params.code) {
      this.currencyCode = params.code;
      this.currencyName = params.name || params.code;
      this.loadCurrencyDetail();
    } else {
      this.hasError = true;
      this.errorMessage = '未找到货币信息';
      this.isLoading = false;
    }
  }

  async loadCurrencyDetail(): Promise<void> {
    this.isLoading = true;
    try {
      const rateData = await BankApi.getCurrencyDetail(this.currencyCode);
      if (!rateData) throw new Error('未获取到汇率信息');
      this.exchangeRate = rateData;
      await this.loadCountryInfo();
      await this.loadRateHistory();
      this.calculateConversion();
    } catch {
      this.hasError = true;
      this.errorMessage = '加载货币详情失败';
    } finally {
      this.isLoading = false;
    }
  }

  async loadCountryInfo(): Promise<void> {
    if (!this.exchangeRate?.country) return;
    this.isLoadingCountryInfo = true;
    try {
      const rawInfo = await DeepSeekApi.getCountryInfo(
        this.exchangeRate.country,
        this.exchangeRate.code
      );
      this.countryInfo = {
        name: rawInfo.name,
        capital: rawInfo.capital,
        population: rawInfo.population,
        area: rawInfo.area,
        currency: rawInfo.currency,
        language: rawInfo.language,
        timezone: rawInfo.timezone,
        description: rawInfo.description
      };
    } catch {
      this.countryInfo = {
        name: this.exchangeRate.country,
        currency: this.exchangeRate.code,
        description: '国家信息加载失败'
      };
    } finally {
      this.isLoadingCountryInfo = false;
    }
  }

  async loadRateHistory(): Promise<void> {
    if (!this.currencyCode || this.isLoadingHistory) return;
    this.isLoadingHistory = true;
    try {
      const historyData = await BankApi.getRateHistory(this.currencyCode, 7);
      this.rateHistory = historyData.map((item): RateHistoryItem => ({
        date: item.date,
        rate: item.middleRate
      }));
    } catch {
      this.rateHistory = [];
    } finally {
      this.isLoadingHistory = false;
    }
  }

  calculateConversion(): void {
    this.convertedAmount = this.exchangeRate && this.amount > 0
      ? this.amount * this.exchangeRate.middleRate
      : 0;
  }

  goBack(): void {
    router.back();
  }

  refreshData(): void {
    BankApi.clearCache();
    this.loadCurrencyDetail();
  }

  switchTab(tab: 'rate' | 'history' | 'calculator'): void {
    this.activeTab = tab;
    this.showRateDetail = tab === 'rate';
    this.showHistoryChart = tab === 'history';
    this.showCalculator = tab === 'calculator';
    this.showChat = false;
  }

  @Builder
  buildCurrencyInfoCard(): void {
    Column({ space: 12 }) {
      Row() {
        Text(this.exchangeRate!.currency)
          .fontSize(24)
          .fontWeight(FontWeight.Bold);
        Text(`(${this.exchangeRate!.code})`)
          .fontSize(18)
          .fontColor('#666')
          .margin({ left: 8 });
      }
      Text(this.exchangeRate!.country)
        .fontSize(16)
        .fontColor('#666');
      Divider().margin({ top: 8, bottom: 8 });
      Row({ space: 20 }) {
        this.buildRateDisplay('中间价', this.exchangeRate!.middleRate.toFixed(4), '#007DFF');
        this.buildRateDisplay('买入价', this.exchangeRate!.buyRate.toFixed(4), '#34C759');
        this.buildRateDisplay('卖出价', this.exchangeRate!.sellRate.toFixed(4), '#FF9500');
      }
      Text(`更新: ${this.exchangeRate!.publishTime}`)
        .fontSize(12)
        .fontColor('#999')
        .margin({ top: 8 });
    }
    .padding(16)
    .backgroundColor('#FFF')
    .borderRadius(12)
    .shadow({ radius: 2, color: '#E5E5E5', offsetX: 0, offsetY: 1 })
    .margin({ bottom: 12 });
  }

  @Builder
  buildRateDisplay(label: string, value: string, color: string): void {
    Column({ space: 4 }) {
      Text(label).fontSize(14).fontColor('#666');
      Text(value).fontSize(20).fontWeight(FontWeight.Bold).fontColor(color);
    }
  }

  @Builder
  buildCountryInfoCard(): void {
    Column({ space: 12 }) {
      Row() {
        Text('国家信息')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .layoutWeight(1);
        Button('提问')
          .backgroundColor('#007DFF')
          .fontColor(Color.White)
          .onClick(() => {
            this.showChat = true;
            this.conversationId = `conv_${Date.now()}`;
            this.chatMessages = [];
          });
      }
      Scroll() {
        Column({ space: 8 }) {
          Text(this.countryInfo!.name)
            .fontSize(20)
            .fontWeight(FontWeight.Bold);
          if (this.countryInfo!.capital) Text(`首都: ${this.countryInfo!.capital}`).fontSize(14);
          if (this.countryInfo!.population) Text(`人口: ${this.countryInfo!.population.toLocaleString()}`).fontSize(14);
          if (this.countryInfo!.area) Text(`面积: ${this.countryInfo!.area.toLocaleString()} km²`).fontSize(14);
          if (this.countryInfo!.language) Text(`语言: ${this.countryInfo!.language}`).fontSize(14);
          if (this.countryInfo!.timezone) Text(`时区: ${this.countryInfo!.timezone}`).fontSize(14);
          Text(this.countryInfo!.description)
            .fontSize(14)
            .fontColor('#666')
            .margin({ top: 8 });
        }
      }
      .scrollable(ScrollDirection.Vertical)
      .height(200)
      .width('100%');
    }
    .padding(16)
    .backgroundColor('#FFF')
    .borderRadius(12)
    .shadow({ radius: 2, color: '#E5E5E5', offsetX: 0, offsetY: 1 })
    .margin({ bottom: 12 });
  }

  @Builder
  buildChatInterface(): void {
    Column() {
      Scroll() {
        Column({ space: 8 }) {
          ForEach(this.chatMessages, (msg: ChatMessage) => {
            Column() {
              Text(msg.role === 'user' ? '我' : 'AI')
                .fontSize(12)
                .fontColor('#999')
                .margin({ bottom: 4 });
              Text(msg.content)
                .fontSize(14)
                .padding(8)
                .backgroundColor(msg.role === 'user' ? '#E5F0FF' : '#F5F5F5')
                .borderRadius(8);
            }
            .width('80%')
            .alignItems(msg.role === 'user' ? HorizontalAlign.End : HorizontalAlign.Start)
            .padding({ left: 16, right: 16, top: 8 });
          });
        }
      }
      .scrollable(ScrollDirection.Vertical)
      .layoutWeight(1);

      Row() {
        TextInput({ placeholder: '输入问题...', text: this.userInput })
          .layoutWeight(1)
          .backgroundColor('#F5F5F5')
          .borderRadius(20)
          .padding({ left: 16, right: 16, top: 8, bottom: 8 })
          .onChange((value: string) => this.userInput = value);
        Button('发送')
          .backgroundColor('#007DFF')
          .fontColor(Color.White)
          .margin({ left: 8 })
          .onClick(async () => {
            if (!this.userInput.trim()) return;
            const userMsg: ChatMessage = {
              id: Date.now().toString(),
              role: 'user',
              content: this.userInput,
              timestamp: Date.now()
            };
            this.chatMessages.push(userMsg);
            this.userInput = '';

            try {
              const answer = await DeepSeekApi.continueConversation(this.conversationId, userMsg.content);
              const assistantMsg: ChatMessage = {
                id: Date.now().toString(),
                role: 'assistant',
                content: answer,
                timestamp: Date.now()
              };
              this.chatMessages.push(assistantMsg);
            } catch (error) {
              console.error('AI回答失败:', error);
            }
          });
      }
      .alignItems(VerticalAlign.Center)
      .padding(16)
      .backgroundColor('#FFF');
    }
    .height('100%');
  }

  @Builder
  buildTabs(): void {
    Row({ space: 0 }) {
      Button('汇率详情')
        .layoutWeight(1)
        .backgroundColor(this.activeTab === 'rate' ? '#007DFF' : '#F5F5F5')
        .fontColor(this.activeTab === 'rate' ? Color.White : '#666')
        .onClick(() => this.switchTab('rate'));
      Button('历史走势')
        .layoutWeight(1)
        .backgroundColor(this.activeTab === 'history' ? '#007DFF' : '#F5F5F5')
        .fontColor(this.activeTab === 'history' ? Color.White : '#666')
        .onClick(() => this.switchTab('history'));
      Button('货币转换')
        .layoutWeight(1)
        .backgroundColor(this.activeTab === 'calculator' ? '#007DFF' : '#F5F5F5')
        .fontColor(this.activeTab === 'calculator' ? Color.White : '#666')
        .onClick(() => this.switchTab('calculator'));
    }
    .margin({ bottom: 12 });
  }

  @Builder
  buildTabContent(): void {
    if (this.showRateDetail) this.buildRateDetail();
    else if (this.showHistoryChart) this.buildHistoryChart();
    else this.buildCalculator();
  }

  @Builder
  buildRateDetail(): void {
    Column({ space: 12 }) {
      Text('汇率详细信息').fontSize(18).fontWeight(FontWeight.Bold);
      Divider();
      this.buildRateItem('货币名称', this.exchangeRate!.currency);
      this.buildRateItem('货币代码', this.exchangeRate!.code);
      this.buildRateItem('国家/地区', this.exchangeRate!.country);
      this.buildRateItem('中间汇率', this.exchangeRate!.middleRate.toFixed(4));
      this.buildRateItem('买入汇率', this.exchangeRate!.buyRate.toFixed(4));
      this.buildRateItem('卖出汇率', this.exchangeRate!.sellRate.toFixed(4));
      this.buildRateItem('更新时间', this.exchangeRate!.publishTime);
      this.buildRateItem('数据来源', '实时汇率');
    }
    .padding(16)
    .backgroundColor('#FFF')
    .borderRadius(12)
    .shadow({ radius: 2, color: '#E5E5E5', offsetX: 0, offsetY: 1 });
  }

  @Builder
  buildHistoryChart(): void {
    Column({ space: 12 }) {
      Text('近7天汇率走势').fontSize(18).fontWeight(FontWeight.Bold);
      Divider();
      if (this.isLoadingHistory) {
        Column() {
          LoadingProgress().color('#007DFF');
          Text('正在加载历史数据...').fontSize(16).margin({ top: 12 });
        }
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
        .height(200);
      } else if (this.rateHistory.length === 0) {
        Column() {
          Text('暂无历史数据').fontSize(18).fontColor('#999').margin({ bottom: 12 });
          Button('重新加载').backgroundColor('#007DFF').fontColor(Color.White);
        }
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
        .height(200);
      } else {
        Column({ space: 8 }) {
          ForEach(this.rateHistory, (item: RateHistoryItem, index: number) => {
            Row() {
              Text(this.formatDate(item.date)).fontSize(16).fontColor('#666').width(80);
              Text(item.rate.toFixed(4)).fontSize(16).fontColor('#007DFF').layoutWeight(1).textAlign(TextAlign.End);
              Text(this.calculateChangePercent(index)).fontSize(14).fontColor(this.getChangeColor(index)).margin({ left: 12 });
            }
            .padding({ top: 8, bottom: 8 });
            if (index < this.rateHistory.length - 1) Divider().strokeWidth(0.5).color('#F0F0F0');
          });
        }
      }
    }
    .padding(16)
    .backgroundColor('#FFF')
    .borderRadius(12)
    .shadow({ radius: 2, color: '#E5E5E5', offsetX: 0, offsetY: 1 });
  }

  @Builder
  buildCalculator(): void {
    Column({ space: 20 }) {
      Text('货币转换器').fontSize(18).fontWeight(FontWeight.Bold);
      Divider();
      Row() {
        Text('CNY').fontSize(16).fontWeight(FontWeight.Medium).width(60);
        TextInput({ placeholder: '输入金额', text: this.amount.toString() })
          .layoutWeight(1)
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .fontColor('#007DFF')
          .type(InputType.Number)
          .onChange((value: string) => {
            const num = parseFloat(value) || 0;
            this.amount = num;
            this.calculateConversion();
          });
        Text('人民币').fontSize(16).fontColor('#666').margin({ left: 8 });
      }
      Row() {
        Column().layoutWeight(1);
        Text('↓').fontSize(24).fontWeight(FontWeight.Bold).fontColor('#666').margin({ top: 8, bottom: 8 });
        Column().layoutWeight(1);
      }
      Row() {
        Text(this.exchangeRate!.code).fontSize(16).fontWeight(FontWeight.Medium).width(60);
        Text(this.convertedAmount.toFixed(2)).fontSize(20).fontWeight(FontWeight.Bold).fontColor('#34C759').layoutWeight(1).textAlign(TextAlign.End);
        Text(this.exchangeRate!.currency).fontSize(16).fontColor('#666').margin({ left: 8 });
      }
      Column({ space: 8 }) {
        Text(`当前汇率: 1 CNY = ${this.exchangeRate!.middleRate.toFixed(4)} ${this.exchangeRate!.code}`).fontSize(16).fontColor('#666');
        Text(`更新时间: ${this.exchangeRate!.publishTime}`).fontSize(12).fontColor('#999');
      }
      .margin({ top: 12 });
      Column({ space: 8 }) {
        Text('快速输入:').fontSize(14).fontColor('#666').margin({ bottom: 4 });
        Row({ space: 8 }) {
          Button('100').onClick(() => { this.amount = 100; this.calculateConversion(); });
          Button('500').onClick(() => { this.amount = 500; this.calculateConversion(); });
          Button('1000').onClick(() => { this.amount = 1000; this.calculateConversion(); });
          Button('10000').onClick(() => { this.amount = 10000; this.calculateConversion(); });
        }
      }
      .margin({ top: 16 });
    }
    .padding(16)
    .backgroundColor('#FFF')
    .borderRadius(12)
    .shadow({ radius: 2, color: '#E5E5E5', offsetX: 0, offsetY: 1 });
  }

  formatDate(dateStr: string): string {
    try {
      const date = new Date(dateStr);
      return `${date.getMonth() + 1}/${date.getDate()}`;
    } catch {
      return dateStr;
    }
  }

  calculateChangePercent(index: number): string {
    if (index === 0) return '0.00%';
    const prev = this.rateHistory[index - 1].rate;
    const curr = this.rateHistory[index].rate;
    const change = curr - prev;
    const percent = (change / prev) * 100;
    return change > 0 ? `+${percent.toFixed(2)}%` : `${percent.toFixed(2)}%`;
  }

  getChangeColor(index: number): ResourceColor {
    if (index === 0) return '#999';
    const prev = this.rateHistory[index - 1].rate;
    const curr = this.rateHistory[index].rate;
    return curr > prev ? '#34C759' : curr < prev ? '#FF3B30' : '#999';
  }

  @Builder
  buildRateItem(label: string, value: string): void {
    Row() {
      Text(label).fontSize(16).fontColor('#666').width(100);
      Text(value).fontSize(16).fontWeight(FontWeight.Medium).layoutWeight(1).textAlign(TextAlign.End);
    }
  }

  build(): void {
    Scroll() {
      Column() {
        if (this.showChat) {
          this.buildChatInterface();
        } else {
          if (this.exchangeRate) {
            this.buildCurrencyInfoCard();
          }
          if (this.countryInfo) {
            this.buildCountryInfoCard();
          }
          this.buildTabs();
          this.buildTabContent();
        }
      }
      .padding({ left: 16, right: 16, bottom: 20 })
      .backgroundColor('#F5F5F5');
    }
    .scrollable(ScrollDirection.Vertical)
    .height('100%');
  }
}
