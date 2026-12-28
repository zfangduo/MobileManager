# PhoneGuard iOS 实现大纲（V1.1）

依据：
- `PhoneGuard-原型-v1.1-优化版.html`：功能与交互来源
- `PhoneGuard-设计稿-v1.1-优化版.html`：视觉与布局来源
- 《原型与设计稿优化说明 V1.1》：本次需要落地的优化项

技术栈：UIKit 纯代码 + SnapKit（CocoaPods），iOS 27，深色模式固定，无 Storyboard（仅保留 LaunchScreen）。

---

## 一、原型功能梳理

| 模块 | 功能点 |
|---|---|
| 健康（首页） | 日期问候；综合健康评分环（86，良好 · 较上周 +2，电池/存储/处理器分项）；三格指标（电池健康、可清理容量、CPU 负载）；3 条健康建议（相册可释放 → 清理、电池循环 → 电池页、CPU 温度正常 → 监控页）；铃铛提示 |
| 电池 | 电量仪表与使用状态；4 格数据：预估循环 312 次、电池容量 84% 良好、温度 33.6°C、充电功率 —；24 小时电量曲线；「完整充电历史」Premium 锁；充满提醒 / 低电量预警开关 |
| 清理 | 初始态（可释放容量、开始智能扫描、免费额度、为什么安全）→ 扫描中（进度、分类逐项完成）→ 结果（总可释放、4 个分类、查看按钮、额度）→ 选择页 → 完成页（已释放、继续清理其他分类） |
| 选择页 | 覆盖层、无 Tab；标题「已选 N 项 · 本组 24 项 / 共 68 项」；「留 ★」建议保留标记；智能推荐；全选可删 / 取消全选；删除已选（N）· 释放 X；额度不足弹付费墙，订阅后自动完成删除；0 项不可删 |
| 监控 | CPU 使用率实时曲线（60 秒）；热状态 chip；内存 / 磁盘占用条；性能压力测试 Premium 锁；设备信息 |
| 我的 | 用户卡与方案 chip；升级横幅（订阅后变为会员信息）；菜单：每周健康报告、电池历史记录（锁 / 已解锁）、订阅管理、隐私与安全、关于；重置演示 |
| 付费墙 | 关闭按钮；权益列表；年 ¥45（3 天试用）/ 月 ¥12 / 终身 ¥88；按方案切换按钮文案与条款；触发原因（清理超额 / 某个 Premium 功能 / 主动升级）；恢复购买；下滑关闭 |
| 免费额度 | 每日 20 项，跨天重置；订阅后无限 |

## 二、设计规范落地（`Core/Theme/Theme.swift`）

- 颜色：背景 #0B0E15 系列、卡片 / 二级卡片 / 面板 / 分隔线；薄荷 #00E5A0、青、绿、琥珀、红、紫、粉、金；文字 t1 #F2F5FA、t2 #8B96A9、**t3 #7C879B（V1.1 提亮）**。
- 渐变：薄荷→青蓝（主按钮 / 评分环）、金色（Premium）、电池 / 内存 / 磁盘进度条。
- 字阶：Large Title 28/700、Data 44/800 等按标注尺寸实现。
- 圆角：R12 小控件 / R20 卡片 / R24 评分卡。
- 点击区域：所有可点控件 ≥ 44pt（`ExpandedHitButton`、`PGToggle` 等）。
- 半透明着色卡片使用 `composited(over:)` 预先混合，避免渐变出现色带。

## 三、V1.1 优化项落实情况

| 优化项 | 实现位置 |
|---|---|
| Tab 正确高亮 | `PGTabBar`：选中态彩色图标 + 薄荷色文字，未选中为灰度图标 |
| 健康建议 3 条 | `HomeViewController` |
| 电池第 4 格「充电功率 —」、温度 33.6°C | `BatteryViewController` + `DemoData` |
| 选择页无 Tab、贴底工具栏避开 Home 指示条 | `CleanSelectViewController` 全屏覆盖呈现，底栏使用安全区 |
| 「已选 N 项 · 本组 24 项 / 共 68 项」 | `CleanCategory.groupCount` / `total` |
| 释放量 = 分类容量 ÷ 分类总数（12 项 ≈ 282 MB） | `CleanCategory.perItemMB`，选择页按钮与完成页共用 |
| 「全选可删」跳过 ★ 保留项，再点取消全选 | `CleanSelectViewController.toggleSelectAll` |
| 付费墙关闭按钮、恢复购买可点、显示触发原因 | `PaywallViewController` + `PaywallReason` |
| 订阅后按方案显示年度 / 月度 / 终身 | `SubscriptionPlan.memberName` / `memberDetail`，`MeViewController` |
| 锁定标记变「已解锁」 | `PremiumLockCard.setUnlocked`、`MenuRow` |
| 已清理分类显示「已清理 · ✓ 完成」，完成页「继续清理其他分类」 | `CategoryRow.apply(.cleared)`、`CleanViewController.renderSuccess` |
| 删除 0 项不进入完成页 | 删除按钮 0 项禁用 + `deleteSelected` 守卫 |
| 视频分类 22 项 | `CleanCategory.video` |
| 补齐初始态、扫描中、我的页 | `CleanViewController` 四个阶段、`MeViewController` |
| iPhone Duo 适配 | 见第五节 |

## 四、文件结构

```
MobileManager/
├── App/
│   ├── AppDelegate.swift              开启电池监测
│   └── SceneDelegate.swift            纯代码创建窗口；回到前台刷新每日额度
├── Core/
│   ├── Theme/Theme.swift              颜色 / 渐变 / 字体 / 尺寸常量、UIColor(hex:)
│   ├── Layout/LayoutEnvironment.swift LayoutMode（compact/expanded/book/tent）判定、铰链状态观察
│   └── Utils/
│       ├── Formatters.swift           容量（十进制，数字与单位不断行）、日期、时长格式化
│       └── Haptics.swift              触感反馈
├── Models/
│   ├── AppState.swift                 订阅方案、每日额度、扫描 / 清理状态、提醒开关（UserDefaults 持久化）
│   ├── CleanCategory.swift            4 个清理分类：数量、容量、文案、扫描区间、建议保留规则
│   ├── SubscriptionPlan.swift         年 / 月 / 终身：价格、角标、按钮文案、条款、会员显示
│   └── DemoData.swift                 演示数据（评分、电池健康、循环、温度、24h 曲线）
├── Services/
│   ├── SystemMetricsService.swift     真实 CPU / 内存 / 磁盘 / 热状态 / 电量 / 设备信息
│   ├── PurchaseService.swift          PurchaseServicing 协议 + 模拟购买实现
│   └── ThumbnailFactory.swift         选择页演示缩略图（风景 / 截图 / 模糊）生成与缓存
├── UI/
│   ├── Base/AdaptivePageViewController.swift  Tab 页基类：页头 + 观看区 + 操作区，按形态排布
│   └── Components/
│       ├── Primitives.swift           GradientView、CardView、IconTile、ListCardView 等
│       ├── Controls.swift             PrimaryButton、GhostButton、PillButton、ChipView、PGToggle
│       ├── Gauges.swift               评分环、电池仪表、面积曲线、进度条
│       ├── Rows.swift                 页头、指标卡、建议行、分类行、菜单行、Premium 锁卡
│       └── Toast.swift                轻提示（书本形态居右半屏）
└── Features/
    ├── Root/   RootViewController（Tab 容器、折痕带、付费墙路由）、PGTabBar、AppRouter
    ├── Home/   HomeViewController
    ├── Battery/BatteryViewController
    ├── Clean/  CleanViewController（初始/扫描/结果/完成）、CleanSelectViewController、PhotoCell
    ├── Monitor/MonitorViewController
    ├── Me/     MeViewController
    └── Paywall/PaywallViewController（含 PlanOptionView）
```

路由约定：页面通过 `AppRouter.shared` 切换 Tab 或打开付费墙；`requirePremium(feature:from:)` 统一拦截 Premium 功能。状态变化通过 `AppState.didChange` / `LayoutEnvironment.didChange` 通知刷新。

## 五、iPhone Duo 适配

| 形态 | 判定 | 布局 |
|---|---|---|
| compact（外屏 / 普通 iPhone） | 宽度 compact | 单栏滚动；内容在安全区内；Tab 在底部 |
| expanded（内屏展开） | 水平 regular 或宽度 ≥ 560pt | 页头通栏，下方左右两栏（观看区 / 操作区，各自保持内容高度）；选择页 4 列网格 + 侧栏；付费墙为居中卡片 |
| book（书本半折，竖直折痕） | 铰链半开且宽 > 高 | 两栏以屏幕中线为界，中间 68pt 折痕带不放控件；Tab 栏只在右半屏；选择页导航与网格在左半屏、摘要与删除在右半屏；付费墙只在右半屏 |
| tent（帐篷半折，水平折痕） | 铰链半开且高 ≥ 宽 | 上半屏页头 + 观看区、下半屏操作区，各自滚动，不跨折痕；选择页网格在上、操作在下；付费墙高度限制在下半屏 |

- 铰链：iOS 27.1 起通过 `UIHingeInteraction` 获取半开状态（`#available` 判断）；其余情况按尺寸与 size class 判定，不绑定固定分辨率。
- 外屏右侧系统状态区属于安全区，所有贴边面板（付费墙、选择页）的内容和关闭按钮都避开该区域。

## 六、真实数据与演示数据

| 类别 | 来源 |
|---|---|
| CPU 使用率 | 真实：`host_statistics` 增量计算，监控页每 0.9 秒采样 |
| 内存 / 磁盘 | 真实：`host_statistics64`、卷容量 |
| 热状态、电量、机型、系统版本、核数、运行内存、分辨率 | 真实：`ProcessInfo` / `UIDevice` / `UIScreen`（模拟器电量回退为 68%） |
| 健康评分、电池健康 84%、循环 312 次、温度 33.6°C、24h 曲线 | 演示数据：iOS 无公开 API |
| 相册分类与照片 | 演示数据：生成缩略图，不读取真实相册 |
| 订阅 / 恢复购买 | 模拟：`SimulatedPurchaseService`，接入 StoreKit 时替换 `PurchaseServicing` 实现即可 |

## 七、调试与验收

- 我的 › ⚙️：重置演示数据；DEBUG 下可切换「布局预览」强制指定形态。
- DEBUG 启动参数（便于逐页截图）：
  - `-pgTab home|battery|clean|monitor|me`
  - `-pgMode compact|expanded|book|tent`
  - `-pgPresent result|success|select|paywall`
- 已验收：Duo 外屏 5 个 Tab + 结果 / 选择 / 付费墙 / 完成页；展开 / 书本 / 帐篷三种形态下的首页、各 Tab、结果、选择页、付费墙（使用 iPad mini 模拟器配合 `-pgMode`，因模拟器无法用命令行折叠 Duo）。

## 八、已知差异 / 后续

- 「大体积视频」分类文案为「超 100 MB」，但按 470 MB ÷ 22 项折算每项约 21 MB，原型数据本身不一致，实现沿用原型数值。
- 已清理分类只保存在内存中，重启 App 后恢复为待清理（与原型一致）。
- 接入真实相册（Photos 框架 + 相似度分析）与 StoreKit 2 是上线前的主要工作。
