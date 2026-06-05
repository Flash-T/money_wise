import promptAction from '@ohos.promptAction';
import preferences from '@ohos.data.preferences';
import common from '@ohos.app.ability.common';
import { ApiClient, ApiError } from '../common/ApiClient';
import { APP_NAME } from '../common/AppConfig';

class BillRow {
  id: number = 0
  title: string = ''
  time: string = ''
  amount: string = ''
  tag: string = ''
  tone: string = '#18B981'

  constructor(id: number, title: string, time: string, amount: string, tag: string, tone: string) {
    this.id = id
    this.title = title
    this.time = time
    this.amount = amount
    this.tag = tag
    this.tone = tone
  }
}

class RiskRow {
  name: string = ''
  amount: string = ''
  hint: string = ''
  color: string = '#10B981'

  constructor(name: string, amount: string, hint: string, color: string) {
    this.name = name
    this.amount = amount
    this.hint = hint
    this.color = color
  }
}

class AuthPayload {
  username: string = ''
  password: string = ''
  nickname: string = ''
}

class ProfilePayload {
  monthlyIncome: number = 0
  fixedExpense: number = 0
  savingTarget: number = 0
  debtAmount: number = 0
  lifeStage: string = 'NEW_WORKER'
  controlLevel: string = 'NORMAL'
  goalName: string = ''
}

class TextPayload {
  text: string = ''
  source: string = 'TEXT'
}

class PurchasePayload {
  itemName: string = ''
  amount: number = 0
  categoryName: string = '数码配件'
  needLevel: string = 'NOT_NEEDED'
  planUse: string = '日常娱乐'
  buyTime: string = '本周内'
}

@Entry
@Component
struct Index {
  private api: ApiClient = new ApiClient()

  @State booting: boolean = true
  @State activeTab: number = 0
  @State isAuthed: boolean = false
  @State loading: boolean = false
  @State message: string = '欢迎回来'
  @State userNickname: string = '理性消费者'

  @State username: string = 'demo'
  @State password: string = '123456'
  @State nickname: string = '理性消费者'

  @State monthlyIncome: string = '5800'
  @State fixedExpense: string = '1800'
  @State savingTarget: string = '1000'
  @State debtAmount: string = '0'
  @State goalName: string = '旅行基金'

  @State monthlyExpense: string = '¥0.00'
  @State freeBudgetLeft: string = '¥0.00'
  @State dailySuggestion: string = '¥0.00'
  @State todayAdvice: string = '记录几笔消费后，我会帮你判断今天还能花多少。'
  @State savingProgress: string = '¥0.00'
  @State risks: RiskRow[] = []
  @State bills: BillRow[] = []

  @State quickText: string = '今天吃饭 28，奶茶 14，地铁 4'
  @State previewText: string = '输入一句话后，可先预览识别结果。'

  @State reportTitle: string = '消费体检报告'
  @State reportSummary: string = '本月还没有足够记录，先记几笔账试试。'
  @State reportAdvice: string = '暂无建议'

  @State itemName: string = '蓝牙耳机'
  @State itemAmount: string = '499'
  @State decision: string = '等待判断'
  @State decisionReason: string = '输入想买的东西，让 AI 帮你判断。'
  @State wishlistNote: string = '还没有加入冷静清单的物品。'

  aboutToAppear(): void {
    this.restoreSession()
  }

  async restoreSession(): Promise<void> {
    this.booting = true
    try {
      const store = await this.store()
      const token = (await store.get('token', '')).toString()
      const savedName = (await store.get('nickname', '')).toString()
      if (token.length === 0) {
        await this.warmupService()
        this.booting = false
        return
      }
      this.api.setToken(token)
      const raw = await this.api.get('/me')
      const user = JSON.parse(raw) as Record<string, Object>
      this.userNickname = this.asString(user['nickname'], savedName.length > 0 ? savedName : this.userNickname)
      this.username = this.asString(user['username'], this.username)
      this.isAuthed = true
      await this.refreshAll()
    } catch (err) {
      await this.clearSessionOnly()
      this.message = '登录已过期，请重新登录。'
    } finally {
      this.booting = false
    }
  }

  async warmupService(): Promise<void> {
    try {
      await this.api.get('/ping')
      this.message = '欢迎回来'
    } catch (err) {
      this.message = '服务暂时不可用，请稍后再试。'
    }
  }

  async login(register: boolean): Promise<void> {
    if (this.username.trim().length === 0 || this.password.trim().length === 0) {
      this.toast('请填写用户名和密码。')
      return
    }
    this.loading = true
    try {
      const body = new AuthPayload()
      body.username = this.username.trim()
      body.password = this.password
      body.nickname = register ? this.nickname.trim() : ''
      const raw = await this.api.post(register ? '/auth/register' : '/auth/login', body)
      const parsed = JSON.parse(raw) as Record<string, Object>
      const user = parsed['user'] as Record<string, Object>
      const token = this.asString(parsed['token'])
      this.api.setToken(token)
      this.userNickname = this.asString(user['nickname'], this.nickname)
      await this.saveSession(token, this.userNickname)
      this.isAuthed = true
      this.message = register ? '注册成功，欢迎开始记账。' : '登录成功。'
      await this.refreshAll()
    } catch (err) {
      this.toast(this.friendlyError(err))
    } finally {
      this.loading = false
    }
  }

  async refreshAll(): Promise<void> {
    if (!this.isAuthed) {
      return
    }
    await this.loadProfile()
    await this.loadDashboard()
    await this.loadBills()
    await this.loadReport()
    await this.loadWishlist()
  }

  async loadProfile(): Promise<void> {
    try {
      const raw = await this.api.get('/profile')
      const profile = JSON.parse(raw) as Record<string, Object>
      this.monthlyIncome = this.asMoneyInput(profile['monthlyIncome'], this.monthlyIncome)
      this.fixedExpense = this.asMoneyInput(profile['fixedExpense'], this.fixedExpense)
      this.savingTarget = this.asMoneyInput(profile['savingTarget'], this.savingTarget)
      this.debtAmount = this.asMoneyInput(profile['debtAmount'], this.debtAmount)
      this.goalName = this.asString(profile['goalName'], this.goalName)
    } catch (err) {
      this.message = this.friendlyError(err)
    }
  }

  async saveProfile(): Promise<void> {
    this.loading = true
    try {
      const body = new ProfilePayload()
      body.monthlyIncome = this.num(this.monthlyIncome)
      body.fixedExpense = this.num(this.fixedExpense)
      body.savingTarget = this.num(this.savingTarget)
      body.debtAmount = this.num(this.debtAmount)
      body.goalName = this.goalName
      await this.api.put('/profile', body)
      this.toast('财务画像已保存。')
      await this.loadDashboard()
      await this.loadReport()
    } catch (err) {
      this.toast(this.friendlyError(err))
    } finally {
      this.loading = false
    }
  }

  async loadDashboard(): Promise<void> {
    try {
      const raw = await this.api.get('/dashboard')
      const dashboard = JSON.parse(raw) as Record<string, Object>
      this.monthlyExpense = this.money(dashboard['monthlyExpense'])
      this.freeBudgetLeft = this.money(dashboard['freeBudgetLeft'])
      this.dailySuggestion = this.money(dashboard['dailySuggestion'])
      this.todayAdvice = this.asString(dashboard['todayAdvice'], this.todayAdvice)
      this.savingProgress = this.money(dashboard['savingProgress'])
      this.risks = this.parseRisks(dashboard['riskyCategories'])
      this.bills = this.parseBills(dashboard['recentBills'])
    } catch (err) {
      this.message = this.friendlyError(err)
    }
  }

  async loadBills(): Promise<void> {
    try {
      const raw = await this.api.get('/bills')
      this.bills = this.parseBills(JSON.parse(raw) as Object)
    } catch (err) {
      this.message = this.friendlyError(err)
    }
  }

  async previewQuickText(): Promise<void> {
    if (this.quickText.trim().length === 0) {
      this.previewText = '先写一句消费记录，例如：今天吃饭 28。'
      return
    }
    try {
      const body = new TextPayload()
      body.text = this.quickText
      const raw = await this.api.post('/bills/parse-text', body)
      const rows = this.parseBillRequests(JSON.parse(raw) as Object)
      this.previewText = rows.length === 0 ? '暂未识别到账单，可以换一种说法。' : rows.join('；')
    } catch (err) {
      this.previewText = this.friendlyError(err)
    }
  }

  async saveQuickText(): Promise<void> {
    if (this.quickText.trim().length === 0) {
      this.toast('先写一句消费记录。')
      return
    }
    this.loading = true
    try {
      const body = new TextPayload()
      body.text = this.quickText
      body.source = 'TEXT'
      await this.api.post('/import/wechat', body)
      this.toast('账单已保存。')
      this.previewText = '已保存，继续输入下一笔也可以。'
      await this.loadDashboard()
      await this.loadBills()
      await this.loadReport()
      this.activeTab = 1
    } catch (err) {
      this.toast(this.friendlyError(err))
    } finally {
      this.loading = false
    }
  }

  async deleteBill(id: number): Promise<void> {
    try {
      await this.api.delete(`/bills/${id}`)
      this.toast('账单已删除。')
      await this.loadDashboard()
      await this.loadBills()
      await this.loadReport()
    } catch (err) {
      this.toast(this.friendlyError(err))
    }
  }

  async loadReport(): Promise<void> {
    try {
      const raw = await this.api.get('/reports/monthly')
      const report = JSON.parse(raw) as Record<string, Object>
      this.reportTitle = `消费体检报告 ${this.asString(report['periodKey'], '')}`
      const summary = report['summary'] as Record<string, Object>
      this.reportSummary = `本月支出 ${this.money(summary['monthlyExpense'])}，剩余自由预算 ${this.money(summary['freeBudgetLeft'])}，存钱进度 ${this.money(summary['savingProgress'])}。`
      this.reportAdvice = this.parseFirstInsight(report['insights'])
    } catch (err) {
      this.reportSummary = this.friendlyError(err)
    }
  }

  async decidePurchase(addToWishlist: boolean): Promise<void> {
    if (this.itemName.trim().length === 0 || this.num(this.itemAmount) <= 0) {
      this.toast('请填写想买的东西和金额。')
      return
    }
    this.loading = true
    try {
      const body = new PurchasePayload()
      body.itemName = this.itemName.trim()
      body.amount = this.num(this.itemAmount)
      const raw = await this.api.post(addToWishlist ? '/wishlist' : '/ai/purchase-decision', body)
      const parsed = JSON.parse(raw) as Record<string, Object>
      this.decision = this.decisionText(this.asString(parsed['decision'], 'DELAY'))
      this.decisionReason = this.asString(parsed['reason'], '建议先放入冷静清单，明天再决定。')
      this.toast(addToWishlist ? '已加入冷静清单。' : 'AI 已给出建议。')
      if (addToWishlist) {
        await this.loadWishlist()
      }
    } catch (err) {
      this.toast(this.friendlyError(err))
    } finally {
      this.loading = false
    }
  }

  async loadWishlist(): Promise<void> {
    try {
      const raw = await this.api.get('/wishlist')
      const rows = JSON.parse(raw) as Array<Record<string, Object>>
      if (rows.length === 0) {
        this.wishlistNote = '还没有加入冷静清单的物品。'
        return
      }
      const first = rows[0]
      this.wishlistNote = `${this.asString(first['itemName'], '想买的东西')} 已在冷静清单，建议：${this.decisionText(this.asString(first['decision'], 'DELAY'))}`
    } catch (err) {
      this.wishlistNote = '冷静清单暂时无法加载。'
    }
  }

  async logout(): Promise<void> {
    await this.clearSessionOnly()
    this.isAuthed = false
    this.activeTab = 0
    this.message = '已退出登录。'
  }

  build() {
    Stack({ alignContent: Alignment.Bottom }) {
      if (this.booting) {
        this.SplashPage()
      } else if (!this.isAuthed) {
        this.AuthPage()
      } else {
        Column() {
          if (this.activeTab === 0) {
            this.HomePage()
          } else if (this.activeTab === 1) {
            this.BillsPage()
          } else if (this.activeTab === 2) {
            this.AdvicePage()
          } else {
            this.MinePage()
          }
        }
        .width('100%')
        .height('100%')
        .backgroundColor('#F7F9FF')
        this.BottomNav()
      }
    }
    .width('100%')
    .height('100%')
  }

  @Builder
  SplashPage() {
    Column({ space: 14 }) {
      Text(APP_NAME)
        .fontSize(42)
        .fontWeight(FontWeight.Bold)
        .fontColor('#111827')
      Text('正在整理你的消费建议')
        .fontSize(16)
        .fontColor('#667085')
    }
    .justifyContent(FlexAlign.Center)
    .width('100%')
    .height('100%')
    .backgroundColor('#F7F9FF')
  }

  @Builder
  AuthPage() {
    Scroll() {
      Column({ space: 18 }) {
        Column({ space: 10 }) {
          Text(APP_NAME)
            .fontSize(42)
            .fontWeight(FontWeight.Bold)
            .fontColor('#111827')
            .width('100%')
          Text('AI 消费决策记账助手')
            .fontSize(18)
            .fontColor('#667085')
            .width('100%')
        }
        .alignItems(HorizontalAlign.Start)
        .width('100%')
        .margin({ top: 60, bottom: 8 })

        Column({ space: 12 }) {
          this.Metric('本月可花', '清楚', '#3478F6')
          this.Metric('买前判断', '冷静', '#16B88F')
        }
        .padding(20)
        .width('100%')
        .backgroundColor('#EAFBFF')
        .borderRadius(30)
        .border({ width: 1, color: '#BDEFFF' })

        AppCard({ title: '登录 / 注册' }) {
          TextInput({ text: this.username, placeholder: '用户名' })
            .onChange((value: string) => {
              this.username = value
            })
            .height(48)
            .backgroundColor('#F8FAFF')
            .borderRadius(14)
          TextInput({ text: this.password, placeholder: '密码' })
            .type(InputType.Password)
            .onChange((value: string) => {
              this.password = value
            })
            .height(48)
            .backgroundColor('#F8FAFF')
            .borderRadius(14)
          TextInput({ text: this.nickname, placeholder: '昵称（注册时使用）' })
            .onChange((value: string) => {
              this.nickname = value
            })
            .height(48)
            .backgroundColor('#F8FAFF')
            .borderRadius(14)
          Row({ space: 12 }) {
            Button(this.loading ? '登录中' : '登录')
              .layoutWeight(1)
              .height(48)
              .borderRadius(16)
              .onClick(() => {
                this.login(false)
              })
            Button(this.loading ? '请稍候' : '注册并登录')
              .layoutWeight(1)
              .height(48)
              .borderRadius(16)
              .backgroundColor('#111827')
              .onClick(() => {
                this.login(true)
              })
          }
        }
        this.Info(this.message)
      }
      .padding(20)
      .width('100%')
    }
    .backgroundColor('#F7F9FF')
  }

  @Builder
  HomePage() {
    PageShell() {
      this.Header(APP_NAME, `${this.userNickname}，今天也要理性消费`)
      Row() {
        Text('今日消费概览')
          .fontSize(17)
          .fontColor('#172033')
          .fontWeight(FontWeight.Medium)
        Blank()
        Button(this.loading ? '刷新中' : '刷新')
          .height(36)
          .borderRadius(18)
          .onClick(() => {
            this.refreshAll()
          })
      }
      .width('100%')
      Column({ space: 14 }) {
        Text('本月可自由支配')
          .fontSize(16)
          .fontColor('#667085')
          .width('100%')
        Text(this.freeBudgetLeft)
          .fontSize(44)
          .fontWeight(FontWeight.Bold)
          .fontColor('#121A2B')
          .width('100%')
        Row() {
          this.Metric('本月已支出', this.monthlyExpense, '#172033')
          this.Metric('今日建议不超过', this.dailySuggestion, '#3478F6')
        }
        Row() {
          this.Metric('存钱目标', this.moneyText(this.savingTarget), '#172033')
          this.Metric('当前进度', this.savingProgress, '#16B88F')
        }
      }
      .padding(20)
      .width('100%')
      .backgroundColor('#EAFBFF')
      .borderRadius(30)
      .border({ width: 1, color: '#BDEFFF' })
      this.AiCard('AI 今日建议', this.todayAdvice)
      this.RiskCard()
      this.RecentBills(false)
    }
  }

  @Builder
  BillsPage() {
    PageShell() {
      this.Header('账单', '一句话记账，自动分类并给出消费判断')
      AppCard({ title: '快速记一笔' }) {
        TextArea({ text: this.quickText, placeholder: '今天吃饭 28，奶茶 14，地铁 4' })
          .height(92)
          .backgroundColor('#F8FAFF')
          .borderRadius(16)
          .onChange((value: string) => {
            this.quickText = value
          })
        Text(this.previewText)
          .fontSize(14)
          .fontColor('#667085')
          .width('100%')
        Row({ space: 12 }) {
          Button('预览识别')
            .layoutWeight(1)
            .height(44)
            .borderRadius(16)
            .onClick(() => {
              this.previewQuickText()
            })
          Button(this.loading ? '保存中' : '保存账单')
            .layoutWeight(1)
            .height(44)
            .borderRadius(16)
            .backgroundColor('#111827')
            .onClick(() => {
              this.saveQuickText()
            })
        }
      }
      this.RecentBills(true)
    }
  }

  @Builder
  AdvicePage() {
    PageShell() {
      this.Header('AI 建议', '消费体检报告与购买决策')
      AppCard({ title: this.reportTitle }) {
        Text(this.reportSummary)
          .fontSize(17)
          .lineHeight(26)
          .fontColor('#172033')
          .width('100%')
        this.Info(this.reportAdvice)
        Button('刷新月报')
          .height(44)
          .borderRadius(16)
          .onClick(() => {
            this.loadReport()
          })
      }
      AppCard({ title: '这笔钱该花吗？' }) {
        TextInput({ text: this.itemName, placeholder: '想买什么' })
          .height(46)
          .backgroundColor('#F8FAFF')
          .borderRadius(14)
          .onChange((value: string) => {
            this.itemName = value
          })
        TextInput({ text: this.itemAmount, placeholder: '金额' })
          .type(InputType.Number)
          .height(46)
          .backgroundColor('#F8FAFF')
          .borderRadius(14)
          .onChange((value: string) => {
            this.itemAmount = value
          })
        Text(this.decision)
          .fontSize(28)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.decision === '建议等等看' || this.decision === '不建议花' ? '#EF4444' : '#16B88F')
          .width('100%')
        Text(this.decisionReason)
          .fontSize(16)
          .lineHeight(25)
          .fontColor('#475467')
          .width('100%')
        Row({ space: 12 }) {
          Button('问 AI')
            .layoutWeight(1)
            .height(44)
            .borderRadius(16)
            .onClick(() => {
              this.decidePurchase(false)
            })
          Button('加入冷静清单')
            .layoutWeight(1)
            .height(44)
            .borderRadius(16)
            .backgroundColor('#111827')
            .onClick(() => {
              this.decidePurchase(true)
            })
        }
      }
      AppCard({ title: '冷静清单' }) {
        this.Info(this.wishlistNote)
      }
    }
  }

  @Builder
  MinePage() {
    PageShell() {
      this.Header('我的', '财务画像与目标')
      AppCard({ title: '账户' }) {
        Text(this.userNickname)
          .fontSize(28)
          .fontWeight(FontWeight.Bold)
          .fontColor('#111827')
          .width('100%')
        Text('你的预算和消费建议会基于这份画像生成。')
          .fontSize(15)
          .fontColor('#667085')
          .width('100%')
      }
      AppCard({ title: '财务画像' }) {
        this.InputRow('月收入', this.monthlyIncome, (value: string) => {
          this.monthlyIncome = value
        })
        this.InputRow('固定支出', this.fixedExpense, (value: string) => {
          this.fixedExpense = value
        })
        this.InputRow('存钱目标', this.savingTarget, (value: string) => {
          this.savingTarget = value
        })
        this.InputRow('负债金额', this.debtAmount, (value: string) => {
          this.debtAmount = value
        })
        TextInput({ text: this.goalName, placeholder: '目标名称' })
          .height(46)
          .backgroundColor('#F8FAFF')
          .borderRadius(14)
          .onChange((value: string) => {
            this.goalName = value
          })
        Button(this.loading ? '保存中' : '保存画像')
          .height(46)
          .borderRadius(16)
          .backgroundColor('#111827')
          .onClick(() => {
            this.saveProfile()
          })
      }
      Button('退出登录')
        .height(46)
        .borderRadius(16)
        .backgroundColor('#EF4444')
        .onClick(() => {
          this.logout()
        })
    }
  }

  @Builder
  BottomNav() {
    Row() {
      this.NavButton(0, '首页', 'H')
      this.NavButton(1, '账单', 'B')
      this.NavButton(2, 'AI建议', 'AI')
      this.NavButton(3, '我的', 'M')
    }
    .height(72)
    .margin({ left: 18, right: 18, bottom: 16 })
    .padding({ left: 8, right: 8 })
    .backgroundColor('rgba(255,255,255,0.94)')
    .borderRadius(28)
    .border({ width: 1, color: '#E7ECF5' })
  }

  @Builder
  NavButton(index: number, label: string, icon: string) {
    Column({ space: 3 }) {
      Text(icon)
        .fontSize(index === 2 ? 15 : 18)
        .fontWeight(FontWeight.Bold)
        .fontColor(this.activeTab === index ? '#3478F6' : '#A8B2C3')
      Text(label)
        .fontSize(12)
        .fontWeight(this.activeTab === index ? FontWeight.Bold : FontWeight.Regular)
        .fontColor(this.activeTab === index ? '#3478F6' : '#8A94A6')
    }
    .layoutWeight(1)
    .height(64)
    .justifyContent(FlexAlign.Center)
    .backgroundColor(this.activeTab === index ? '#EEF4FF' : 'rgba(255,255,255,0)')
    .borderRadius(22)
    .onClick(() => {
      this.activeTab = index
      if (index === 0) {
        this.loadDashboard()
      } else if (index === 1) {
        this.loadBills()
      } else if (index === 2) {
        this.loadReport()
        this.loadWishlist()
      }
    })
  }

  @Builder
  Header(title: string, subtitle: string) {
    Row() {
      Column({ space: 4 }) {
        Text(title)
          .fontSize(34)
          .fontWeight(FontWeight.Bold)
          .fontColor('#111827')
        Text(subtitle)
          .fontSize(16)
          .fontColor('#667085')
      }
      .alignItems(HorizontalAlign.Start)
      Blank()
      Text(this.loading ? '处理中' : '已同步')
        .fontSize(13)
        .fontColor(this.loading ? '#F97316' : '#16B88F')
        .padding({ left: 12, right: 12, top: 7, bottom: 7 })
        .backgroundColor('#F8FAFF')
        .borderRadius(18)
    }
    .width('100%')
  }

  @Builder
  Metric(title: string, value: string, color: string) {
    Column({ space: 6 }) {
      Text(title)
        .fontSize(14)
        .fontColor('#667085')
      Text(value)
        .fontSize(21)
        .fontWeight(FontWeight.Bold)
        .fontColor(color)
    }
    .layoutWeight(1)
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  AiCard(title: string, content: string) {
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
        Text(title)
          .fontSize(17)
          .fontWeight(FontWeight.Bold)
          .fontColor('#3478F6')
        Text(content)
          .fontSize(18)
          .lineHeight(28)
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

  @Builder
  RiskCard() {
    AppCard({ title: '高风险支出' }) {
      if (this.risks.length === 0) {
        this.Info('暂无风险类别。保存几笔账单后，这里会显示本月支出重点。')
      } else {
        ForEach(this.risks, (item: RiskRow) => {
          Row() {
            Text(item.name)
              .fontSize(17)
              .fontWeight(FontWeight.Medium)
              .fontColor('#172033')
            Blank()
            Column({ space: 4 }) {
              Text(item.amount)
                .fontSize(16)
                .fontWeight(FontWeight.Bold)
                .fontColor('#172033')
              Text(item.hint)
                .fontSize(12)
                .fontColor(item.color)
            }
            .alignItems(HorizontalAlign.End)
          }
          .padding(12)
          .backgroundColor('#F8FAFF')
          .borderRadius(16)
        })
      }
    }
  }

  @Builder
  RecentBills(canDelete: boolean) {
    AppCard({ title: canDelete ? '全部账单' : '最近账单' }) {
      if (this.bills.length === 0) {
        this.Info('还没有账单。去“账单”页输入一句话，先记一笔试试。')
      } else {
        ForEach(this.bills, (item: BillRow) => {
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
              .padding({ left: 10, right: 10, top: 6, bottom: 6 })
              .backgroundColor('#F5F7FB')
              .borderRadius(16)
              .margin({ left: 10 })
            if (canDelete) {
              Button('删')
                .height(32)
                .width(44)
                .margin({ left: 8 })
                .backgroundColor('#FEE2E2')
                .fontColor('#EF4444')
                .onClick(() => {
                  this.deleteBill(item.id)
                })
            }
          }
          .height(62)
        })
      }
    }
  }

  @Builder
  InputRow(label: string, value: string, change: (value: string) => void) {
    Row({ space: 12 }) {
      Text(label)
        .fontSize(15)
        .fontColor('#667085')
        .width(78)
      TextInput({ text: value, placeholder: label })
        .type(InputType.Number)
        .layoutWeight(1)
        .height(44)
        .backgroundColor('#F8FAFF')
        .borderRadius(14)
        .onChange(change)
    }
  }

  @Builder
  Info(text: string) {
    Text(text)
      .fontSize(15)
      .lineHeight(24)
      .fontColor('#667085')
      .padding(14)
      .width('100%')
      .backgroundColor('#F8FAFF')
      .borderRadius(16)
  }

  parseBills(value: Object): BillRow[] {
    const array = value as Array<Record<string, Object>>
    const result: BillRow[] = []
    for (let i = 0; i < array.length; i++) {
      const row = array[i]
      const judgement = this.asString(row['aiJudgement'], 'OK_SPEND')
      result.push(new BillRow(
        this.asNumber(row['id']),
        this.asString(row['merchant'], '账单'),
        this.shortTime(this.asString(row['consumeTime'], '')),
        this.money(row['amount']),
        this.judgementText(judgement),
        this.judgementColor(judgement)
      ))
    }
    return result
  }

  parseRisks(value: Object): RiskRow[] {
    const array = value as Array<Record<string, Object>>
    const result: RiskRow[] = []
    for (let i = 0; i < array.length; i++) {
      const row = array[i]
      result.push(new RiskRow(
        this.asString(row['categoryName'], '其他'),
        this.money(row['amount']),
        `本月 ${this.asString(row['count'], '0')} 笔`,
        i < 2 ? '#F97316' : '#10B981'
      ))
    }
    return result
  }

  parseBillRequests(value: Object): string[] {
    const array = value as Array<Record<string, Object>>
    const result: string[] = []
    for (let i = 0; i < array.length; i++) {
      const row = array[i]
      result.push(`${this.asString(row['merchant'], '账单')} ${this.money(row['amount'])} · ${this.asString(row['categoryName'], '其他')}`)
    }
    return result
  }

  parseFirstInsight(value: Object): string {
    const array = value as Array<Record<string, Object>>
    if (array.length === 0) {
      return '暂无 AI 建议。'
    }
    const row = array[0]
    return `${this.asString(row['title'], 'AI 建议')}：${this.asString(row['content'], '')}`
  }

  judgementText(value: string): string {
    if (value === 'MUST_SPEND') return '必要'
    if (value === 'SPEND_LESS') return '少花'
    if (value === 'NOT_RECOMMENDED') return '不建议'
    if (value === 'DELAY') return '等等'
    return '合理'
  }

  judgementColor(value: string): string {
    if (value === 'SPEND_LESS' || value === 'DELAY') return '#F97316'
    if (value === 'NOT_RECOMMENDED') return '#EF4444'
    return '#18B981'
  }

  decisionText(value: string): string {
    if (value === 'NOT_RECOMMENDED') return '不建议花'
    if (value === 'DELAY') return '建议等等看'
    if (value === 'SPEND_LESS') return '可以少花点'
    return '可以考虑'
  }

  money(value: Object): string {
    return `¥${this.asNumber(value).toFixed(2)}`
  }

  moneyText(value: string): string {
    return `¥${this.num(value).toFixed(2)}`
  }

  num(value: string): number {
    const parsed = Number(value)
    return Number.isFinite(parsed) ? parsed : 0
  }

  asMoneyInput(value: Object, fallback: string): string {
    const numberValue = this.asNumber(value)
    return numberValue === 0 ? fallback : numberValue.toString()
  }

  asNumber(value: Object): number {
    if (value === undefined || value === null) {
      return 0
    }
    const parsed = Number(value.toString())
    return Number.isFinite(parsed) ? parsed : 0
  }

  asString(value: Object, fallback: string = ''): string {
    if (value === undefined || value === null) {
      return fallback
    }
    return value.toString()
  }

  shortTime(value: string): string {
    if (value.length >= 16) {
      return value.substring(0, 16).replace('T', ' ')
    }
    return value
  }

  friendlyError(err: Object): string {
    if (err instanceof ApiError) {
      if (err.status === 401 || err.status === 403) {
        this.isAuthed = false
        this.api.setToken('')
        this.clearSessionOnly()
      }
      return err.message
    }
    if (err instanceof Error) {
      return err.message
    }
    return '服务暂时不可用，请稍后再试。'
  }

  toast(text: string): void {
    promptAction.showToast({ message: text, duration: 2200 })
    this.message = text
  }

  async store(): Promise<preferences.Preferences> {
    const context = getContext(this) as common.UIAbilityContext
    return preferences.getPreferences(context, 'money_wise_user')
  }

  async saveSession(token: string, nickname: string): Promise<void> {
    const store = await this.store()
    await store.put('token', token)
    await store.put('nickname', nickname)
    await store.flush()
  }

  async clearSessionOnly(): Promise<void> {
    const store = await this.store()
    await store.delete('token')
    await store.flush()
    this.api.setToken('')
  }
}

@Component
struct PageShell {
  @BuilderParam content: () => void

  build() {
    Scroll() {
      Column({ space: 18 }) {
        this.content()
        Blank().height(90)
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
struct AppCard {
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
    .backgroundColor('rgba(255,255,255,0.88)')
    .borderRadius(24)
    .border({ width: 1, color: '#E7ECF5' })
  }
}
