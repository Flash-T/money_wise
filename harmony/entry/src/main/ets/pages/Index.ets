class BillItem {
  title: string = ''
  time: string = ''
  amount: string = ''
  tag: string = ''
  tone: string = ''

  constructor(title: string, time: string, amount: string, tag: string, tone: string) {
    this.title = title
    this.time = time
    this.amount = amount
    this.tag = tag
    this.tone = tone
  }
}

class RiskItem {
  name: string = ''
  amount: string = ''
  hint: string = ''
  color: string = ''

  constructor(name: string, amount: string, hint: string, color: string) {
    this.name = name
    this.amount = amount
    this.hint = hint
    this.color = color
  }
}

const recentBills: BillItem[] = [
  new BillItem('午餐', '今天 12:34', '¥18.00', '合理', '#18B981'),
  new BillItem('奶茶', '今天 10:24', '¥16.00', '建议少花', '#F97316'),
  new BillItem('游戏充值', '昨天 21:45', '¥98.00', '不建议花', '#EF4444'),
  new BillItem('地铁', '昨天 08:16', '¥4.00', '合理', '#18B981')
]

const risks: RiskItem[] = [
  new RiskItem('奶茶', '¥286', '超出建议 43%', '#F97316'),
  new RiskItem('外卖', '¥512', '超出建议 28%', '#F97316'),
  new RiskItem('零食', '¥248', '在建议范围内', '#10B981')
]

@Entry
@Component
struct Index {
  @State activeTab: number = 0

  build() {
    Stack({ alignContent: Alignment.Bottom }) {
      Column() {
        if (this.activeTab === 0) {
          HomePage()
        } else if (this.activeTab === 1) {
          BillsPage()
        } else if (this.activeTab === 2) {
          AdvicePage()
        } else {
          MinePage()
        }
      }
      .width('100%')
      .height('100%')
      .backgroundColor('#F7F9FF')

      BottomNav({ activeIndex: this.activeTab, onChange: (index: number) => {
        this.activeTab = index
      }})
    }
    .width('100%')
    .height('100%')
  }
}

@Component
struct PageShell {
  @BuilderParam content: () => void

  build() {
    Scroll() {
      Column({ space: 18 }) {
        this.content()
        Blank().height(86)
      }
      .padding({ left: 18, right: 18, top: 28 })
      .width('100%')
    }
    .scrollBar(BarState.Off)
    .width('100%')
    .height('100%')
  }
}

@Component
struct HomePage {
  build() {
    PageShell() {
      HeaderBlock({ title: '该花吗', subtitle: 'AI 消费决策助手' })
      Text('早上好，今天也要理性消费哦')
        .fontSize(17)
        .fontColor('#172033')
        .fontWeight(FontWeight.Medium)
        .width('100%')

      Column({ space: 14 }) {
        Row() {
          Text('本月可自由支配')
            .fontSize(16)
            .fontColor('#667085')
          Blank()
          Text('预算管理 ›')
            .fontSize(14)
            .fontColor('#475467')
            .padding({ left: 14, right: 14, top: 8, bottom: 8 })
            .backgroundColor('rgba(255,255,255,0.72)')
            .borderRadius(22)
        }
        Text('¥2,468.00')
          .fontSize(46)
          .fontWeight(FontWeight.Bold)
          .fontColor('#121A2B')
          .width('100%')
        Row() {
          MiniMetric({ title: '本月已支出', value: '¥1,532.00', color: '#172033' })
          Divider().vertical(true).height(46).color('#E4E9F2')
          MiniMetric({ title: '本月剩余预算', value: '¥2,468.00', color: '#16B88F' })
        }
        .width('100%')
        Row() {
          Text('建议今日不超过')
            .fontSize(15)
            .fontColor('#344054')
          Blank()
          Text('¥82.00')
            .fontSize(18)
            .fontWeight(FontWeight.Bold)
            .fontColor('#3B63F6')
        }
        .padding(16)
        .backgroundColor('rgba(255,255,255,0.72)')
        .borderRadius(22)
      }
      .padding(20)
      .width('100%')
      .backgroundColor('#EAFBFF')
      .borderRadius(30)
      .border({ width: 1, color: '#BDEFFF' })

      AiCard({ title: 'AI 今日建议', content: '今天不建议再点外卖，你本周外卖已经连续 5 天了。' })

      SectionCard({ title: '高风险支出' }) {
        Row({ space: 10 }) {
          ForEach(risks, (item: RiskItem) => {
            Column({ space: 8 }) {
              Text(item.name)
                .fontSize(15)
                .fontWeight(FontWeight.Medium)
                .fontColor('#172033')
              Text(item.amount)
                .fontSize(14)
                .fontColor('#344054')
              Progress({ value: item.color === '#10B981' ? 42 : 70, total: 100, type: ProgressType.Linear })
                .color(item.color)
                .height(6)
              Text(item.hint)
                .fontSize(12)
                .fontColor(item.color)
            }
            .layoutWeight(1)
            .padding(12)
            .backgroundColor('#F8FAFF')
            .borderRadius(18)
          })
        }
      }

      RecentBillsCard()
    }
  }
}

@Component
struct BillsPage {
  build() {
    PageShell() {
      HeaderBlock({ title: '导入账单', subtitle: '快速同步你的日常消费' })
      Row({ space: 14 }) {
        ImportProvider({ icon: '微', title: '微信账单', tint: '#20BF6B' })
        ImportProvider({ icon: '支', title: '支付宝账单', tint: '#3478F6' })
      }
      SectionCard({ title: '导入方式' }) {
        ActionRow({ icon: '↥', title: '文件导入', subtitle: '支持 Excel、CSV 等账单文件' })
        ActionRow({ icon: '▧', title: '截图识别', subtitle: '本地 Qwen2.5-VL 抽取交易记录' })
        ActionRow({ icon: 'T', title: '粘贴文本', subtitle: '复制账单内容，自动识别导入' })
      }
      QuickEntryCard()
      RecentImportCard()
    }
  }
}

@Component
struct AdvicePage {
  build() {
    PageShell() {
      HeaderBlock({ title: '消费体检报告', subtitle: 'AI 为你总结这个月的花钱情况' })
      SectionCard({ title: '本月概览' }) {
        Row() {
          MiniMetric({ title: '本月收入', value: '¥5,800.00', color: '#172033' })
          MiniMetric({ title: '本月支出', value: '¥2,468.00', color: '#172033' })
        }
        Row() {
          MiniMetric({ title: '本月结余', value: '¥3,332.00', color: '#14B88A' })
          MiniMetric({ title: '存钱目标完成率', value: '83%', color: '#3478F6' })
        }
      }
      SectionCard({ title: '本月最大问题' }) {
        Text('外卖和奶茶支出偏高')
          .fontSize(22)
          .fontWeight(FontWeight.Bold)
          .fontColor('#172033')
        Text('本月外卖 + 奶茶共花费 ¥572，占总支出的 23.2%。')
          .fontSize(15)
          .fontColor('#667085')
      }
      AiCard({ title: 'AI 建议', content: '控制外卖预算，奶茶减少到每周 2 次，并把省下的钱留给存钱目标。' })
      PurchaseDecisionCard()
    }
  }
}

@Component
struct MinePage {
  build() {
    PageShell() {
      HeaderBlock({ title: '财务画像', subtitle: '先了解你，AI 才能更懂你' })
      ProfileRow({ icon: '💳', title: '月收入', subtitle: '税后收入（可自由支配部分）', value: '¥5,800' })
      ProfileRow({ icon: '🏠', title: '固定支出', subtitle: '房租、交通、保险等必要支出', value: '¥1,800' })
      ProfileRow({ icon: '🎯', title: '存钱目标', subtitle: '每月希望存下多少钱', value: '¥1,000' })
      ProfileRow({ icon: '🛡', title: '消费控制强度', subtitle: '希望如何管理消费', value: '正常控制' })
      AiCard({ title: 'AI 会根据这些信息', content: '判断哪些钱该花、哪些钱不该花，并为你提供更精准的消费建议。' })
    }
  }
}

@Component
struct HeaderBlock {
  title: string = ''
  subtitle: string = ''

  build() {
    Row() {
      Column({ space: 4 }) {
        Text(this.title)
          .fontSize(34)
          .fontWeight(FontWeight.Bold)
          .fontColor('#111827')
        Text(this.subtitle)
          .fontSize(16)
          .fontColor('#667085')
      }
      .alignItems(HorizontalAlign.Start)
      Blank()
      Text('◔')
        .fontSize(26)
        .fontColor('#172033')
    }
    .width('100%')
  }
}

@Component
struct SectionCard {
  title: string = ''
  @BuilderParam content: () => void

  build() {
    Column({ space: 14 }) {
      Text(this.title)
        .fontSize(20)
        .fontWeight(FontWeight.Bold)
        .fontColor('#172033')
        .width('100%')
      this.content()
    }
    .padding(18)
    .width('100%')
    .backgroundColor('rgba(255,255,255,0.86)')
    .borderRadius(24)
    .border({ width: 1, color: '#E7ECF5' })
  }
}

@Component
struct MiniMetric {
  title: string = ''
  value: string = ''
  color: string = '#172033'

  build() {
    Column({ space: 6 }) {
      Text(this.title)
        .fontSize(14)
        .fontColor('#667085')
      Text(this.value)
        .fontSize(22)
        .fontWeight(FontWeight.Bold)
        .fontColor(this.color)
    }
    .layoutWeight(1)
    .alignItems(HorizontalAlign.Start)
  }
}

@Component
struct AiCard {
  title: string = ''
  content: string = ''

  build() {
    Row({ space: 14 }) {
      Text('AI')
        .fontSize(15)
        .fontWeight(FontWeight.Bold)
        .fontColor('#3478F6')
        .width(54)
        .height(54)
        .textAlign(TextAlign.Center)
        .backgroundColor('#EEF4FF')
        .borderRadius(27)
      Column({ space: 6 }) {
        Text(this.title)
          .fontSize(17)
          .fontWeight(FontWeight.Bold)
          .fontColor('#3478F6')
        Text(this.content)
          .fontSize(19)
          .lineHeight(29)
          .fontWeight(FontWeight.Medium)
          .fontColor('#172033')
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)
    }
    .padding(20)
    .width('100%')
    .backgroundColor('#F8FAFF')
    .borderRadius(26)
    .border({ width: 1, color: '#DDE7FF' })
  }
}

@Component
struct RecentBillsCard {
  build() {
    SectionCard({ title: '最近账单' }) {
      ForEach(recentBills, (item: BillItem) => {
        Row() {
          Column({ space: 4 }) {
            Text(item.title)
              .fontSize(17)
              .fontWeight(FontWeight.Medium)
              .fontColor('#172033')
            Text(item.time)
              .fontSize(13)
              .fontColor('#98A2B3')
          }
          .alignItems(HorizontalAlign.Start)
          Blank()
          Text(item.amount)
            .fontSize(17)
            .fontWeight(FontWeight.Bold)
            .fontColor('#172033')
          Text(item.tag)
            .fontSize(13)
            .fontColor(item.tone)
            .padding({ left: 12, right: 12, top: 6, bottom: 6 })
            .backgroundColor('#F5F7FB')
            .borderRadius(16)
            .margin({ left: 12 })
        }
        .height(58)
      })
    }
  }
}

@Component
struct ImportProvider {
  icon: string = ''
  title: string = ''
  tint: string = '#3478F6'

  build() {
    Column({ space: 12 }) {
      Text(this.icon)
        .fontSize(26)
        .fontWeight(FontWeight.Bold)
        .fontColor(Color.White)
        .width(58)
        .height(58)
        .textAlign(TextAlign.Center)
        .backgroundColor(this.tint)
        .borderRadius(18)
      Text(this.title)
        .fontSize(20)
        .fontWeight(FontWeight.Bold)
        .fontColor(this.tint)
      Text('导入文件 / 对账单')
        .fontSize(14)
        .fontColor('#667085')
    }
    .alignItems(HorizontalAlign.Start)
    .layoutWeight(1)
    .padding(18)
    .height(180)
    .backgroundColor('#F8FAFF')
    .borderRadius(26)
    .border({ width: 1, color: '#E2E8F0' })
  }
}

@Component
struct ActionRow {
  icon: string = ''
  title: string = ''
  subtitle: string = ''

  build() {
    Row({ space: 14 }) {
      Text(this.icon)
        .fontSize(22)
        .fontColor('#3478F6')
        .width(42)
        .height(42)
        .textAlign(TextAlign.Center)
        .backgroundColor('#EEF4FF')
        .borderRadius(14)
      Column({ space: 4 }) {
        Text(this.title).fontSize(17).fontWeight(FontWeight.Medium).fontColor('#172033')
        Text(this.subtitle).fontSize(13).fontColor('#667085')
      }
      .alignItems(HorizontalAlign.Start)
      Blank()
      Text('›').fontSize(26).fontColor('#98A2B3')
    }
    .height(64)
  }
}

@Component
struct QuickEntryCard {
  build() {
    SectionCard({ title: '快速记一笔' }) {
      Text('今天吃饭 28，奶茶 14，地铁 4')
        .fontSize(21)
        .fontColor('#98A2B3')
        .padding(18)
        .width('100%')
        .height(108)
        .backgroundColor('#F8FAFF')
        .borderRadius(22)
      Text('AI 已识别为 3 笔账单：餐饮、奶茶、交通')
        .fontSize(15)
        .fontColor('#3478F6')
    }
  }
}

@Component
struct RecentImportCard {
  build() {
    SectionCard({ title: '最近导入' }) {
      ActionRow({ icon: '微', title: '微信账单_2025年05月', subtitle: '导入成功 ¥1,246.80' })
      ActionRow({ icon: '支', title: '支付宝账单_2025年05月', subtitle: '导入成功 ¥2,014.90' })
    }
  }
}

@Component
struct PurchaseDecisionCard {
  build() {
    SectionCard({ title: '这笔钱该花吗？' }) {
      Row({ space: 16 }) {
        Text('🎧')
          .fontSize(48)
        Column({ space: 6 }) {
          Text('蓝牙耳机')
            .fontSize(22)
            .fontWeight(FontWeight.Bold)
            .fontColor('#172033')
          Text('¥499 · 非刚需 · 本周内')
            .fontSize(14)
            .fontColor('#667085')
        }
        .alignItems(HorizontalAlign.Start)
      }
      Text('建议延后')
        .fontSize(28)
        .fontWeight(FontWeight.Bold)
        .fontColor('#EF4444')
      Text('本月自由预算只剩 320 元，购买后会超出建议范围。可以等下月发工资后再买，或先考虑二手和平替。')
        .fontSize(16)
        .lineHeight(25)
        .fontColor('#475467')
    }
  }
}

@Component
struct ProfileRow {
  icon: string = ''
  title: string = ''
  subtitle: string = ''
  value: string = ''

  build() {
    Row({ space: 16 }) {
      Text(this.icon)
        .fontSize(24)
        .width(50)
        .height(50)
        .textAlign(TextAlign.Center)
        .backgroundColor('#F2F6FF')
        .borderRadius(16)
      Column({ space: 4 }) {
        Text(this.title).fontSize(19).fontWeight(FontWeight.Bold).fontColor('#172033')
        Text(this.subtitle).fontSize(14).fontColor('#667085')
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
      Text(this.value).fontSize(18).fontWeight(FontWeight.Medium).fontColor('#667085')
    }
    .padding(18)
    .width('100%')
    .backgroundColor('rgba(255,255,255,0.86)')
    .borderRadius(24)
    .border({ width: 1, color: '#E7ECF5' })
  }
}

@Component
struct BottomNav {
  activeIndex: number = 0
  onChange: (index: number) => void = (index: number) => {}

  build() {
    Row() {
      NavItem({ index: 0, activeIndex: this.activeIndex, icon: '⌂', label: '首页', onTap: this.onChange })
      NavItem({ index: 1, activeIndex: this.activeIndex, icon: '☰', label: '账单', onTap: this.onChange })
      NavItem({ index: 2, activeIndex: this.activeIndex, icon: '✦', label: 'AI建议', onTap: this.onChange })
      NavItem({ index: 3, activeIndex: this.activeIndex, icon: '●', label: '我的', onTap: this.onChange })
    }
    .height(72)
    .margin({ left: 18, right: 18, bottom: 16 })
    .padding({ left: 8, right: 8 })
    .backgroundColor('rgba(255,255,255,0.92)')
    .borderRadius(28)
    .border({ width: 1, color: '#E7ECF5' })
  }
}

@Component
struct NavItem {
  index: number = 0
  activeIndex: number = 0
  icon: string = ''
  label: string = ''
  onTap: (index: number) => void = (index: number) => {}

  build() {
    Column({ space: 3 }) {
      Text(this.icon)
        .fontSize(22)
        .fontColor(this.activeIndex === this.index ? '#3478F6' : '#A8B2C3')
      Text(this.label)
        .fontSize(12)
        .fontWeight(this.activeIndex === this.index ? FontWeight.Bold : FontWeight.Regular)
        .fontColor(this.activeIndex === this.index ? '#3478F6' : '#8A94A6')
    }
    .layoutWeight(1)
    .onClick(() => {
      this.onTap(this.index)
    })
  }
}
