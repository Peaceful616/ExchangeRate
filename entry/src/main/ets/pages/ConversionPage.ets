// ConversionPage.ets
import { BankApi, ExchangeRate } from '../model/BankApi';
import router from '@ohos.router';

@Entry
@Component
struct ConversionPage {
  @State fromAmount: string = '1';
  @State toAmount: string = '0.0000';
  @State fromCurrency: string = 'CNY';
  @State toCurrency: string = 'USD';
  @State exchangeRate: number = 0;
  @State isLoading: boolean = false;
  @State currencies: ExchangeRate[] = [];
  @State showFromPicker: boolean = false;
  @State showToPicker: boolean = false;
  @State allRates: Record<string, number> = {};

  aboutToAppear() {
    this.loadCurrencies();
  }

  async loadCurrencies() {
    this.isLoading = true;
    try {
      // 获取所有货币
      const rates = await BankApi.getExchangeRates(1, 200);
      this.currencies = rates;

      // 构建汇率映射表
      this.buildRateMap(rates);

      // 计算初始汇率
      this.calculateExchange();

    } catch (error) {
      console.error('加载货币失败:', JSON.stringify(error));
    } finally {
      this.isLoading = false;
    }
  }

  // 构建汇率映射表
  buildRateMap(rates: ExchangeRate[]) {
    this.allRates = {};
    for (let i = 0; i < rates.length; i++) {
      const rate = rates[i];
      this.allRates[rate.code] = rate.middleRate;
    }
  }

  // 计算汇率转换
  calculateExchange() {
    const fromAmountNum = parseFloat(this.fromAmount) || 0;

    if (this.fromCurrency === this.toCurrency) {
      this.exchangeRate = 1;
      this.toAmount = fromAmountNum.toFixed(4);
      return;
    }

    // 获取中间汇率
    const fromRate = this.allRates[this.fromCurrency] || 0;
    const toRate = this.allRates[this.toCurrency] || 0;

    if (fromRate > 0 && toRate > 0) {
      // 通过CNY进行间接转换
      this.exchangeRate = toRate / fromRate;
      this.toAmount = (fromAmountNum * this.exchangeRate).toFixed(4);
    } else {
      this.toAmount = '0.0000';
    }
  }

  // 交换货币
  swapCurrencies() {
    const tempCurrency = this.fromCurrency;
    this.fromCurrency = this.toCurrency;
    this.toCurrency = tempCurrency;

    this.calculateExchange();
  }

  // 选择货币
  selectCurrency(code: string, type: 'from' | 'to') {
    if (type === 'from') {
      this.fromCurrency = code;
      this.showFromPicker = false;
    } else {
      this.toCurrency = code;
      this.showToPicker = false;
    }

    this.calculateExchange();
  }

  // 获取货币名称
  getCurrencyName(code: string): string {
    for (let i = 0; i < this.currencies.length; i++) {
      if (this.currencies[i].code === code) {
        return this.currencies[i].currency;
      }
    }
    return code;
  }

  // 返回上一页
  goBack() {
    router.back();
  }

  build() {
    Column({ space: 0 }) {
      // 顶部栏
      Row() {
        Button('<')
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .width(40)
          .height(40)
          .backgroundColor('#007DFF')
          .fontColor(Color.White)
          .borderRadius(20)
          .onClick(() => this.goBack())

        Text('汇率转换')
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .fontColor('#333333')
          .layoutWeight(1)
          .margin({ left: 12 })

        // 刷新按钮
        Button('刷新')
          .backgroundColor('#34C759')
          .fontColor(Color.White)
          .fontSize(14)
          .width(60)
          .height(36)
          .borderRadius(18)
          .onClick(() => this.loadCurrencies())
      }
      .width('100%')
      .padding({ top: 20, bottom: 20, left: 20, right: 20 })
      .justifyContent(FlexAlign.Start)
      .backgroundColor('#FFFFFF')

      if (this.isLoading) {
        // 加载中
        Column() {
          LoadingProgress()
            .width(50)
            .height(50)
            .color('#007DFF')

          Text('正在加载汇率数据...')
            .fontSize(16)
            .fontColor('#666666')
            .margin({ top: 20 })
        }
        .width('100%')
        .height('80%')
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
      } else {
        // 转换器
        Column({ space: 0 }) {
          // 转换卡片
          Column({ space: 20 }) {
            // 从货币
            Column({ space: 8 }) {
              Text('从')
                .fontSize(16)
                .fontColor('#666666')

              Row() {
                // 货币选择
                Row() {
                  Text(this.fromCurrency)
                    .fontSize(20)
                    .fontWeight(FontWeight.Bold)
                    .fontColor('#333333')

                  Text(this.getCurrencyName(this.fromCurrency))
                    .fontSize(16)
                    .fontColor('#666666')
                    .margin({ left: 8 })

                  Text('▾')
                    .fontSize(12)
                    .fontColor('#999999')
                    .margin({ left: 4 })
                }
                .layoutWeight(1)
                .onClick(() => {
                  this.showFromPicker = true;
                })

                // 金额输入
                TextInput({ text: this.fromAmount, placeholder: '0' })
                  .placeholderFont({ size: 20 })
                  .placeholderColor('#999999')
                  .fontSize(24)
                  .fontWeight(FontWeight.Bold)
                  .fontColor('#007DFF')
                  .width(120)
                  .textAlign(TextAlign.End)
                  .type(InputType.Number)
                  .onChange((value: string) => {
                    this.fromAmount = value;
                    this.calculateExchange();
                  })
              }
            }
            .padding({ top: 20, bottom: 20, left: 20, right: 20 })
            .backgroundColor('#FFFFFF')
            .borderRadius(12)
            .margin({ top: 20, left: 20, right: 20 })
            .shadow({ radius: 2, color: '#E5E5E5', offsetX: 0, offsetY: 1 })

            // 交换按钮
            Row() {
              Button('⇄')
                .fontSize(20)
                .fontWeight(FontWeight.Bold)
                .backgroundColor('#007DFF')
                .fontColor(Color.White)
                .width(50)
                .height(50)
                .borderRadius(25)
                .onClick(() => this.swapCurrencies())
            }
            .width('100%')
            .justifyContent(FlexAlign.Center)
            .margin({ top: 10, bottom: 10 })

            // 到货币
            Column({ space: 8 }) {
              Text('到')
                .fontSize(16)
                .fontColor('#666666')

              Row() {
                // 货币选择
                Row() {
                  Text(this.toCurrency)
                    .fontSize(20)
                    .fontWeight(FontWeight.Bold)
                    .fontColor('#333333')

                  Text(this.getCurrencyName(this.toCurrency))
                    .fontSize(16)
                    .fontColor('#666666')
                    .margin({ left: 8 })

                  Text('▾')
                    .fontSize(12)
                    .fontColor('#999999')
                    .margin({ left: 4 })
                }
                .layoutWeight(1)
                .onClick(() => {
                  this.showToPicker = true;
                })

                // 金额显示
                Text(this.toAmount)
                  .fontSize(24)
                  .fontWeight(FontWeight.Bold)
                  .fontColor('#34C759')
                  .width(120)
                  .textAlign(TextAlign.End)
              }
            }
            .padding({ top: 20, bottom: 20, left: 20, right: 20 })
            .backgroundColor('#FFFFFF')
            .borderRadius(12)
            .margin({ left: 20, right: 20 })
            .shadow({ radius: 2, color: '#E5E5E5', offsetX: 0, offsetY: 1 })

            // 汇率信息
            if (this.exchangeRate > 0) {
              Column({ space: 8 }) {
                Text('汇率')
                  .fontSize(16)
                  .fontColor('#666666')

                Text(`1 ${this.fromCurrency} = ${this.exchangeRate.toFixed(4)} ${this.toCurrency}`)
                  .fontSize(20)
                  .fontWeight(FontWeight.Bold)
                  .fontColor('#FF9500')
              }
              .padding({ top: 20, bottom: 20, left: 20, right: 20 })
              .backgroundColor('#FFFFFF')
              .borderRadius(12)
              .margin({ top: 20, left: 20, right: 20 })
              .shadow({ radius: 2, color: '#E5E5E5', offsetX: 0, offsetY: 1 })
            }

            // 快捷金额
            Column({ space: 8 }) {
              Text('快捷金额')
                .fontSize(16)
                .fontColor('#666666')
                .margin({ bottom: 8 })

              Row({ space: 12 }) {
                Button('100')
                  .fontSize(16)
                  .backgroundColor('#F0F0F0')
                  .fontColor('#333333')
                  .width(60)
                  .height(40)
                  .borderRadius(20)
                  .onClick(() => {
                    this.fromAmount = '100';
                    this.calculateExchange();
                  })

                Button('500')
                  .fontSize(16)
                  .backgroundColor('#F0F0F0')
                  .fontColor('#333333')
                  .width(60)
                  .height(40)
                  .borderRadius(20)
                  .onClick(() => {
                    this.fromAmount = '500';
                    this.calculateExchange();
                  })

                Button('1000')
                  .fontSize(16)
                  .backgroundColor('#F0F0F0')
                  .fontColor('#333333')
                  .width(60)
                  .height(40)
                  .borderRadius(20)
                  .onClick(() => {
                    this.fromAmount = '1000';
                    this.calculateExchange();
                  })

                Button('10000')
                  .fontSize(16)
                  .backgroundColor('#F0F0F0')
                  .fontColor('#333333')
                  .width(60)
                  .height(40)
                  .borderRadius(20)
                  .onClick(() => {
                    this.fromAmount = '10000';
                    this.calculateExchange();
                  })
              }
            }
            .padding({ top: 20, bottom: 20, left: 20, right: 20 })
            .backgroundColor('#FFFFFF')
            .borderRadius(12)
            .margin({ top: 20, left: 20, right: 20, bottom: 20 })
            .shadow({ radius: 2, color: '#E5E5E5', offsetX: 0, offsetY: 1 })
          }
        }
        .layoutWeight(1)
        .width('100%')
        .backgroundColor('#F5F5F5')
      }

      // 货币选择器
      if (this.showFromPicker || this.showToPicker) {
        this.buildCurrencyPicker()
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#F5F5F5')
  }

  // 货币选择器
  @Builder
  buildCurrencyPicker() {
    Column() {
      // 半透明背景
      Column()
        .width('100%')
        .height('100%')
        .backgroundColor('rgba(0,0,0,0.5)')
        .onClick(() => {
          this.showFromPicker = false;
          this.showToPicker = false;
        })

      // 选择器卡片
      Column({ space: 0 }) {
        // 标题
        Row() {
          Text(this.showFromPicker ? '选择来源货币' : '选择目标货币')
            .fontSize(18)
            .fontWeight(FontWeight.Bold)
            .fontColor('#333333')
            .layoutWeight(1)

          Button('关闭')
            .fontSize(16)
            .fontColor('#007DFF')
            .backgroundColor(Color.Transparent)
            .borderColor(Color.Transparent)
            .onClick(() => {
              this.showFromPicker = false;
              this.showToPicker = false;
            })
        }
        .padding({ top: 20, bottom: 20, left: 20, right: 20 })
        .backgroundColor('#FFFFFF')
        .border({ width: { bottom: 1 }, color: '#E5E5E5' })

        // 货币列表
        List() {
          ForEach(this.currencies, (currency: ExchangeRate) => {
            ListItem() {
              Row() {
                Column({ space: 4 }) {
                  Text(currency.currency)
                    .fontSize(16)
                    .fontWeight(FontWeight.Medium)
                    .fontColor('#333333')

                  Text(`${currency.code} - ${currency.country}`)
                    .fontSize(12)
                    .fontColor('#666666')
                }
                .layoutWeight(1)

                Text(currency.middleRate.toFixed(4))
                  .fontSize(16)
                  .fontColor('#007DFF')
              }
              .padding({ top: 16, bottom: 16, left: 20, right: 20 })
              .backgroundColor('#FFFFFF')
              .onClick(() => {
                if (this.showFromPicker) {
                  this.selectCurrency(currency.code, 'from');
                } else {
                  this.selectCurrency(currency.code, 'to');
                }
              })
            }
          })
        }
        .layoutWeight(1)
        .backgroundColor('#FFFFFF')
      }
      .width('100%')
      .height('60%')
      .position({ x: 0, y: '40%' })
    }
    .width('100%')
    .height('100%')
    .position({ x: 0, y: 0 })
  }
}
