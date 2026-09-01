import { BankApi, ExchangeRate as BankExchangeRate } from '../model/BankApi';
import router from '@ohos.router';

@Entry
@Component
struct MainPage {
  @State exchangeRates: BankExchangeRate[] = [];
  @State currentTab: number = 0;
  @State searchText: string = '';
  @State isLoading: boolean = true;
  @State hasError: boolean = false;
  @State errorMessage: string = '';
  @State currentPage: number = 1;
  @State totalPages: number = 1;
  @State totalCurrencies: number = 0;
  @State lastUpdateTime: string = '';
  @State pageSize: number = 20;

  aboutToAppear(): void {
    this.loadExchangeRates();
  }

  async loadExchangeRates(): Promise<void> {
    this.isLoading = true;
    this.hasError = false;

    try {
      const rates: BankExchangeRate[] = await BankApi.getExchangeRates(this.currentPage, this.pageSize);
      this.exchangeRates = Array.isArray(rates) ? rates : [];

      const total: number = await BankApi.getTotalCurrencies();
      this.totalCurrencies = total || 0;
      this.totalPages = Math.ceil(this.totalCurrencies / this.pageSize);

      this.lastUpdateTime = new Date().toLocaleTimeString();
    } catch (error) {
      console.error('加载汇率失败:', JSON.stringify(error));
      this.hasError = true;
      this.errorMessage = '加载汇率失败，请检查网络';
      this.exchangeRates = [];
    } finally {
      this.isLoading = false;
    }
  }

  async searchCurrencies(): Promise<void> {
    if (!this.searchText?.trim()) {
      this.currentPage = 1;
      await this.loadExchangeRates();
      return;
    }

    this.isLoading = true;
    this.hasError = false;

    try {
      const results: BankExchangeRate[] = await BankApi.searchCurrencies(this.searchText, this.currentPage, this.pageSize);
      this.exchangeRates = Array.isArray(results) ? results : [];
      const totalResults: number = await BankApi.getTotalCurrencies();
      this.totalPages = Math.ceil(totalResults / this.pageSize);
    } catch (error) {
      console.error('搜索失败:', JSON.stringify(error));
      this.hasError = true;
      this.errorMessage = '搜索失败，请重试';
      this.exchangeRates = [];
    } finally {
      this.isLoading = false;
    }
  }

  async goToPage(page: number): Promise<void> {
    if (page < 1 || page > this.totalPages || page === this.currentPage) return;
    this.currentPage = page;
    if (this.searchText?.trim()) {
      await this.searchCurrencies();
    } else {
      await this.loadExchangeRates();
    }
  }

  async prevPage(): Promise<void> {
    if (this.currentPage > 1) {
      await this.goToPage(this.currentPage - 1);
    }
  }

  async nextPage(): Promise<void> {
    if (this.currentPage < this.totalPages) {
      await this.goToPage(this.currentPage + 1);
    }
  }

  async clearSearch(): Promise<void> {
    this.searchText = '';
    this.currentPage = 1;
    await this.loadExchangeRates();
  }

  async refreshData(): Promise<void> {
    BankApi.clearCache();
    this.currentPage = 1;
    await this.loadExchangeRates();
  }

  navigateToDetail(rate: BankExchangeRate): void {
    if (!rate) return;
    router.pushUrl({
      url: 'pages/CurrencyDetailPage',
      params: {
        code: rate.code || '',
        name: rate.currency || '',
        buyRate: rate.buyRate?.toString() || '0',
        sellRate: rate.sellRate?.toString() || '0',
        middleRate: rate.middleRate?.toString() || '0',
        country: rate.country || '',
        publishTime: rate.publishTime || ''
      }
    }, router.RouterMode.Standard, (err: Error | undefined) => {
      if (err) console.error('导航失败:', JSON.stringify(err));
    });
  }

  navigateToConversion(): void {
    router.pushUrl({ url: 'pages/ConversionPage' }, router.RouterMode.Standard, (err: Error | undefined) => {
      if (err) console.error('导航失败:', JSON.stringify(err));
    });
  }

  onTabChange(tabIndex: number): void {
    this.currentTab = tabIndex;
  }

  build(): void {
    Column({ space: 0 }) {
      // 顶部标题
      Row() {
        Text('🌐 全球货币汇率')
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .layoutWeight(1)
        Button('刷新')
          .backgroundColor('#007DFF')
          .fontColor(Color.White)
          .onClick(() => this.refreshData())
      }
      .padding(16)
      .backgroundColor('#FFFFFF')

      // 搜索栏
      Row() {
        TextInput({ placeholder: '搜索货币名称或代码...', text: this.searchText })
          .layoutWeight(1)
          .backgroundColor('#F5F5F5')
          .borderRadius(20)
          .padding({ left: 16, right: 16 })
          .onChange((value: string) => this.searchText = value)
          .onSubmit(() => {
            this.currentPage = 1;
            this.searchCurrencies();
          })
        Button('搜索')
          .backgroundColor('#007DFF')
          .fontColor(Color.White)
          .margin({ left: 8 })
          .onClick(() => {
            this.currentPage = 1;
            this.searchCurrencies();
          })
      }
      .padding(16)
      .backgroundColor('#FFFFFF')

      // 列表部分
      Column() {
        if (this.isLoading) {
          Column() {
            LoadingProgress().color('#007DFF')
            Text('加载中...').fontSize(14).margin({ top: 8 })
          }
          .padding(32)
        } else if (this.hasError) {
          Text(this.errorMessage)
            .fontColor('#FF3B30')
            .padding(16)
        } else {
          List({ space: 8 }) {
            ForEach(this.exchangeRates, (rate: BankExchangeRate) => {
              ListItem() {
                Column({ space: 8 }) {
                  Row() {
                    Column({ space: 4 }) {
                      Text(rate.currency || '未知货币').fontSize(18).fontWeight(FontWeight.Bold)
                      Text(rate.country || '').fontSize(12).fontColor('#999')
                    }
                    .layoutWeight(1)
                    Column({ space: 4 }) {
                      Text(rate.code === 'USD' ? '1.0000' : rate.middleRate?.toFixed(4))
                        .fontSize(18)
                        .fontWeight(FontWeight.Bold)
                        .fontColor('#007DFF')
                      Row() {
                        Text(`买:${rate.buyRate?.toFixed(4)}`).fontSize(12).fontColor('#34C759')
                        Text(`卖:${rate.sellRate?.toFixed(4)}`).fontSize(12).fontColor('#FF9500').margin({ left: 8 })
                      }
                    }
                  }
                  Text(`1 USD ≈ ${rate.middleRate?.toFixed(4)} ${rate.code}`)
                    .fontSize(12)
                    .fontColor('#999')
                }
                .padding(16)
                .backgroundColor('#FFFFFF')
                .borderRadius(8)
                .onClick(() => this.navigateToDetail(rate))
              }
            })
          }
          .padding(16)
        }
      }
      .layoutWeight(1)

      // 翻页栏
      if (this.totalPages > 1) {
        Row({ space: 8 }) {
          Button('<')
            .enabled(this.currentPage > 1)
            .backgroundColor(this.currentPage > 1 ? '#007DFF' : '#CCC')
            .fontColor(Color.White)
            .onClick(() => this.prevPage())

          Text(`${this.currentPage} / ${this.totalPages}`)
            .fontSize(14)
            .layoutWeight(1)
            .textAlign(TextAlign.Center)

          Button('>')
            .enabled(this.currentPage < this.totalPages)
            .backgroundColor(this.currentPage < this.totalPages ? '#007DFF' : '#CCC')
            .fontColor(Color.White)
            .onClick(() => this.nextPage())
        }
        .padding(16)
        .backgroundColor('#FFFFFF')
        .justifyContent(FlexAlign.SpaceAround)
      }

      // 底部导航栏
      Row() {
        Button('列表')
          .backgroundColor(this.currentTab === 0 ? '#007DFF' : '#F0F0F0')
          .fontColor(this.currentTab === 0 ? Color.White : '#666')
          .onClick(() => this.onTabChange(0))
        Button('转换')
          .backgroundColor('#34C759')
          .fontColor(Color.White)
          .onClick(() => this.navigateToConversion())
        Button('设置')
          .backgroundColor(this.currentTab === 1 ? '#007DFF' : '#F0F0F0')
          .fontColor(this.currentTab === 1 ? Color.White : '#666')
          .onClick(() => this.onTabChange(1))
      }
      .padding(16)
      .backgroundColor('#FFFFFF')
      .justifyContent(FlexAlign.SpaceAround)
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#F5F5F5')
  }
}
