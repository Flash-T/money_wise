import promptAction from '@ohos.promptAction';
import preferences from '@ohos.data.preferences';
import common from '@ohos.app.ability.common';
import picker from '@ohos.file.picker';
import { ApiClient, ApiError } from '../common/ApiClient';
import { APP_NAME } from '../common/AppConfig';

class BillRow {
  id: number = 0
  title: string = ''
  time: string = ''
  amount: string = ''
  categoryName: string = ''
  tag: string = ''
  tone: string = '#18B981'
  icon: Resource = $r('app.media.mw_bubble_tea')

  constructor(id: number, title: string, time: string, amount: string, categoryName: string, tag: string, tone: string, icon: Resource) {
    this.id = id
    this.title = title
    this.time = time
    this.amount = amount
    this.categoryName = categoryName
    this.tag = tag
    this.tone = tone
    this.icon = icon
  }
}

class ParsedBillRow {
  id: number = 0
  merchant: string = ''
  amountValue: number = 0
  amount: string = ''
  categoryName: string = ''
  icon: Resource = $r('app.media.mw_bubble_tea')

  constructor(id: number, merchant: string, amountValue: number, amount: string, categoryName: string, icon: Resource) {
    this.id = id
    this.merchant = merchant
    this.amountValue = amountValue
    this.amount = amount
    this.categoryName = categoryName
    this.icon = icon
  }
}

class RiskRow {
  name: string = ''
  amount: string = ''
  hint: string = ''
  color: string = '#10B981'
  icon: Resource = $r('app.media.mw_bubble_tea')

  constructor(name: string, amount: string, hint: string, color: string, icon: Resource) {
    this.name = name
    this.amount = amount
    this.hint = hint
    this.color = color
    this.icon = icon
  }
}

class CategoryShareRow {
  name: string = ''
  amount: string = ''
  percent: string = ''
  color: string = '#4F8DFF'
  icon: Resource = $r('app.media.mw_bubble_tea')

  constructor(name: string, amount: string, percent: string, color: string, icon: Resource) {
    this.name = name
    this.amount = amount
    this.percent = percent
    this.color = color
    this.icon = icon
  }
}

class WishlistRow {
  id: number = 0
  itemName: string = ''
  amount: string = ''
  decision: string = ''
  reason: string = ''
  status: string = ''

  constructor(id: number, itemName: string, amount: string, decision: string, reason: string, status: string) {
    this.id = id
    this.itemName = itemName
    this.amount = amount
    this.decision = decision
    this.reason = reason
    this.status = status
  }

  statusText(): string {
    if (this.status === 'BOUGHT') return '已购买'
    if (this.status === 'GIVEN_UP') return '已放弃'
    return '冷静中'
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

class BillPayload {
  amount: number = 0
  type: string = 'EXPENSE'
  categoryName: string = ''
  merchant: string = ''
  remark: string = ''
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
  @State billMode: string = 'IMPORT'
  @State adviceMode: string = 'REPORT'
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
  @State lifeStage: string = '刚工作'
  @State controlLevel: string = '正常控制'
  @State profileStep: number = 1

  @State monthlyExpense: string = '¥0.00'
  @State freeBudgetLeft: string = '¥0.00'
  @State dailySuggestion: string = '¥0.00'
  @State todayAdvice: string = '记录几笔消费后，我会帮你判断今天还能花多少。'
  @State savingProgress: string = '¥0.00'
  @State risks: RiskRow[] = []
  @State bills: BillRow[] = []
  @State categoryShares: CategoryShareRow[] = []

  @State quickText: string = '今天吃饭 28，奶茶 14，地铁 4'
  @State previewText: string = '输入一句话后，可先预览识别结果。'
  @State importNote: string = '支持微信、支付宝、文件、截图和粘贴文本导入。'
  @State selectedQuickType: string = '支出'
  @State selectedCategory: string = '餐饮'
  @State parsedQuickBills: ParsedBillRow[] = []

  @State reportTitle: string = '消费体检报告'
  @State reportSummary: string = '本月还没有足够记录，先记几笔账试试。'
  @State reportAdvice: string = '暂无建议'

  @State itemName: string = '蓝牙耳机'
  @State itemAmount: string = '499'
  @State decision: string = '等待判断'
  @State decisionReason: string = '输入想买的东西，让 AI 帮你判断。'
  @State wishlistNote: string = '还没有加入冷静清单的物品。'
  @State wishlistItems: WishlistRow[] = []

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
      body.lifeStage = this.lifeStage === '学生' ? 'STUDENT' : this.lifeStage === '自由职业' ? 'FREELANCER' : 'NEW_WORKER'
      body.controlLevel = this.controlLevel === '严格省钱' ? 'STRICT' : this.controlLevel === '只想了解情况' ? 'LOOSE' : 'NORMAL'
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
      const parsed = JSON.parse(raw) as Object
      this.bills = this.parseBills(parsed)
      this.categoryShares = this.parseCategoryShares(parsed)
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
      this.parsedQuickBills = this.parseParsedBillRequests(JSON.parse(raw) as Object)
      this.previewText = this.parsedQuickBills.length === 0 ? '暂未识别到账单，可以换一种说法。' : `AI 已识别为 ${this.parsedQuickBills.length} 笔账单`
    } catch (err) {
      this.previewText = this.friendlyError(err)
      this.parsedQuickBills = []
    }
  }

  async saveQuickText(): Promise<void> {
    if (this.quickText.trim().length === 0) {
      this.toast('先写一句消费记录。')
      return
    }
    this.loading = true
    try {
      if (this.parsedQuickBills.length > 0) {
        for (let i = 0; i < this.parsedQuickBills.length; i++) {
          const item = this.parsedQuickBills[i]
          const body = new BillPayload()
          body.amount = item.amountValue
          body.type = 'EXPENSE'
          body.categoryName = item.categoryName
          body.merchant = item.merchant
          body.remark = this.quickText
          await this.api.post('/bills', body)
        }
      } else {
        const body = new TextPayload()
        body.text = this.quickText
        body.source = 'TEXT'
        await this.api.post('/import/wechat', body)
      }
      this.toast('账单已保存。')
      this.previewText = '已保存，继续输入下一笔也可以。'
      this.parsedQuickBills = []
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

  removeParsedQuickBill(id: number): void {
    const result: ParsedBillRow[] = []
    for (let i = 0; i < this.parsedQuickBills.length; i++) {
      const row = this.parsedQuickBills[i]
      if (row.id !== id) {
        result.push(row)
      }
    }
    this.parsedQuickBills = result
    this.previewText = result.length === 0 ? '已清空识别结果，可继续补充一句话。' : `AI 已识别为 ${result.length} 笔账单`
  }

  async importDemo(source: string): Promise<void> {
    this.quickText = source === 'ALIPAY' ? '支付宝账单 午餐 28 打车 36 咖啡 18' : '微信账单 奶茶 14 外卖 42 地铁 4'
    this.importNote = source === 'SCREENSHOT' ? '截图识别会提取交易文本后进入同一套账单分析流程。' : '已读取示例账单，可直接预览或保存。'
    this.billMode = 'QUICK'
    await this.previewQuickText()
  }

  async selectBillFile(): Promise<void> {
    this.loading = true
    try {
      const documentPicker = new picker.DocumentViewPicker()
      const uris = await documentPicker.select()
      if (uris.length === 0) {
        this.toast('未选择账单文件。')
        return
      }
      const fileUri = uris[0]
      const raw = await this.api.uploadFile('/import/file?source=FILE', fileUri, this.fileName(fileUri, 'bill.csv'), 'text/plain')
      const result = JSON.parse(raw) as Record<string, Object>
      this.importNote = `文件导入成功，已识别 ${this.asString(result['totalCount'], '0')} 笔账单。`
      await this.loadDashboard()
      await this.loadBills()
      await this.loadReport()
      this.billMode = 'QUICK'
      this.toast('账单文件已导入。')
    } catch (err) {
      this.toast(this.friendlyError(err))
    } finally {
      this.loading = false
    }
  }

  async selectScreenshot(): Promise<void> {
    this.loading = true
    try {
      const photoPicker = new picker.PhotoViewPicker()
      const options = new picker.PhotoSelectOptions()
      options.MIMEType = picker.PhotoViewMIMETypes.IMAGE_TYPE
      options.maxSelectNumber = 1
      const result = await photoPicker.select(options)
      if (result.photoUris.length === 0) {
        this.toast('未选择截图。')
        return
      }
      const fileUri = result.photoUris[0]
      const raw = await this.api.uploadFile('/import/screenshot', fileUri, this.fileName(fileUri, 'screenshot.png'), 'image/png')
      const parsed = JSON.parse(raw) as Record<string, Object>
      const importResult = parsed['importResult'] as Record<string, Object>
      this.importNote = `截图识别完成，已导入 ${this.asString(importResult['totalCount'], '0')} 笔交易。`
      await this.loadDashboard()
      await this.loadBills()
      await this.loadReport()
      this.billMode = 'QUICK'
      this.toast('截图账单已导入。')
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
      body.categoryName = '数码配件'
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
      this.wishlistItems = this.parseWishlist(rows)
      if (rows.length === 0) {
        this.wishlistNote = '还没有加入冷静清单的物品。'
        return
      }
      const first = rows[0]
      this.wishlistNote = `${this.asString(first['itemName'], '想买的东西')} 已在冷静清单，建议：${this.decisionText(this.asString(first['decision'], 'DELAY'))}`
    } catch (err) {
      this.wishlistNote = '冷静清单暂时无法加载。'
      this.wishlistItems = []
    }
  }

  async deleteWishlistItem(id: number): Promise<void> {
    try {
      await this.api.delete(`/wishlist/${id}`)
      this.toast('已移出冷静清单。')
      await this.loadWishlist()
    } catch (err) {
      this.toast(this.friendlyError(err))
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
        .backgroundColor('#F8FAFF')
        this.BottomNav()
      }
    }
    .width('100%')
    .height('100%')
  }

  @Builder
  SplashPage() {
    Column({ space: 16 }) {
      Text(`${APP_NAME}✦`)
        .fontSize(44)
        .fontWeight(FontWeight.Bold)
        .fontColor('#101A33')
      Image($r('app.media.mw_ai_robot'))
        .width(112)
        .height(112)
      Text('正在整理你的消费建议')
        .fontSize(16)
        .fontColor('#73809A')
    }
    .justifyContent(FlexAlign.Center)
    .width('100%')
    .height('100%')
    .backgroundColor('#F8FAFF')
  }

  @Builder
  AuthPage() {
    Scroll() {
      Column({ space: 18 }) {
        Row() {
          Column({ space: 8 }) {
            Text(`${APP_NAME}✦`)
              .fontSize(40)
              .fontWeight(FontWeight.Bold)
              .fontColor('#101A33')
            Text('AI 消费决策助手')
              .fontSize(18)
              .fontColor('#71809B')
          }
          .alignItems(HorizontalAlign.Start)
          Blank()
          this.SoftIcon('🔔', '#EEF4FF', '#376BFF')
        }
        .width('100%')
        .margin({ top: 40 })

        GlassCard() {
          Row({ space: 18 }) {
            Image($r('app.media.mw_ai_robot'))
              .width(86)
              .height(86)
            Column({ space: 8 }) {
              Text('先了解你，AI 才能更懂你')
                .fontSize(22)
                .fontWeight(FontWeight.Bold)
                .fontColor('#101A33')
              Text('登录后同步你的预算、账单、报告和冷静清单。')
                .fontSize(15)
                .fontColor('#73809A')
                .lineHeight(22)
            }
            .layoutWeight(1)
            .alignItems(HorizontalAlign.Start)
          }
        }

        GlassCard() {
          Text('登录 / 注册')
            .fontSize(20)
            .fontWeight(FontWeight.Bold)
            .fontColor('#101A33')
            .width('100%')
          this.Field('用户名', this.username, (value: string) => {
            this.username = value
          }, false)
          this.Field('密码', this.password, (value: string) => {
            this.password = value
          }, true)
          this.Field('昵称（注册时使用）', this.nickname, (value: string) => {
            this.nickname = value
          }, false)
          Row({ space: 12 }) {
            Button(this.loading ? '登录中' : '登录')
              .layoutWeight(1)
              .height(52)
              .borderRadius(24)
              .backgroundColor('#376BFF')
              .onClick(() => {
                this.login(false)
              })
            Button(this.loading ? '请稍候' : '注册并登录')
              .layoutWeight(1)
              .height(52)
              .fontColor('#376BFF')
              .borderRadius(24)
              .backgroundColor('#EEF4FF')
              .onClick(() => {
                this.login(true)
              })
          }
        }
        this.Info(this.message)
      }
      .padding({ left: 22, right: 22, bottom: 38 })
      .width('100%')
    }
    .backgroundColor('#F8FAFF')
  }

  @Builder
  HomePage() {
    PageShell() {
      this.TopBrand(APP_NAME, 'AI 消费决策助手')
      Row() {
        Text('👋  早上好，今天也要理性消费哦')
          .fontSize(18)
          .fontColor('#18233D')
          .fontWeight(FontWeight.Medium)
        Blank()
        Text('›')
          .fontSize(32)
          .fontColor('#73809A')
      }
      .width('100%')

      this.BudgetHero()
      this.AiSuggestionCard()
      this.RiskSection()
      this.RecentBills(false)
    }
  }

  @Builder
  BudgetHero() {
    Column({ space: 16 }) {
      Row() {
        Text('本月可自由支配  ⓘ')
          .fontSize(18)
          .fontColor('#6D7892')
        Blank()
        Button('预算管理  ›')
          .height(38)
          .fontSize(14)
          .fontColor('#101A33')
          .backgroundColor('rgba(255,255,255,0.72)')
          .borderRadius(20)
          .onClick(() => {
            this.activeTab = 3
          })
      }
      .width('100%')
      Text(this.freeBudgetLeft)
        .fontSize(48)
        .fontWeight(FontWeight.Bold)
        .fontColor('#101A33')
        .width('100%')
      Row() {
        this.Metric('本月已支出', this.monthlyExpense, '#101A33')
        Divider().vertical(true).height(56).color('#DAE3F1')
        this.Metric('本月剩余预算', this.freeBudgetLeft, '#28C59B')
      }
      .padding({ top: 12, bottom: 8 })
      .width('100%')
      Row() {
        this.SoftIcon('▣', '#EEF4FF', '#376BFF')
        Text('建议今日不超过')
          .fontSize(17)
          .fontColor('#101A33')
          .margin({ left: 10 })
        Blank()
        Text(this.dailySuggestion)
          .fontSize(22)
          .fontWeight(FontWeight.Bold)
          .fontColor('#376BFF')
        Text('›')
          .fontSize(26)
          .fontColor('#73809A')
          .margin({ left: 8 })
      }
      .padding(14)
      .width('100%')
      .backgroundColor('rgba(255,255,255,0.76)')
      .borderRadius(26)
    }
    .padding(22)
    .width('100%')
    .backgroundColor('#E9FBFF')
    .border({ width: 1, color: '#BCEBFF' })
    .borderRadius(30)
  }

  @Builder
  AiSuggestionCard() {
    Row({ space: 16 }) {
      Image($r('app.media.mw_ai_robot'))
        .width(82)
        .height(82)
      Column({ space: 8 }) {
        Text('✦ AI 今日建议')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor('#376BFF')
        Text(this.todayAdvice)
          .fontSize(21)
          .fontWeight(FontWeight.Medium)
          .lineHeight(31)
          .fontColor('#101A33')
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)
      Text('›')
        .fontSize(32)
        .fontColor('#376BFF')
    }
    .padding(20)
    .width('100%')
    .backgroundColor('rgba(255,255,255,0.92)')
    .border({ width: 1, color: '#DDE7FF' })
    .borderRadius(28)
  }

  @Builder
  RiskSection() {
    GlassCard() {
      Row() {
        Text('高风险支出 ⓘ')
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .fontColor('#101A33')
        Blank()
        Text(`本月累计 ${this.monthlyExpense}`)
          .fontSize(15)
          .fontColor('#F97316')
      }
      .width('100%')
      if (this.risks.length === 0) {
        Row({ space: 14 }) {
          this.RiskChip('奶茶', '¥0', '保存账单后显示', '#28C59B', $r('app.media.mw_bubble_tea'))
          this.RiskChip('外卖', '¥0', '保存账单后显示', '#28C59B', $r('app.media.mw_scooter'))
          this.RiskChip('交通', '¥0', '保存账单后显示', '#28C59B', $r('app.media.mw_transit'))
        }
      } else {
        Row({ space: 14 }) {
          ForEach(this.risks.slice(0, 3), (item: RiskRow) => {
            this.RiskChip(item.name, item.amount, item.hint, item.color, item.icon)
          })
        }
      }
    }
  }

  @Builder
  BillsPage() {
    PageShell() {
      if (this.billMode === 'QUICK') {
        this.BackHeader('快速记一笔', '一句话也能完成记账', true)
        this.QuickRecordCard()
        this.RecentBills(true)
      } else {
        this.BackHeader('导入账单', '快速同步你的日常消费', false)
        Row({ space: 14 }) {
          this.ImportCard('微信账单', '导入文件 / 对账单\n历史流水', '#E9FFF2', '#25B86A', $r('app.media.mw_scooter'), () => {
            this.importDemo('WECHAT')
          })
          this.ImportCard('支付宝账单', '导入文件 / 对账单\n历史流水', '#EDF5FF', '#376BFF', $r('app.media.mw_transit'), () => {
            this.importDemo('ALIPAY')
          })
        }
        Text('导入方式')
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .fontColor('#101A33')
          .width('100%')
        GlassCard() {
          this.MenuRow($r('app.media.mw_trophy'), '文件导入', '支持 Excel、CSV 等账单文件', () => {
            this.selectBillFile()
          })
          this.Separator()
          this.MenuRow($r('app.media.mw_transit'), '截图识别', '智能识别截图中的交易记录', () => {
            this.selectScreenshot()
          })
          this.Separator()
          this.MenuRow($r('app.media.mw_bubble_tea'), '粘贴文本', '复制账单内容，自动识别导入', () => {
            this.previewQuickText()
          })
        }
        GlassCard() {
          Row({ space: 14 }) {
            Image($r('app.media.mw_ai_robot'))
              .width(62)
              .height(62)
            Column({ space: 6 }) {
              Text('操作提示  ✦')
                .fontSize(18)
                .fontWeight(FontWeight.Bold)
                .fontColor('#101A33')
              Text('导出账单，上传文件或截图，AI 会自动分析并分类入账。')
                .fontSize(15)
                .lineHeight(22)
                .fontColor('#73809A')
            }
            .layoutWeight(1)
            .alignItems(HorizontalAlign.Start)
          }
        }
        this.RecentBills(true)
        Button('☁  开始导入')
          .height(64)
          .fontSize(22)
          .borderRadius(28)
          .backgroundColor('#376BFF')
          .onClick(() => {
            this.billMode = 'QUICK'
          })
      }
    }
  }

  @Builder
  QuickRecordCard() {
    GlassCard() {
      Row() {
        Column({ space: 4 }) {
          Text('快速记一笔')
            .fontSize(22)
            .fontWeight(FontWeight.Bold)
            .fontColor('#101A33')
          Text('一句话也能完成记账')
            .fontSize(15)
            .fontColor('#73809A')
        }
        .alignItems(HorizontalAlign.Start)
        Blank()
        Text('记账历史')
          .fontSize(14)
          .fontColor('#101A33')
      }
      .width('100%')
      Column({ space: 12 }) {
        Text('✦ AI 智能识别')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor('#376BFF')
          .width('100%')
        TextArea({ text: this.quickText, placeholder: '今天吃饭 28，奶茶 14，地铁 4' })
          .height(120)
          .fontSize(20)
          .backgroundColor('rgba(255,255,255,0.82)')
          .border({ width: 1, color: '#B9D6FF' })
          .borderRadius(24)
          .onChange((value: string) => {
            this.quickText = value
          })
        Text(this.previewText)
          .fontSize(14)
          .fontColor(this.parsedQuickBills.length > 0 ? '#376BFF' : '#73809A')
          .width('100%')
        this.ParsedQuickBillsPanel()
      }
      .padding(18)
      .backgroundColor('#EAF7FF')
      .border({ width: 1, color: '#B9D6FF' })
      .borderRadius(28)

      Text(this.importNote)
        .fontSize(14)
        .fontColor('#73809A')
        .width('100%')

      Text('快捷录入')
        .fontSize(20)
        .fontWeight(FontWeight.Bold)
        .fontColor('#101A33')
        .width('100%')
      Row({ space: 12 }) {
        this.TypePill('支出', '#F8A13D')
        this.TypePill('收入', '#36C77A')
        this.TypePill('转账', '#4F86F7')
        this.TypePill('退款', '#8B6EF6')
      }
      Text('选择分类（可选）')
        .fontSize(20)
        .fontWeight(FontWeight.Bold)
        .fontColor('#101A33')
        .width('100%')
      Row({ space: 10 }) {
        this.CategoryPill('餐饮')
        this.CategoryPill('交通')
        this.CategoryPill('购物')
        this.CategoryPill('娱乐')
      }
      Row({ space: 12 }) {
        Button('预览识别')
          .layoutWeight(1)
          .height(50)
          .borderRadius(24)
          .fontColor('#376BFF')
          .backgroundColor('#EEF4FF')
          .onClick(() => {
            this.previewQuickText()
          })
        Button(this.loading ? '保存中' : '保存账单')
          .layoutWeight(1)
          .height(50)
          .borderRadius(24)
          .backgroundColor('#376BFF')
          .onClick(() => {
            this.saveQuickText()
          })
      }
    }
  }

  @Builder
  ParsedQuickBillsPanel() {
    if (this.parsedQuickBills.length > 0) {
      Column({ space: 10 }) {
        Text(`AI 已识别为 ${this.parsedQuickBills.length} 笔账单`)
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor('#376BFF')
          .width('100%')
        ForEach(this.parsedQuickBills, (item: ParsedBillRow) => {
          Row({ space: 12 }) {
            Image(item.icon)
              .width(44)
              .height(44)
            Column({ space: 4 }) {
              Text(item.merchant)
                .fontSize(17)
                .fontWeight(FontWeight.Bold)
                .fontColor('#101A33')
              Text(item.categoryName)
                .fontSize(13)
                .fontColor('#8A96AC')
            }
            .layoutWeight(1)
            .alignItems(HorizontalAlign.Start)
            Text(item.amount)
              .fontSize(17)
              .fontWeight(FontWeight.Bold)
              .fontColor('#101A33')
            Button('×')
              .width(34)
              .height(34)
              .fontSize(18)
              .fontColor('#8A96AC')
              .backgroundColor('#F4F7FC')
              .borderRadius(17)
              .onClick(() => {
                this.removeParsedQuickBill(item.id)
              })
          }
          .padding({ left: 10, right: 10, top: 10, bottom: 10 })
          .backgroundColor('rgba(255,255,255,0.86)')
          .border({ width: 1, color: '#E3E9F4' })
          .borderRadius(18)
        })
        Row() {
          Text('+ 继续添加一笔')
            .fontSize(15)
            .fontColor('#6B7DA5')
        }
        .height(42)
        .justifyContent(FlexAlign.Center)
        .border({ width: 1, color: '#C8D8F5', style: BorderStyle.Dashed })
        .borderRadius(18)
        .onClick(() => {
          this.quickText = `${this.quickText}，`
        })
      }
      .width('100%')
    }
  }

  @Builder
  AdvicePage() {
    PageShell() {
      if (this.adviceMode === 'PURCHASE') {
        this.BackHeader('这笔钱该花吗？', '买之前，先让 AI 帮你判断一下', false)
        this.PurchaseDecisionCard()
      } else {
        this.BackHeader('消费体检报告', 'AI 为你总结这个月的花钱情况', false)
        this.ReportSummaryCard()
        Row({ space: 14 }) {
          this.DonutCard()
          this.ProblemCard()
        }
        this.AiReportList()
        this.BestWorstCards()
        this.PurchaseEntryCard()
      }
    }
  }

  @Builder
  ReportSummaryCard() {
    Row({ space: 18 }) {
      Column({ space: 22 }) {
        Row() {
          this.ReportMetric('本月收入 ⓘ', this.moneyText(this.monthlyIncome), '#101A33')
          Divider().vertical(true).height(70).color('#DAE3F1')
          this.ReportMetric('本月支出', this.monthlyExpense, '#101A33')
        }
        Row() {
          this.ReportMetric('本月结余', this.freeBudgetLeft, '#28C59B')
          Divider().vertical(true).height(70).color('#DAE3F1')
          this.ReportMetric('存钱目标完成率', this.savingRate(), '#376BFF')
        }
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)
      Stack() {
        Circle()
          .width(130)
          .height(130)
          .fill('#EAF1FF')
        Circle()
          .width(110)
          .height(110)
          .fill('#FFFFFF')
        Column({ space: 4 }) {
          Image($r('app.media.mw_trophy'))
            .width(42)
            .height(42)
          Text('存钱目标')
            .fontSize(13)
            .fontColor('#73809A')
          Text(this.moneyText(this.savingTarget))
            .fontSize(16)
            .fontWeight(FontWeight.Bold)
            .fontColor('#101A33')
        }
      }
      .width(140)
      .height(140)
    }
    .padding(22)
    .width('100%')
    .backgroundColor('#E9FBFF')
    .border({ width: 1, color: '#BCEBFF' })
    .borderRadius(30)
  }

  @Builder
  DonutCard() {
    GlassCard() {
      Text('分类支出占比 ⓘ')
        .fontSize(19)
        .fontWeight(FontWeight.Bold)
        .fontColor('#101A33')
        .width('100%')
      Stack() {
        Circle().width(122).height(122).fill(this.categoryShares.length > 0 ? this.categoryShares[0].color : '#4F8DFF')
        Circle().width(98).height(98).fill(this.categoryShares.length > 1 ? this.categoryShares[1].color : '#43D68A')
        Circle().width(74).height(74).fill('#FFFFFF')
        Column({ space: 2 }) {
          Text('总支出')
            .fontSize(12)
            .fontColor('#73809A')
          Text(this.monthlyExpense)
            .fontSize(17)
            .fontWeight(FontWeight.Bold)
            .fontColor('#101A33')
        }
      }
      .height(132)
      if (this.categoryShares.length === 0) {
        this.Legend('餐饮', '记几笔后显示', '#4F8DFF')
        this.Legend('交通', '记几笔后显示', '#43D68A')
        this.Legend('购物', '记几笔后显示', '#FFD166')
      } else {
        ForEach(this.categoryShares.slice(0, 4), (item: CategoryShareRow) => {
          this.CategoryShareLegend(item)
        })
      }
    }
  }

  @Builder
  ProblemCard() {
    Column({ space: 12 }) {
      Text('!  本月最大问题')
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .fontColor('#F97316')
        .width('100%')
      Image(this.topCategoryIcon())
        .width(82)
        .height(82)
      Text(this.topCategoryProblem())
        .fontSize(19)
        .fontWeight(FontWeight.Bold)
        .fontColor('#101A33')
        .textAlign(TextAlign.Center)
      Text(this.topCategoryHint())
        .fontSize(14)
        .fontColor('#F97316')
        .padding({ left: 14, right: 14, top: 6, bottom: 6 })
        .backgroundColor('#FFF0E6')
        .borderRadius(16)
    }
    .padding(18)
    .layoutWeight(1)
    .backgroundColor('#FFF9F2')
    .border({ width: 1, color: '#FFD7B5' })
    .borderRadius(28)
  }

  @Builder
  AiReportList() {
    GlassCard() {
      Row({ space: 14 }) {
        Image($r('app.media.mw_ai_robot'))
          .width(72)
          .height(72)
        Column({ space: 10 }) {
          Text('✦ AI 建议')
            .fontSize(18)
            .fontWeight(FontWeight.Bold)
            .fontColor('#376BFF')
          this.AdviceLine($r('app.media.mw_scooter'), '控制外卖预算', '建议每周不超过 ¥80，优先自己带饭或堂食')
          this.AdviceLine($r('app.media.mw_bubble_tea'), '奶茶减少到每周 2 次', '控制频次更划算')
          this.AdviceLine($r('app.media.mw_trophy'), '留出更多存钱空间', this.reportAdvice)
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)
      }
    }
  }

  @Builder
  BestWorstCards() {
    Row({ space: 14 }) {
      this.ReportBillHighlightCard('👍  最值得花的一笔', this.bestBill(), '#18B981', '#F4FFFA', '#BDEDD8', '合理支出，长期受益')
      this.ReportBillHighlightCard('👎  最不建议花的一笔', this.worstBill(), '#F97316', '#FFF9F4', '#FFD7B5', '冲动消费，建议复盘')
    }
    .width('100%')
  }

  @Builder
  ReportBillHighlightCard(title: string, item: BillRow, color: string, bg: string, border: string, emptyHint: string) {
    Column({ space: 12 }) {
      Text(title)
        .fontSize(17)
        .fontWeight(FontWeight.Bold)
        .fontColor(color)
        .width('100%')
      if (item.id === 0) {
        Column({ space: 8 }) {
          Image($r('app.media.mw_ai_robot'))
            .width(64)
            .height(64)
          Text('暂无账单')
            .fontSize(16)
            .fontWeight(FontWeight.Bold)
            .fontColor('#101A33')
          Text('多记几笔后自动分析')
            .fontSize(12)
            .fontColor('#73809A')
        }
        .width('100%')
        .alignItems(HorizontalAlign.Center)
      } else {
        Row({ space: 12 }) {
          Image(item.icon)
            .width(66)
            .height(66)
          Column({ space: 5 }) {
            Text(item.title)
              .fontSize(17)
              .fontWeight(FontWeight.Bold)
              .fontColor('#101A33')
              .maxLines(1)
            Text(item.categoryName)
              .fontSize(13)
              .fontColor('#73809A')
            Text(item.tag.length > 0 ? item.tag : emptyHint)
              .fontSize(12)
              .fontColor(color)
              .padding({ left: 10, right: 10, top: 5, bottom: 5 })
              .backgroundColor(color === '#18B981' ? '#EAFBF3' : '#FFF3E8')
              .borderRadius(14)
          }
          .layoutWeight(1)
          .alignItems(HorizontalAlign.Start)
          Column({ space: 4 }) {
            Text(item.amount)
              .fontSize(17)
              .fontWeight(FontWeight.Bold)
              .fontColor('#101A33')
            Text(item.time)
              .fontSize(12)
              .fontColor('#8A96AC')
          }
          .alignItems(HorizontalAlign.End)
        }
      }
    }
    .layoutWeight(1)
    .padding(16)
    .backgroundColor(bg)
    .border({ width: 1, color: border })
    .borderRadius(24)
  }

  @Builder
  PurchaseEntryCard() {
    GlassCard() {
      Row({ space: 16 }) {
        Image($r('app.media.mw_earbuds'))
          .width(76)
          .height(76)
        Column({ space: 8 }) {
          Text('这笔钱该花吗？')
            .fontSize(22)
            .fontWeight(FontWeight.Bold)
            .fontColor('#101A33')
          Text('买之前，先让 AI 帮你判断一下')
            .fontSize(15)
            .fontColor('#73809A')
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)
        Button('去判断')
          .height(42)
          .fontSize(15)
          .borderRadius(20)
          .backgroundColor('#376BFF')
          .onClick(() => {
            this.adviceMode = 'PURCHASE'
          })
      }
    }
  }

  @Builder
  PurchaseDecisionCard() {
    Column({ space: 18 }) {
      Text('这笔钱该花吗？✦')
        .fontSize(30)
        .fontWeight(FontWeight.Bold)
        .fontColor('#101A33')
        .width('100%')
      Text('买之前，先让 AI 帮你判断一下')
        .fontSize(16)
        .fontColor('#73809A')
        .width('100%')
      GlassCard() {
        Row({ space: 18 }) {
          Image($r('app.media.mw_earbuds'))
            .width(104)
            .height(104)
          Column({ space: 8 }) {
            Row({ space: 8 }) {
              TextInput({ text: this.itemName, placeholder: '想买什么' })
                .height(46)
                .fontSize(20)
                .layoutWeight(1)
                .backgroundColor('rgba(255,255,255,0)')
                .onChange((value: string) => {
                  this.itemName = value
                })
              Text('数码配件')
                .fontSize(13)
                .fontColor('#73809A')
                .padding({ left: 10, right: 10, top: 6, bottom: 6 })
                .backgroundColor('#F2F5FA')
                .borderRadius(15)
            }
            TextInput({ text: this.itemAmount, placeholder: '金额' })
              .type(InputType.Number)
              .height(54)
              .fontSize(34)
              .fontWeight(FontWeight.Bold)
              .backgroundColor('rgba(255,255,255,0)')
              .onChange((value: string) => {
                this.itemAmount = value
              })
          }
          .layoutWeight(1)
          .alignItems(HorizontalAlign.Start)
        }
        this.PurchaseFacts()
      }
      Column({ space: 18 }) {
        Row() {
          Image($r('app.media.mw_ai_robot'))
            .width(76)
            .height(76)
          Text('AI 综合判断  ⓘ')
            .fontSize(20)
            .fontWeight(FontWeight.Bold)
            .fontColor('#376BFF')
            .margin({ left: 10 })
          Blank()
          Text(this.decision)
            .fontSize(20)
            .fontWeight(FontWeight.Bold)
            .fontColor(this.decision === '可以考虑' ? '#18B981' : '#EF4444')
            .padding({ left: 14, right: 14, top: 8, bottom: 8 })
            .backgroundColor(this.decision === '可以考虑' ? '#EAFBF3' : '#FFF0EE')
            .borderRadius(20)
        }
        .width('100%')
        Text(this.decisionReason)
          .fontSize(23)
          .fontWeight(FontWeight.Bold)
          .lineHeight(34)
          .fontColor('#101A33')
          .width('100%')
        Text('判断置信度：  ▬ ▬ ▬ ▬ ▬  高')
          .fontSize(16)
          .fontColor('#28C59B')
          .width('100%')
        Column({ space: 4 }) {
          Text('AI 替代建议')
            .fontSize(18)
            .fontWeight(FontWeight.Bold)
            .fontColor('#376BFF')
            .width('100%')
          this.AdviceLine($r('app.media.mw_trophy'), '等下月发工资后再买', '缓一缓，不影响使用体验')
          this.AdviceLine($r('app.media.mw_scooter'), '可考虑二手', '性价比更高，能满足使用需求')
          this.AdviceLine($r('app.media.mw_bubble_tea'), '本月减少外卖后再购买', '优化后可腾出预算')
        }
        .padding(16)
        .backgroundColor('rgba(255,255,255,0.86)')
        .borderRadius(24)
      }
      .padding(22)
      .backgroundColor('#E9FBFF')
      .border({ width: 1, color: '#BCEBFF' })
      .borderRadius(30)
      Button('加入冷静清单\n放一放，再想想')
        .height(74)
        .fontSize(21)
        .borderRadius(28)
        .backgroundColor('#376BFF')
        .onClick(() => {
          this.decidePurchase(true)
        })
      Button('继续咨询 AI')
        .height(58)
        .fontSize(18)
        .fontColor('#101A33')
        .borderRadius(26)
        .backgroundColor('#FFFFFF')
        .onClick(() => {
          this.decidePurchase(false)
        })
      this.WishlistPanel()
    }
    .width('100%')
  }

  @Builder
  WishlistPanel() {
    GlassCard() {
      Row() {
        Column({ space: 4 }) {
          Text('冷静清单')
            .fontSize(22)
            .fontWeight(FontWeight.Bold)
            .fontColor('#101A33')
          Text('放一放，再想想，避免冲动消费')
            .fontSize(14)
            .fontColor('#73809A')
        }
        .alignItems(HorizontalAlign.Start)
        Blank()
        Text(`${this.wishlistItems.length} 件`)
          .fontSize(15)
          .fontColor('#376BFF')
          .padding({ left: 12, right: 12, top: 7, bottom: 7 })
          .backgroundColor('#EEF4FF')
          .borderRadius(16)
      }
      .width('100%')
      if (this.wishlistItems.length === 0) {
        this.Info(this.wishlistNote)
      } else {
        ForEach(this.wishlistItems, (item: WishlistRow) => {
          Row({ space: 12 }) {
            Image($r('app.media.mw_earbuds'))
              .width(54)
              .height(54)
            Column({ space: 5 }) {
              Row() {
                Text(item.itemName)
                  .fontSize(18)
                  .fontWeight(FontWeight.Bold)
                  .fontColor('#101A33')
                Blank()
                Text(item.amount)
                  .fontSize(17)
                  .fontWeight(FontWeight.Bold)
                  .fontColor('#101A33')
              }
              .width('100%')
              Text(`${item.decision} · ${item.statusText()}`)
                .fontSize(13)
                .fontColor(item.decision === '可以考虑' ? '#18B981' : '#F97316')
              Text(item.reason)
                .fontSize(13)
                .lineHeight(18)
                .fontColor('#73809A')
                .maxLines(2)
            }
            .layoutWeight(1)
            .alignItems(HorizontalAlign.Start)
            Button('移出')
              .height(34)
              .fontSize(13)
              .fontColor('#EF4444')
              .backgroundColor('#FFF0F0')
              .borderRadius(16)
              .onClick(() => {
                this.deleteWishlistItem(item.id)
              })
          }
          .padding(12)
          .backgroundColor('#F8FAFF')
          .border({ width: 1, color: '#E3E9F4' })
          .borderRadius(18)
        })
      }
    }
  }

  @Builder
  MinePage() {
    PageShell() {
      this.BackHeader('财务画像', '先了解你，AI 才能更懂你', false)
      this.ProfileStepProgress()
      if (this.profileStep === 1) {
        this.ProfileFinanceStep()
      } else if (this.profileStep === 2) {
        this.ProfileLifestyleStep()
      } else {
        this.ProfileReviewStep()
      }
      this.ProfileStepActions()
      Button('退出登录')
        .height(48)
        .fontColor('#EF4444')
        .backgroundColor('#FFF0F0')
        .borderRadius(22)
        .onClick(() => {
          this.logout()
        })
    }
  }

  @Builder
  ProfileStepProgress() {
    Row() {
      Column() {
        Row()
          .width(this.profileStep === 1 ? '34%' : this.profileStep === 2 ? '67%' : '100%')
          .height(8)
          .backgroundColor('#376BFF')
          .borderRadius(4)
      }
      .layoutWeight(1)
      .height(8)
      .backgroundColor('#E8EDF9')
      .borderRadius(4)
      Text(`${this.profileStep}/3`)
        .fontSize(22)
        .fontColor('#73809A')
        .margin({ left: 16 })
    }
    .width('100%')
  }

  @Builder
  ProfileFinanceStep() {
    this.ProfileTile('月收入', '税后收入（可自由支配部分）', this.monthlyIncome, $r('app.media.mw_trophy'), (value: string) => {
      this.monthlyIncome = value
    })
    this.ProfileTile('固定支出', '房租、交通、保险等必要支出', this.fixedExpense, $r('app.media.mw_scooter'), (value: string) => {
      this.fixedExpense = value
    })
    this.ProfileTile('存钱目标', '每月希望存下多少钱', this.savingTarget, $r('app.media.mw_trophy'), (value: string) => {
      this.savingTarget = value
    })
    this.ProfileTile('负债情况', '信用卡、花呗、借款等', this.debtAmount, $r('app.media.mw_transit'), (value: string) => {
      this.debtAmount = value
    })
  }

  @Builder
  ProfileLifestyleStep() {
    GlassCard() {
      Row() {
        this.SoftIcon('●', '#EEF4FF', '#376BFF')
        Column({ space: 4 }) {
          Text('生活阶段')
            .fontSize(22)
            .fontWeight(FontWeight.Bold)
            .fontColor('#101A33')
          Text('你的当前生活状态')
            .fontSize(15)
            .fontColor('#73809A')
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)
      }
      this.Segmented(['学生', '刚工作', '自由职业'], this.lifeStage, (value: string) => {
        this.lifeStage = value
      })
    }
    GlassCard() {
      Row() {
        this.SoftIcon('◆', '#FFF2E7', '#F8A13D')
        Column({ space: 4 }) {
          Text('消费控制强度')
            .fontSize(22)
            .fontWeight(FontWeight.Bold)
            .fontColor('#101A33')
          Text('你希望如何管理消费')
            .fontSize(15)
            .fontColor('#73809A')
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)
      }
      this.Segmented(['严格省钱', '正常控制', '只想了解情况'], this.controlLevel, (value: string) => {
        this.controlLevel = value
      })
    }
    GlassCard() {
      Row({ space: 14 }) {
        Image($r('app.media.mw_ai_robot'))
          .width(76)
          .height(76)
        Column({ space: 8 }) {
          Text('✦ AI 会根据这些信息')
            .fontSize(19)
            .fontWeight(FontWeight.Bold)
            .fontColor('#376BFF')
          Text('判断哪些钱该花、哪些钱不该花，并为你提供更精准的消费建议。')
            .fontSize(17)
            .lineHeight(26)
            .fontColor('#101A33')
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)
      }
    }
  }

  @Builder
  ProfileReviewStep() {
    GlassCard() {
      Row({ space: 14 }) {
        Image($r('app.media.mw_ai_robot'))
          .width(86)
          .height(86)
        Column({ space: 8 }) {
          Text('画像已准备好')
            .fontSize(22)
            .fontWeight(FontWeight.Bold)
            .fontColor('#101A33')
          Text('保存后，首页预算、消费报告和购买决策都会按你的画像刷新。')
            .fontSize(16)
            .lineHeight(24)
            .fontColor('#73809A')
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)
      }
    }
    GlassCard() {
      this.ProfileSummaryRow('月收入', this.moneyText(this.monthlyIncome))
      this.Separator()
      this.ProfileSummaryRow('固定支出', this.moneyText(this.fixedExpense))
      this.Separator()
      this.ProfileSummaryRow('存钱目标', this.moneyText(this.savingTarget))
      this.Separator()
      this.ProfileSummaryRow('消费控制', this.controlLevel)
    }
  }

  @Builder
  ProfileSummaryRow(title: string, value: string) {
    Row() {
      Text(title)
        .fontSize(16)
        .fontColor('#73809A')
      Blank()
      Text(value)
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .fontColor('#101A33')
    }
    .height(42)
    .width('100%')
  }

  @Builder
  ProfileStepActions() {
    Row({ space: 12 }) {
      if (this.profileStep > 1) {
        Button('上一步')
          .layoutWeight(1)
          .height(56)
          .fontSize(18)
          .fontColor('#376BFF')
          .backgroundColor('#EEF4FF')
          .borderRadius(24)
          .onClick(() => {
            this.profileStep = Math.max(1, this.profileStep - 1)
          })
      }
      Button(this.profileStep < 3 ? '下一步' : this.loading ? '保存中' : '保存画像')
        .layoutWeight(1)
        .height(56)
        .fontSize(20)
        .fontColor('#FFFFFF')
        .backgroundColor('#376BFF')
        .borderRadius(24)
        .onClick(() => {
          if (this.profileStep < 3) {
            this.profileStep = Math.min(3, this.profileStep + 1)
          } else {
            this.saveProfile()
          }
        })
    }
    .width('100%')
  }

  @Builder
  TopBrand(title: string, subtitle: string) {
    Row() {
      Column({ space: 4 }) {
        Text(`${title}✦`)
          .fontSize(34)
          .fontWeight(FontWeight.Bold)
          .fontColor('#101A33')
        Text(subtitle)
          .fontSize(17)
          .fontColor('#73809A')
      }
      .alignItems(HorizontalAlign.Start)
      Blank()
      this.SoftIcon('🔔', '#FFFFFF', '#101A33')
    }
    .width('100%')
  }

  @Builder
  BackHeader(title: string, subtitle: string, showHistory: boolean) {
    Row() {
      Text('‹')
        .fontSize(42)
        .fontColor('#101A33')
        .onClick(() => {
          if (this.activeTab === 1 && this.billMode === 'QUICK') {
            this.billMode = 'IMPORT'
          } else if (this.activeTab === 2 && this.adviceMode === 'PURCHASE') {
            this.adviceMode = 'REPORT'
          } else {
            this.activeTab = 0
          }
        })
      Column({ space: 3 }) {
        Text(`${title}✦`)
          .fontSize(32)
          .fontWeight(FontWeight.Bold)
          .fontColor('#101A33')
        Text(subtitle)
          .fontSize(16)
          .fontColor('#73809A')
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)
      if (showHistory) {
        this.SoftIcon('◷', '#FFFFFF', '#101A33')
      } else {
        this.SoftIcon('🔔', '#FFFFFF', '#101A33')
      }
    }
    .width('100%')
  }

  @Builder
  ImportCard(title: string, subtitle: string, bg: string, color: string, icon: Resource, action: () => void) {
    Column({ space: 16 }) {
      Image(icon)
        .width(78)
        .height(78)
      Text(title)
        .fontSize(22)
        .fontWeight(FontWeight.Bold)
        .fontColor(color)
        .width('100%')
      Text(subtitle)
        .fontSize(16)
        .lineHeight(25)
        .fontColor('#526079')
        .width('100%')
      Row() {
        Blank()
        Text('›')
          .fontSize(32)
          .fontColor(color)
          .width(52)
          .height(52)
          .textAlign(TextAlign.Center)
          .backgroundColor('#FFFFFF')
          .borderRadius(26)
      }
    }
    .alignItems(HorizontalAlign.Start)
    .layoutWeight(1)
    .height(210)
    .padding(20)
    .backgroundColor(bg)
    .border({ width: 1, color: '#CFE2FF' })
    .borderRadius(28)
    .onClick(action)
  }

  @Builder
  MenuRow(icon: Resource, title: string, subtitle: string, action: () => void) {
    Row({ space: 14 }) {
      Image(icon)
        .width(56)
        .height(56)
      Column({ space: 4 }) {
        Text(title)
          .fontSize(19)
          .fontWeight(FontWeight.Bold)
          .fontColor('#101A33')
        Text(subtitle)
          .fontSize(14)
          .fontColor('#73809A')
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)
      Text('›')
        .fontSize(30)
        .fontColor('#8A96AC')
    }
    .width('100%')
    .onClick(action)
  }

  @Builder
  ProfileTile(title: string, subtitle: string, value: string, icon: Resource, change: (value: string) => void) {
    GlassCard() {
      Row({ space: 14 }) {
        Image(icon)
          .width(62)
          .height(62)
        Column({ space: 4 }) {
          Text(title)
            .fontSize(22)
            .fontWeight(FontWeight.Bold)
            .fontColor('#101A33')
          Text(subtitle)
            .fontSize(15)
            .fontColor('#73809A')
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)
        TextInput({ text: value, placeholder: '¥ 0.00' })
          .type(InputType.Number)
          .width(130)
          .height(48)
          .fontSize(22)
          .fontColor('#73809A')
          .textAlign(TextAlign.End)
          .backgroundColor('rgba(255,255,255,0)')
          .onChange(change)
        Text('›')
          .fontSize(28)
          .fontColor('#8A96AC')
      }
    }
  }

  @Builder
  Segmented(options: string[], selected: string, change: (value: string) => void) {
    Row({ space: 0 }) {
      ForEach(options, (item: string) => {
        Text(item)
          .fontSize(15)
          .fontColor(selected === item ? '#376BFF' : '#526079')
          .fontWeight(selected === item ? FontWeight.Bold : FontWeight.Regular)
          .height(44)
          .padding({ left: 14, right: 14 })
          .textAlign(TextAlign.Center)
          .backgroundColor(selected === item ? '#EEF4FF' : 'rgba(255,255,255,0)')
          .border({ width: selected === item ? 1 : 0, color: '#AFC4FF' })
          .borderRadius(16)
          .onClick(() => {
            change(item)
          })
      })
    }
    .padding(4)
    .backgroundColor('#F7F9FD')
    .border({ width: 1, color: '#E3E9F4' })
    .borderRadius(20)
  }

  @Builder
  TypePill(label: string, color: string) {
    Row({ space: 8 }) {
      Text(label === '支出' ? '↓' : label === '收入' ? '↑' : label === '转账' ? '↔' : '↺')
        .fontSize(17)
        .fontWeight(FontWeight.Bold)
        .fontColor('#FFFFFF')
        .width(32)
        .height(32)
        .textAlign(TextAlign.Center)
        .backgroundColor(color)
        .borderRadius(16)
      Text(label)
        .fontSize(17)
        .fontWeight(FontWeight.Bold)
        .fontColor('#101A33')
    }
    .padding({ left: 12, right: 12, top: 10, bottom: 10 })
    .backgroundColor(this.selectedQuickType === label ? '#EEF4FF' : '#FFFFFF')
    .border({ width: 1, color: this.selectedQuickType === label ? '#AFC4FF' : '#E3E9F4' })
    .borderRadius(18)
    .onClick(() => {
      this.selectedQuickType = label
    })
  }

  @Builder
  CategoryPill(label: string) {
    Text(label)
      .fontSize(16)
      .fontWeight(this.selectedCategory === label ? FontWeight.Bold : FontWeight.Regular)
      .fontColor(this.selectedCategory === label ? '#376BFF' : '#526079')
      .height(46)
      .padding({ left: 16, right: 16 })
      .textAlign(TextAlign.Center)
      .backgroundColor(this.selectedCategory === label ? '#EEF4FF' : '#FFFFFF')
      .border({ width: 1, color: this.selectedCategory === label ? '#AFC4FF' : '#E3E9F4' })
      .borderRadius(18)
      .onClick(() => {
        this.selectedCategory = label
      })
  }

  @Builder
  PurchaseFacts() {
    Row() {
      this.Fact('是否刚需', '非刚需', '#43C86A')
      this.Fact('计划用途', '日常娱乐', '#8B6EF6')
      this.Fact('购买时间', '本周内', '#4F86F7')
      this.Fact('本月剩余预算', this.freeBudgetLeft, '#28C59B')
    }
    .padding({ top: 18 })
    .width('100%')
  }

  @Builder
  Fact(title: string, value: string, color: string) {
    Column({ space: 4 }) {
      Text(title)
        .fontSize(12)
        .fontColor('#73809A')
      Text(value)
        .fontSize(15)
        .fontWeight(FontWeight.Bold)
        .fontColor('#101A33')
    }
    .layoutWeight(1)
    .alignItems(HorizontalAlign.Center)
  }

  @Builder
  RiskChip(name: string, amount: string, hint: string, color: string, icon: Resource) {
    Column({ space: 8 }) {
      Row({ space: 8 }) {
        Image(icon)
          .width(44)
          .height(44)
        Column({ space: 2 }) {
          Text(name)
            .fontSize(16)
            .fontWeight(FontWeight.Bold)
            .fontColor('#101A33')
          Text(amount)
            .fontSize(14)
            .fontColor('#526079')
        }
        .alignItems(HorizontalAlign.Start)
      }
      .width('100%')
      Row()
        .width('76%')
        .height(8)
        .backgroundColor(color)
        .borderRadius(4)
      Text(hint)
        .fontSize(12)
        .fontColor(color)
    }
    .padding(12)
    .layoutWeight(1)
    .height(118)
    .backgroundColor('#F8FAFF')
    .borderRadius(18)
  }

  @Builder
  AdviceLine(icon: Resource, title: string, subtitle: string) {
    Row({ space: 12 }) {
      Image(icon)
        .width(46)
        .height(46)
      Column({ space: 3 }) {
        Text(title)
          .fontSize(17)
          .fontWeight(FontWeight.Bold)
          .fontColor('#101A33')
        Text(subtitle)
          .fontSize(13)
          .fontColor('#73809A')
          .lineHeight(18)
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)
      Text('›')
        .fontSize(26)
        .fontColor('#376BFF')
    }
    .padding(12)
    .backgroundColor('#FFFFFF')
    .border({ width: 1, color: '#E3E9F4' })
    .borderRadius(18)
  }

  @Builder
  ReportMetric(title: string, value: string, color: string) {
    Column({ space: 8 }) {
      Text(title)
        .fontSize(15)
        .fontColor('#526079')
      Text(value)
        .fontSize(25)
        .fontWeight(FontWeight.Bold)
        .fontColor(color)
    }
    .layoutWeight(1)
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  Legend(name: string, percent: string, color: string) {
    Row({ space: 8 }) {
      Circle().width(10).height(10).fill(color)
      Text(name)
        .fontSize(14)
        .fontColor('#101A33')
      Blank()
      Text(percent)
        .fontSize(14)
        .fontColor('#73809A')
    }
    .width('100%')
  }

  @Builder
  CategoryShareLegend(item: CategoryShareRow) {
    Row({ space: 10 }) {
      Image(item.icon)
        .width(30)
        .height(30)
      Column({ space: 4 }) {
        Row() {
          Text(item.name)
            .fontSize(14)
            .fontColor('#101A33')
          Blank()
          Text(item.amount)
            .fontSize(13)
            .fontColor('#101A33')
        }
        .width('100%')
        Row() {
          Row()
            .width(item.percent)
            .height(6)
            .backgroundColor(item.color)
            .borderRadius(3)
        }
        .height(6)
        .width('100%')
        .backgroundColor('#EEF2F8')
        .borderRadius(3)
      }
      .layoutWeight(1)
      Text(item.percent)
        .fontSize(13)
        .fontColor('#73809A')
    }
    .width('100%')
  }

  @Builder
  RecentBills(canDelete: boolean) {
    GlassCard() {
      Row() {
        Text(canDelete ? '最近导入' : '最近账单')
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .fontColor('#101A33')
        Blank()
        Text(canDelete ? '全部记录 ›' : '全部账单 ›')
          .fontSize(15)
          .fontColor('#526079')
      }
      .width('100%')
      if (this.bills.length === 0) {
        this.Info('还没有账单。去“账单”页输入一句话，先记一笔试试。')
      } else {
        ForEach(this.bills, (item: BillRow) => {
          Row({ space: 12 }) {
            Image(item.icon)
              .width(48)
              .height(48)
            Column({ space: 4 }) {
              Text(item.title)
                .fontSize(17)
                .fontWeight(FontWeight.Bold)
                .fontColor('#101A33')
              Text(item.time)
                .fontSize(13)
                .fontColor('#8A96AC')
            }
            .layoutWeight(1)
            .alignItems(HorizontalAlign.Start)
            Column({ space: 5 }) {
              Text(item.amount)
                .fontSize(17)
                .fontWeight(FontWeight.Bold)
                .fontColor('#101A33')
              Text(item.tag)
                .fontSize(13)
                .fontColor(item.tone)
                .padding({ left: 10, right: 10, top: 5, bottom: 5 })
                .backgroundColor(item.tone === '#EF4444' ? '#FFF0F0' : item.tone === '#F97316' ? '#FFF3E8' : '#EAFBF3')
                .borderRadius(14)
            }
            .alignItems(HorizontalAlign.End)
            if (canDelete) {
              Button('删')
                .height(32)
                .width(42)
                .backgroundColor('#FFF0F0')
                .fontColor('#EF4444')
                .onClick(() => {
                  this.deleteBill(item.id)
                })
            }
          }
          .height(68)
          this.Separator()
        })
      }
    }
  }

  @Builder
  Field(placeholder: string, value: string, change: (value: string) => void, secret: boolean) {
    TextInput({ text: value, placeholder: placeholder })
      .type(secret ? InputType.Password : InputType.Normal)
      .height(50)
      .fontSize(16)
      .backgroundColor('#F8FAFF')
      .borderRadius(16)
      .onChange(change)
  }

  @Builder
  SoftIcon(symbol: string, bg: string, color: string) {
    Text(symbol)
      .fontSize(20)
      .fontColor(color)
      .fontWeight(FontWeight.Bold)
      .width(50)
      .height(50)
      .textAlign(TextAlign.Center)
      .backgroundColor(bg)
      .border({ width: 1, color: '#E3E9F4' })
      .borderRadius(18)
  }

  @Builder
  Separator() {
    Divider()
      .color('#E3E9F4')
      .height(1)
      .margin({ left: 8, right: 8 })
  }

  @Builder
  Metric(title: string, value: string, color: string) {
    Column({ space: 6 }) {
      Text(title)
        .fontSize(14)
        .fontColor('#73809A')
      Text(value)
        .fontSize(21)
        .fontWeight(FontWeight.Bold)
        .fontColor(color)
    }
    .layoutWeight(1)
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  Info(text: string) {
    Text(text)
      .fontSize(15)
      .lineHeight(23)
      .fontColor('#73809A')
      .padding(14)
      .width('100%')
      .backgroundColor('#F8FAFF')
      .borderRadius(18)
  }

  @Builder
  BottomNav() {
    Row() {
      this.NavButton(0, '首页', '⌂')
      this.NavButton(1, '账单', '☰')
      this.NavButton(2, 'AI建议', '✦')
      this.NavButton(3, '我的', '●')
    }
    .height(76)
    .margin({ left: 18, right: 18, bottom: 16 })
    .padding({ left: 8, right: 8 })
    .backgroundColor('rgba(255,255,255,0.96)')
    .border({ width: 1, color: '#E3E9F4' })
    .borderRadius(28)
  }

  @Builder
  NavButton(index: number, label: string, icon: string) {
    Column({ space: 3 }) {
      Text(icon)
        .fontSize(22)
        .fontWeight(FontWeight.Bold)
        .fontColor(this.activeTab === index ? '#376BFF' : '#AEB8CA')
      Text(label)
        .fontSize(12)
        .fontWeight(this.activeTab === index ? FontWeight.Bold : FontWeight.Regular)
        .fontColor(this.activeTab === index ? '#376BFF' : '#8A96AC')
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

  parseBills(value: Object): BillRow[] {
    const array = value as Array<Record<string, Object>>
    const result: BillRow[] = []
    for (let i = 0; i < array.length; i++) {
      const row = array[i]
      const judgement = this.asString(row['aiJudgement'], 'OK_SPEND')
      const merchant = this.asString(row['merchant'], '账单')
      const categoryName = this.asString(row['categoryName'], '其他')
      result.push(new BillRow(
        this.asNumber(row['id']),
        merchant,
        this.shortTime(this.asString(row['consumeTime'], '')),
        this.money(row['amount']),
        categoryName,
        this.judgementText(judgement),
        this.judgementColor(judgement),
        this.iconFor(categoryName.length > 0 ? categoryName : merchant)
      ))
    }
    return result
  }

  parseRisks(value: Object): RiskRow[] {
    const array = value as Array<Record<string, Object>>
    const result: RiskRow[] = []
    for (let i = 0; i < array.length; i++) {
      const row = array[i]
      const name = this.asString(row['categoryName'], '其他')
      result.push(new RiskRow(
        name,
        this.money(row['amount']),
        `本月 ${this.asString(row['count'], '0')} 笔`,
        i < 2 ? '#F97316' : '#28C59B',
        this.iconFor(name)
      ))
    }
    return result
  }

  parseCategoryShares(value: Object): CategoryShareRow[] {
    const array = value as Array<Record<string, Object>>
    const totals = new Map<string, number>()
    let total = 0
    for (let i = 0; i < array.length; i++) {
      const row = array[i]
      if (this.asString(row['type'], 'EXPENSE') !== 'EXPENSE') {
        continue
      }
      const name = this.asString(row['categoryName'], this.asString(row['merchant'], '其他'))
      const amount = this.asNumber(row['amount'])
      total += amount
      totals.set(name, (totals.get(name) ?? 0) + amount)
    }
    const result: CategoryShareRow[] = []
    const colors: string[] = ['#4F8DFF', '#43D68A', '#FFD166', '#9B7CF6', '#AEB8CA']
    const entries: Array<Array<Object>> = []
    totals.forEach((amount: number, name: string) => {
      entries.push([name, amount])
    })
    entries.sort((left: Array<Object>, right: Array<Object>) => {
      return (right[1] as number) - (left[1] as number)
    })
    for (let i = 0; i < entries.length && i < 5; i++) {
      const name = entries[i][0] as string
      const amount = entries[i][1] as number
      const percent = total <= 0 ? 0 : Math.max(4, Math.round(amount / total * 100))
      result.push(new CategoryShareRow(name, this.money(amount), `${percent}%`, colors[i], this.iconFor(name)))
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

  parseParsedBillRequests(value: Object): ParsedBillRow[] {
    const array = value as Array<Record<string, Object>>
    const result: ParsedBillRow[] = []
    for (let i = 0; i < array.length; i++) {
      const row = array[i]
      const merchant = this.asString(row['merchant'], '账单')
      const categoryName = this.asString(row['categoryName'], '其他')
      const amount = this.asNumber(row['amount'])
      result.push(new ParsedBillRow(
        i + 1,
        merchant,
        amount,
        this.money(amount),
        categoryName,
        this.iconFor(categoryName.length > 0 ? categoryName : merchant)
      ))
    }
    return result
  }

  parseWishlist(value: Object): WishlistRow[] {
    const array = value as Array<Record<string, Object>>
    const result: WishlistRow[] = []
    for (let i = 0; i < array.length; i++) {
      const row = array[i]
      result.push(new WishlistRow(
        this.asNumber(row['id']),
        this.asString(row['itemName'], '想买的东西'),
        this.money(row['amount']),
        this.decisionText(this.asString(row['decision'], 'DELAY')),
        this.asString(row['reason'], '建议再冷静一下。'),
        this.asString(row['status'], 'WAITING')
      ))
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
    if (value === 'MUST_SPEND') return '合理'
    if (value === 'SPEND_LESS') return '建议少花'
    if (value === 'NOT_RECOMMENDED') return '不建议花'
    if (value === 'DELAY') return '建议延后'
    return '合理'
  }

  judgementColor(value: string): string {
    if (value === 'SPEND_LESS' || value === 'DELAY') return '#F97316'
    if (value === 'NOT_RECOMMENDED') return '#EF4444'
    return '#18B981'
  }

  decisionText(value: string): string {
    if (value === 'NOT_RECOMMENDED') return '不建议花'
    if (value === 'DELAY') return '建议延后'
    if (value === 'SPEND_LESS') return '建议谨慎'
    return '可以考虑'
  }

  topCategoryProblem(): string {
    if (this.categoryShares.length === 0) {
      return '还没有明显高风险分类'
    }
    const top = this.categoryShares[0]
    return `${top.name}支出偏高`
  }

  topCategoryHint(): string {
    if (this.categoryShares.length === 0) {
      return '先记几笔再分析'
    }
    return `${this.categoryShares[0].percent} · 建议重点关注`
  }

  topCategoryIcon(): Resource {
    if (this.categoryShares.length === 0) {
      return $r('app.media.mw_ai_robot')
    }
    return this.categoryShares[0].icon
  }

  bestBill(): BillRow {
    for (let i = 0; i < this.bills.length; i++) {
      const item = this.bills[i]
      if (item.tone === '#18B981') {
        return item
      }
    }
    if (this.bills.length > 0) {
      return this.bills[this.bills.length - 1]
    }
    return new BillRow(0, '', '', '', '', '', '#18B981', $r('app.media.mw_ai_robot'))
  }

  worstBill(): BillRow {
    for (let i = 0; i < this.bills.length; i++) {
      const item = this.bills[i]
      if (item.tone === '#EF4444') {
        return item
      }
    }
    for (let i = 0; i < this.bills.length; i++) {
      const item = this.bills[i]
      if (item.tone === '#F97316') {
        return item
      }
    }
    if (this.bills.length > 0) {
      return this.bills[0]
    }
    return new BillRow(0, '', '', '', '', '', '#F97316', $r('app.media.mw_ai_robot'))
  }

  iconFor(value: string): Resource {
    if (value.indexOf('奶') >= 0 || value.indexOf('茶') >= 0 || value.indexOf('餐') >= 0 || value.indexOf('饭') >= 0) {
      return $r('app.media.mw_bubble_tea')
    }
    if (value.indexOf('外卖') >= 0 || value.indexOf('打车') >= 0) {
      return $r('app.media.mw_scooter')
    }
    if (value.indexOf('地铁') >= 0 || value.indexOf('交通') >= 0) {
      return $r('app.media.mw_transit')
    }
    if (value.indexOf('耳机') >= 0 || value.indexOf('数码') >= 0) {
      return $r('app.media.mw_earbuds')
    }
    return $r('app.media.mw_trophy')
  }

  savingRate(): string {
    const target = this.num(this.savingTarget)
    const left = this.asNumberText(this.freeBudgetLeft)
    if (target <= 0) {
      return '0%'
    }
    return `${Math.min(100, Math.max(0, Math.round(left / target * 100)))}%`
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

  asNumberText(value: string): number {
    const parsed = Number(value.replace('¥', '').replace(',', ''))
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

  fileName(uri: string, fallback: string): string {
    const clean = uri.split('?')[0]
    const index = clean.lastIndexOf('/')
    if (index >= 0 && index < clean.length - 1) {
      return clean.substring(index + 1)
    }
    return fallback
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
        Blank().height(96)
      }
      .padding({ left: 18, right: 18, top: 26 })
      .width('100%')
    }
    .scrollBar(BarState.Off)
    .width('100%')
    .height('100%')
  }
}

@Component
struct GlassCard {
  @BuilderParam content: () => void

  build() {
    Column({ space: 14 }) {
      this.content()
    }
    .padding(18)
    .width('100%')
    .backgroundColor('rgba(255,255,255,0.92)')
    .border({ width: 1, color: '#E3E9F4' })
    .borderRadius(28)
  }
}
