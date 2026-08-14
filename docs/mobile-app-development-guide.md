# Eidolux（DrumNext）移动端 App 开发指南

> 文档状态：V1 开发基线  
> 编写日期：2026-08-13  
> UI 参考：[UI.jpg](UI.jpg)  
> API 契约：[mobile-app-api.md](mobile-app-api.md)

## 1. 文档目的

本文档定义 Eidolux 移动端 App 的产品边界、信息架构、Flutter 技术架构、目录结构、视觉规范、API 接入方式、Linux 调试方法、测试策略和分阶段开发计划。开发人员可以按本文档直接拆分任务并实施 V1。

本文档中的关键决策如下：

1. V1 只实现当前 API 已支持的设备连接、曲库、播放练习、鼓面布局和投影设置。
2. 参考图提供视觉语言和页面层级参考，不代表所有图中功能都已得到后端支持。
3. 代码采用 UI/Data 两个必选层、按需 Domain 层的 MVVM 架构；Repository 是客户端状态的唯一事实来源。
4. 状态更新采用单向数据流：View 发送意图，ViewModel 调用 Repository，Repository 更新状态，View 重新渲染。
5. Linux 是日常主调试平台，以 `390 × 844` 逻辑像素作为基准画布；仍须使用多尺寸 Widget Test 和少量 Android/iOS 真机验收。
6. REST 用于命令和查询，WebSocket 用于服务端广播及时间同步；写操作不做乐观更新。
7. 素材未完成时使用结构稳定的占位组件，不把临时图片、颜色或尺寸散落在业务页面中。

## 2. 当前工程与能力边界

### 2.1 当前工程状态

当前仓库是一个接近 Flutter 默认模板的工程：

- Dart SDK 约束为 `^3.12.2`；
- 业务入口仍是默认计数器示例；
- 已直接依赖 `tdesign_flutter`、`font_awesome_flutter` 和 `cupertino_icons`；
- 尚未建立路由、网络、状态管理、持久化、数据模型或业务测试；
- Linux runner 当前默认窗口为 `1280 × 720`，与移动端基准不一致；
- Android 主 Manifest 尚未声明正式包访问接口所需的网络权限；
- iOS 尚未配置局域网用途说明。

### 2.2 V1 功能范围

V1 底部导航建议固定为五项：

| 导航 | 主要用途 | API 支持 |
| --- | --- | --- |
| 首页 | 设备状态、当前乐谱、播放摘要、快捷开始 | 已支持 |
| 曲库 | 乐谱列表、乐谱详情、切换乐谱 | 已支持 |
| 练习 | 实时进度、鼓面可视化、播放/暂停/停止/跳转/倍速 | 已支持 |
| 鼓面 | 布局预览、编辑、保存、恢复默认 | 已支持 |
| 设置 | 设备地址、结束动画、投影视觉参数 | 已支持 |

另有一个不属于底部导航的“连接设备”流程，用于首次启动、切换设备和连接恢复。

### 2.3 暂不实现的功能

参考图中以下内容没有对应 API，V1 不应伪造为可用功能：

- 账号、头像、等级和成就；
- 宠物状态、情绪、电量、喂食、换装和聊天；
- 练习时长、准确率、排行和历史记录；
- 乐谱收藏、上传、编辑、删除和搜索；
- 自动设备发现和配网；
- 单个鼓面点击发声、录音、语音和音频流；
- 多设备云同步、固件更新和远程重启。

视觉上可以保留一个无交互的宠物/装置素材位，作为品牌角色和未来扩展入口；在素材到位前显示抽象轮廓占位。不得展示虚构的电量、准确率、等级等数据。

## 3. 产品信息架构与页面设计

### 3.1 路由结构

建议使用声明式路由，并让五个主页面各自保留导航栈：

```text
/
├── /connect                     首次连接/重连
└── /app                         带底部导航的主壳
    ├── /app/home                首页
    ├── /app/scores              曲库
    │   └── /app/scores/:scoreId 乐谱详情
    ├── /app/practice            练习
    ├── /app/layout              鼓面布局编辑
    └── /app/settings            设置
        └── /app/settings/device 设备连接管理
```

启动重定向规则：

1. 没有已保存且验证成功的 endpoint：进入 `/connect`；
2. 有 endpoint：显示轻量启动页并执行健康检查；
3. 健康检查成功：进入 `/app/home` 并初始化状态；
4. 健康检查失败：保留原地址，进入可重试的 `/connect`，不得无限白屏；
5. App 已进入主界面后短暂断线：保留已有只读数据，显示“数据可能已过期”，不要强制跳走。

### 3.2 首页

首页承担“设备已连接且可立即开始”的任务，不承载后端不存在的统计能力。

由上到下建议为：

1. 品牌标题、连接状态胶囊和设置入口；
2. 国风背景与宠物/装置占位主视觉；
3. 当前乐谱卡片：标题、总时长、音符数、播放状态；
4. 当前进度摘要：当前位置/总时长、倍速；
5. 主按钮：停止时显示“开始练习”，暂停时显示“继续练习”，播放中显示“进入练习”；
6. 次按钮：进入曲库选择乐谱。

首页数据来自 `health`、`playback` 和当前 `ScoreSummary`。连接状态不能只根据 WebSocket 判断；HTTP 可达但 WebSocket 重连中时，应分别显示“设备在线 / 实时同步重连中”。

### 3.3 曲库与乐谱详情

曲库页对应参考图的纵向卡片列表：

- 顶部显示标题和刷新按钮；
- 列表使用 `ListView.builder`；
- 每项显示占位封面、标题、格式化时长、音符数和当前选中标记；
- API 无分类字段，V1 不展示“推荐/国风/流行/儿童”等伪分类；
- API 无搜索能力，数据量较小时可以在客户端按标题做即时筛选，但必须标注为“本机筛选”，且不得把数组索引当 ID；
- 点击列表项进入详情；快捷播放按钮先切换乐谱，成功后再调用播放。

详情页通过 `GET /scores/{score_id}` 获取完整乐谱，可展示标题、时长、音符数及简化时间轴。V1 不做乐谱编辑。

“切歌并播放”是两个非原子请求：

1. `POST /playback/score`；
2. 第一步成功后 `POST /playback/play`。

第一步成功、第二步失败时，页面要明确显示“已切换乐谱，播放未开始”，不得回滚成旧乐谱。

### 3.4 练习页

练习页是 V1 核心页面，结构建议为：

1. 当前乐谱标题、连接状态和倍速；
2. 时间文本与可拖动进度条；
3. 鼓面画布；
4. 临近音符提示；
5. 停止、播放/暂停、倍速等控制栏。

鼓面使用 `CustomPainter`，复用服务端 `Layout` 的归一化坐标：

```text
centerX = pad.x * canvasWidth
centerY = pad.y * canvasHeight
radiusPx = pad.radius * min(canvasWidth, canvasHeight) * octaveScale
```

其中 `octaveScale` 来自 `ProjectionVisualSettings`。颜色来自布局中的十六进制字符串，解析失败应记录协议错误并使用安全回退色，不能让整屏崩溃。

练习页的点击仅能用于 UI 选择、测试命中区域或进入布局编辑。当前 API 没有“敲击某个鼓面”的控制命令，因此点击鼓面不得假装向设备播放声音。

进度条拖动策略：

- 拖动期间只更新本地草稿位置；
- 松手后发送一次 `seek`；
- 请求期间显示轻量执行状态；
- 成功后用 REST 响应替换权威状态；
- 超时后先 `GET /playback` 确认，不直接重复 `seek`。

### 3.5 鼓面布局页

布局编辑复用练习页的 `DrumLayoutCanvas`，但开启编辑手势：

- 拖动更新 `x/y`；
- 半径通过选中面板中的 Slider 调整，不推荐双指缩放作为唯一入口；
- 所有值在客户端先按 API 范围校验；
- 中心点和半径需限制在画布有效范围内；
- 编辑期间只修改 ViewModel 的 `draftLayout`；
- “保存”提交完整 `Layout`，用 PUT 响应整体替换本地状态；
- “放弃”恢复最近一次服务端状态；
- “恢复默认”必须二次确认，成功后用响应整体替换。

布局存在 `revision`，但服务端当前没有冲突保护。若编辑过程中收到更高 revision 的 `layout.changed`：

- 当前没有本地修改：直接应用；
- 当前有本地修改：保留草稿并提示“设备布局已被其他客户端修改”，要求用户选择重新加载或仍然覆盖；
- 不要静默覆盖用户草稿。

### 3.6 设置页

设置页分为三组：

1. 设备连接：当前 endpoint、健康状态、服务版本、重新连接、切换设备；
2. 结束动画：`calm` / `spectacular`；
3. 投影视觉：性能信息开关、接近环宽度/透明度、低中高和中心鼓面倍率。

设置接口为完整 PUT，不是 PATCH。页面应持有一份完整草稿：

- Slider 拖动只更新草稿；
- `onChangeEnd` 自动保存或由统一“保存”按钮提交；推荐 V1 使用显式保存，便于展示错误；
- 禁止每个 Slider 帧都发送 PUT；
- 提交前再次校验所有字段；
- 成功后使用完整响应替换本地状态；
- 多客户端最后写入者生效，编辑中收到远端变化时沿用布局页的冲突提示策略。

## 4. 视觉设计系统

### 4.1 设计语言

参考图的核心不是复制所有装饰，而是建立统一的“轻国风、温润、低噪声”体验：

- 宣纸色背景；
- 水墨山水、竹叶、梅花和祥云作为低透明度边缘装饰；
- 墨绿色作为主色，朱砂色只用于少量强调或危险提示；
- 卡片有纸张质感，但文字区域保持清晰；
- 圆角和阴影柔和，不使用强烈霓虹、玻璃高光或纯黑大色块；
- 动画以缓入缓出、呼吸和水波为主，避免频繁弹跳。

`docs/UI.jpg` 只能作为风格参考，不能直接裁切后作为正式页面背景。正式素材需要单独设计、确认授权并针对移动端导出。

### 4.2 Design Tokens

所有数值集中在 `ui/core/theme/`，页面不得散落魔法值。建议初始 token：

```dart
// 仅表达设计方向，实施时拆分到 AppColors/AppSpacing/AppRadii。
const paper = Color(0xFFF4EBDD);
const paperElevated = Color(0xFFF9F3E8);
const ink = Color(0xFF21372F);
const jade = Color(0xFF356B57);
const jadeSoft = Color(0xFF789783);
const cinnabar = Color(0xFFC76E62);
const gold = Color(0xFFC0A260);
const outline = Color(0xFFD8CBB4);
```

建议尺度：

| Token | 值 | 用途 |
| --- | ---: | --- |
| spacing.xs | 4 | 图标内间距 |
| spacing.sm | 8 | 紧凑元素间距 |
| spacing.md | 12 | 卡片内部小间距 |
| spacing.lg | 16 | 页面常规间距 |
| spacing.xl | 24 | 区块间距 |
| spacing.2xl | 32 | 大区块留白 |
| radius.sm | 8 | 小标签 |
| radius.md | 12 | 列表项 |
| radius.lg | 18 | 卡片 |
| radius.xl | 24 | 主面板 |

默认页面水平 padding：宽度小于 360 时为 12，`360..599` 时为 16，大于等于 600 时为 24。所有触控目标至少 `48 × 48` 逻辑像素。

### 4.3 字体和图标

- 正文先使用 Flutter 跨平台可用的无衬线 fallback；正式发布前应内置一套授权明确的中文正文字体，以消除 Linux/Android/iOS 字宽差异；
- 书法标题更适合后续提供独立图片或授权字体，不用系统随机字体模拟；
- Material Icons 用于通用动作；`font_awesome_flutter` 仅补充 Material 缺失的图标；
- `tdesign_flutter` 可选择性用于 Toast、Dialog、Slider 等成熟组件，但颜色、圆角和字体必须由 App Theme 统一；
- 同一页面不得混用多套默认视觉样式。

### 4.4 素材占位规范

建立统一 `AssetPlaceholder`，支持 `background`、`cover`、`mascot`、`decoration` 四种类型。占位组件应：

- 保持最终素材预期的宽高比；
- 使用纸色到浅青绿的低对比渐变；
- 可显示开发期标签，但 Release 构建隐藏标签；
- 不依赖网络图片；
- 替换正式素材时不改变页面布局。

## 5. 响应式布局与 Linux 调试基面

### 5.1 基准画布

日常视觉开发以 `390 × 844` 逻辑像素、竖屏作为基准。这是“布局基准”，不是把所有尺寸按比例整体缩放。Flutter 布局应依据父约束和可用空间，而不是判断设备名称；全局用 `MediaQuery.sizeOf`，局部组件用 `LayoutBuilder`。

建议断点：

| 可用宽度 | 布局策略 |
| --- | --- |
| `< 360` | 紧凑手机：减小页面边距，控制栏允许换行 |
| `360..599` | 标准手机：参考图的单列布局 |
| `600..839` | 大屏/平板窄窗：底栏可切 NavigationRail，内容限制宽度 |
| `>= 840` | 宽屏：列表与详情、画布与控制面板可双栏 |

不要通过 `Platform.isAndroid`、`Platform.isLinux` 或“手机/平板”判断布局，也不要只通过屏幕方向切换 Widget 树。

### 5.2 Linux runner 调整

把 `linux/runner/my_application.cc` 的默认窗口从 `1280 × 720` 改为：

```cpp
gtk_window_set_default_size(window, 390, 844);
```

这里只设置默认值，不锁死窗口尺寸，便于拖动验证溢出和断点。若开发机屏幕放不下，可使用同宽高比的 `360 × 779`，但截图基线仍使用 `390 × 844`。

运行方式：

```bash
flutter run -d linux \
  --dart-define=DRUMNEXT_DEFAULT_BASE_URL=http://127.0.0.1:8000
```

Linux 上窗口内容应由 Flutter 自身的 `SafeArea`、Scaffold 和底部导航构成，不要把 GTK 标题栏高度计入设计稿。建议增加仅 Debug 可见的 viewport 信息面板，显示：

- 当前逻辑宽高；
- device pixel ratio；
- `viewPadding`；
- text scale；
- 当前断点名。

### 5.3 为什么同一比例仍需移动端验收

相同比例可以让主要排版非常接近，但不能保证所有平台像素级完全一致，差异包括：

- 刘海、状态栏、手势区和 SafeArea；
- 设备像素比和图片采样；
- 系统中文字体、字重和字宽；
- Android/iOS 的键盘、返回手势、触控和系统权限弹窗；
- 平台组件及文字栅格化。

因此采用三级验证：

1. Linux `390 × 844`：日常功能和主视觉开发；
2. Widget/Golden Test：注入不同 `MediaQuery` 尺寸、SafeArea 和文字缩放；
3. 每个里程碑至少一次 Android 真机；发布候选版再完成 Android/iOS 真机验收。

建议测试画布：`360 × 800`、`390 × 844`、`412 × 915`、`600 × 960`，文字缩放至少覆盖 `1.0`、`1.3` 和 `2.0`。

### 5.4 布局实施规则

- 页面根节点使用 `SafeArea`，背景装饰可延伸到 SafeArea 外，交互内容不可以；
- 列表使用 builder 构造；
- `Row` 内可变文本必须放入 `Expanded/Flexible`；
- 大屏内容通过 `Center + ConstrainedBox(maxWidth: ...)` 控制阅读宽度；
- 鼓面用 `AspectRatio` 和 `LayoutBuilder`，不能硬编码屏幕坐标；
- 装饰层使用 `IgnorePointer`，避免遮挡点击；
- 不使用类似 ScreenUtil 的全局等比缩放替代 Flutter 约束布局；
- 支持键盘焦点、鼠标点击和触摸，Linux 调试时即可发现焦点问题。

## 6. 总体技术架构

Flutter 官方架构建议采用清晰的 UI/Data 分层、Repository、View/ViewModel 和单向数据流。本项目采用相同原则，并只为跨 Repository 的实时同步添加一个必要的 Domain 协调器。

```text
用户操作
   │
   ▼
View ──command──> ViewModel ───────> Repository interface
  ▲                    │                    │
  │                    │ immutable UI state│
  └──── rebuild ───────┘                    ▼
                                      Repository impl
                                       │           │
                                       ▼           ▼
                                  REST Service  Local Storage
                                       ▲
WebSocket Service ─> RealtimeRepository ─> AppSyncCoordinator
                                             └─> 各 Repository 接收远端状态
```

依赖方向固定为：

```text
ui -> domain <- data
app/bootstrap -> ui + domain + data
```

约束：

- View 不直接访问 Service 或 Repository；
- View 只认识自己的 ViewModel 和纯展示模型；
- ViewModel 通过构造函数依赖 Repository/UseCase；
- Repository interface 放在 domain，实现在 data；
- Service 只处理外部 I/O，不保存 UI 状态；
- Repository 负责缓存、错误归一化和权威业务状态；
- Repository 之间不互相依赖；跨仓库逻辑由 `AppSyncCoordinator` 或明确的 UseCase 处理；
- Domain 不导入 Flutter UI 类型，例如不用 `Color`、`BuildContext` 或 Widget。

### 6.1 UI 层

每个页面对应一个 ViewModel，ViewModel 扩展 `ChangeNotifier`，对外只暴露不可变 UI State 和命令方法：

```dart
sealed class PracticeUiState {
  const PracticeUiState();
}

final class PracticeLoading extends PracticeUiState {
  const PracticeLoading();
}

final class PracticeReady extends PracticeUiState {
  const PracticeReady({
    required this.playback,
    required this.layout,
    required this.isCommandRunning,
    this.stale = false,
  });

  final Playback playback;
  final DrumLayout layout;
  final bool isCommandRunning;
  final bool stale;
}

final class PracticeFailure extends PracticeUiState {
  const PracticeFailure(this.failure);
  final AppFailure failure;
}
```

ViewModel 命令例如 `load()`、`playOrPause()`、`stop()`、`seekTo()`。View 只决定 Loading/Ready/Error 的展示和布局，不解析 JSON、不拼 URL、不实现重试。

### 6.2 Domain 层

Domain 包含：

- 不依赖 Flutter 的业务模型；
- Repository 抽象接口；
- `Result<T>` / `AppFailure`；
- 纯函数，例如十六进制颜色值校验、播放位置估算、鼓面坐标约束；
- 确有跨仓库需要时才建立 UseCase；
- `AppSyncCoordinator`：启动、生命周期恢复、WebSocket 事件分发和重连后刷新。

不为每个简单 GET/PUT 创建空壳 UseCase。只有满足“跨多个 Repository、逻辑复杂、或被多个 ViewModel 复用”之一时才增加。

### 6.3 Data 层

Service：

- `DrumNextApiService`：封装 18 个 REST endpoint；
- `ProjectionSocketService`：管理一个 WebSocket 连接、消息编解码、ping/pong 和连接状态；
- `EndpointPreferencesService`：只持久化最后一次验证成功的 endpoint；
- `MonotonicClockService`：基于 `Stopwatch` 提供进程内单调时钟。

Repository：

- `DeviceRepository`：endpoint、health、连接状态；
- `PlaybackRepository`：播放快照及命令；
- `ScoreRepository`：摘要列表和按 ID 缓存的详情；
- `LayoutRepository`：服务端布局、revision 和本地编辑冲突信息；
- `ProjectionSettingsRepository`：结束动画和视觉设置；
- `RealtimeRepository`：Socket 状态、事件流、时钟偏移样本和预调度音符。

DTO 与 Domain Model 必须分开。DTO 精确匹配 `camelCase` JSON；Repository 完成 DTO 校验和映射。未知字段可以忽略，缺少必填字段、未知协议版本和非法枚举值应转为 `ProtocolFailure`。

## 7. 推荐目录结构

以下是目标目录。当前未存在的文件随阶段逐步建立，不要求第一天创建所有空文件。

```text
eidolux/
├── assets/                              # 素材到位后创建
│   ├── fonts/
│   ├── images/
│   │   ├── backgrounds/
│   │   ├── covers/
│   │   ├── decorations/
│   │   └── mascot/
│   └── placeholders/
├── docs/
│   ├── UI.jpg
│   ├── mobile-app-api.md
│   └── mobile-app-development-guide.md
├── lib/
│   ├── main.dart                        # 最小入口：初始化并 runApp
│   ├── app/
│   │   ├── app.dart                     # MaterialApp.router
│   │   ├── app_bootstrap.dart           # 组装依赖与启动
│   │   ├── app_router.dart              # go_router 路由
│   │   └── app_shell.dart               # 五项主导航
│   ├── config/
│   │   └── app_config.dart              # dart-define 和超时等配置
│   ├── domain/
│   │   ├── models/
│   │   │   ├── device_health.dart
│   │   │   ├── playback.dart
│   │   │   ├── score.dart
│   │   │   ├── drum_layout.dart
│   │   │   ├── projection_settings.dart
│   │   │   └── realtime_event.dart
│   │   ├── repositories/
│   │   │   ├── device_repository.dart
│   │   │   ├── playback_repository.dart
│   │   │   ├── score_repository.dart
│   │   │   ├── layout_repository.dart
│   │   │   ├── projection_settings_repository.dart
│   │   │   └── realtime_repository.dart
│   │   ├── use_cases/
│   │   │   ├── app_sync_coordinator.dart
│   │   │   ├── select_and_play_score.dart
│   │   │   └── playback_clock.dart
│   │   └── result/
│   │       ├── result.dart
│   │       └── app_failure.dart
│   ├── data/
│   │   ├── models/                      # JSON DTO
│   │   │   ├── health_dto.dart
│   │   │   ├── playback_snapshot_dto.dart
│   │   │   ├── score_dto.dart
│   │   │   ├── layout_dto.dart
│   │   │   ├── projection_settings_dto.dart
│   │   │   ├── event_envelope_dto.dart
│   │   │   └── api_error_dto.dart
│   │   ├── repositories/
│   │   │   ├── device_repository_impl.dart
│   │   │   ├── playback_repository_impl.dart
│   │   │   ├── score_repository_impl.dart
│   │   │   ├── layout_repository_impl.dart
│   │   │   ├── projection_settings_repository_impl.dart
│   │   │   └── realtime_repository_impl.dart
│   │   └── services/
│   │       ├── drum_next_api_service.dart
│   │       ├── projection_socket_service.dart
│   │       ├── endpoint_preferences_service.dart
│   │       └── monotonic_clock_service.dart
│   └── ui/
│       ├── core/
│       │   ├── theme/
│       │   │   ├── app_colors.dart
│       │   │   ├── app_spacing.dart
│       │   │   ├── app_theme.dart
│       │   │   └── app_typography.dart
│       │   ├── widgets/
│       │   │   ├── app_background.dart
│       │   │   ├── app_card.dart
│       │   │   ├── app_error_view.dart
│       │   │   ├── asset_placeholder.dart
│       │   │   ├── connection_badge.dart
│       │   │   ├── drum_layout_canvas.dart
│       │   │   └── responsive_content.dart
│       │   └── formatters/
│       │       └── duration_formatter.dart
│       └── features/
│           ├── connection/
│           │   ├── view_models/connection_view_model.dart
│           │   ├── views/connection_screen.dart
│           │   └── widgets/endpoint_form.dart
│           ├── home/
│           │   ├── view_models/home_view_model.dart
│           │   ├── views/home_screen.dart
│           │   └── widgets/
│           ├── scores/
│           │   ├── view_models/
│           │   ├── views/
│           │   └── widgets/
│           ├── practice/
│           │   ├── view_models/practice_view_model.dart
│           │   ├── views/practice_screen.dart
│           │   └── widgets/
│           ├── layout_editor/
│           │   ├── view_models/layout_editor_view_model.dart
│           │   ├── views/layout_editor_screen.dart
│           │   └── widgets/
│           └── settings/
│               ├── view_models/settings_view_model.dart
│               ├── views/settings_screen.dart
│               └── widgets/
├── test/
│   ├── helpers/
│   │   ├── fakes.dart
│   │   ├── fixtures.dart
│   │   └── pump_app.dart
│   ├── domain/
│   ├── data/
│   ├── ui/
│   └── goldens/
└── integration_test/
    └── connected_device_flow_test.dart
```

文件命名统一使用 `snake_case`；一文件一个主要公开类型。共享 Widget 只有被至少两个 Feature 复用，或明确属于设计系统时才放入 `ui/core`，否则留在 Feature 内。

## 8. 依赖方案

### 8.1 保留的现有依赖

| 依赖 | 用途 | 约束 |
| --- | --- | --- |
| `tdesign_flutter` | 选择性复用成熟交互组件 | 必须套用 App Theme |
| `font_awesome_flutter` | 补充图标 | Material 已有图标时不用 |
| `cupertino_icons` | 少量 iOS 语义图标 | 不作为全局视觉体系 |

### 8.2 建议新增

```bash
flutter pub add provider go_router http web_socket_channel shared_preferences
flutter pub add freezed_annotation json_annotation
flutter pub add --dev build_runner freezed json_serializable mocktail
```

`integration_test` 来自 Flutter SDK，需要在 `pubspec.yaml` 中声明：

```yaml
dev_dependencies:
  integration_test:
    sdk: flutter
```

用途：

| 依赖 | 用途 |
| --- | --- |
| `provider` | 构造函数依赖注入、ViewModel 生命周期和 ChangeNotifier 监听 |
| `go_router` | 声明式路由、深链和多分支主导航 |
| `http` | REST 请求；即使当前被其他包传递依赖，也必须显式声明 |
| `web_socket_channel` | 跨 Linux/Android/iOS 的 WebSocket |
| `shared_preferences` | 保存 endpoint 等少量非敏感配置 |
| `freezed_annotation` + `freezed` | 不可变模型和 sealed union |
| `json_annotation` + `json_serializable` | DTO JSON 生成 |
| `mocktail` | Repository/ViewModel 单元测试 mock |

不在文档里锁死新增包的版本；执行 `flutter pub add` 让 Pub 按当前 SDK 求解，并提交 `pubspec.lock`。若团队希望减少代码生成，可以用 Dart `final/sealed` 类手写不可变模型，但整个项目只能选择一种主方式。

暂不引入：

- 数据库：V1 没有离线业务数据；
- Dio：当前 18 个简单 REST endpoint 用 `http` 足够；
- RxDart：标准 `StreamController`、`ChangeNotifier` 已满足需求；
- 全局屏幕缩放库：会掩盖 Flutter 约束问题；
- 自动服务发现库：后端当前没有定义 mDNS/SSDP 协议。

## 9. API 客户端设计

### 9.1 Endpoint 模型

用户输入可以是 `192.168.1.50`、`192.168.1.50:8000` 或完整 URL，统一规范化为：

```text
http://192.168.1.50:8000
```

Service 再分别生成：

```text
REST:      <origin>/api/v1
WebSocket: ws://<host>:<port>/ws/v1/projection
```

规则：

- 去掉末尾 `/`；
- host、端口和 IPv6 必须由 `Uri` 解析，不能手工拼接；
- `https` 自动对应 `wss`；
- 仅在 `GET /health` 成功后持久化；
- endpoint 不是机密，不存 token；未来加入认证后凭据必须迁移到安全存储；
- Release 中的明文 HTTP 仅允许可信局域网/VPN 场景，公网地址应要求 HTTPS。

### 9.2 API 覆盖映射

| API 组 | Service 方法 | Repository | 使用页面 |
| --- | --- | --- | --- |
| `GET /health` | `getHealth()` | Device | 连接、首页、设置 |
| `GET /playback` | `getPlayback()` | Playback | 首页、练习 |
| play/pause/resume/stop | 对应命令方法 | Playback | 首页、练习 |
| seek/speed/score | 对应带参命令 | Playback | 曲库、练习 |
| `GET /scores` | `getScores()` | Score | 曲库、首页 |
| `GET /scores/:id` | `getScore(id)` | Score | 详情、练习调试 |
| GET/PUT/reset layout | 对应方法 | Layout | 鼓面、练习 |
| GET/PUT ending animation | 对应方法 | ProjectionSettings | 设置 |
| GET/PUT projection visuals | 对应方法 | ProjectionSettings | 设置、鼓面 |
| `/ws/v1/projection` | connect/sendPing/events | Realtime | 全局同步、练习 |

### 9.3 启动和同步流程

推荐实现为可测试的 `AppSyncCoordinator.start()`：

```text
读取 endpoint
    │
    ▼
GET health ─失败─> ConnectionFailure + 可重试页面
    │成功
    ▼
并发 GET playback/scores/layout/ending/visuals
    │
    ├─更新各 Repository
    ▼
连接 WebSocket
    │
    ├─接收 playback.snapshot
    ├─接收 notes.scheduled
    └─进入实时同步 + 每 2 秒 ping
```

这与 API 文档推荐流程一致。由于 REST 初始化和 WebSocket 建立之间不存在原子快照，连接建立后建议立即对 `layout` 和两个 settings 做一次后台轻量复核，或在后端将来为它们增加初始快照/版本号。复核不得阻塞首屏。

初始化允许“部分成功”：例如 scores 加载失败但 playback 成功时，主壳仍可进入，曲库显示独立错误。只有 health 失败或协议版本完全不兼容时才视为设备不可用。

### 9.4 REST 状态规则

- REST 命令响应是该命令完成后的最终服务端状态；始终用响应更新 Repository；
- 写命令进行中禁用对应控件，避免双击；
- 不为 play/pause/seek/speed/settings 做乐观更新；
- 读请求可自动重试，写请求超时不能盲重试；
- 写请求超时后调用对应 GET 确认状态；
- `404 SCORE_NOT_FOUND` 映射为本地可读错误；
- `422` 根据 `loc` 映射到表单字段，不能直接展示后端英文 `msg`；
- 所有解析和网络异常必须归一化，Widget 不处理 `SocketException` 等底层异常。

### 9.5 WebSocket 与时钟同步

Socket 生命周期：

- 全 App 只建立一条连接；
- 每次新连接清空旧 sequence 和旧 notes 调度窗口；
- sequence 只在同一连接内用于丢弃重复/乱序事件；
- 前台每 2 秒发送 `clock.ping`；
- App 进入后台停止 ping 并主动关闭连接；
- 恢复前台时先刷新权威 REST 状态，再重连或同步重连；
- 重连延迟建议 `0s, 1s, 2s, 4s, 8s, 15s...`，加入约 `±20%` jitter；
- 用户切换 endpoint 时立即取消旧连接、Timer 和未完成的初始化任务。

客户端单调时钟使用 `Stopwatch`，不要使用 `DateTime.now()` 参与偏移计算。每次 pong 计算：

```text
rtt = receivedClientMs - sentClientMs
offset = serverTimeMs - (sentClientMs + rtt / 2)
estimatedServerNow = clientMonotonicNow + offset
```

保留最近 5 个有效样本，优先排除明显高 RTT 样本，再取 offset 中值。播放位置：

```text
playing:
  min(durationMs,
      anchorPositionMs +
      (estimatedServerNow - anchorClockMs) * speed)

paused/stopped:
  positionMs
```

普通文本进度每 `100ms` 更新一次已足够；临近音符的高帧率动画可以在局部 Widget 使用 `Ticker/AnimationController`，不要让全页面或全局 Repository 每帧重建。

WebSocket 事件分发：

| 事件 | 目标状态 |
| --- | --- |
| 所有 `playback.*`、`score.changed` | PlaybackRepository |
| `layout.changed` | LayoutRepository |
| `ending_animation.changed` | ProjectionSettingsRepository |
| `projection_visuals.changed` | ProjectionSettingsRepository |
| `clock.pong` | RealtimeRepository 时钟样本 |
| `notes.scheduled` | RealtimeRepository 临时窗口 |

未知事件类型记录 debug 日志并忽略，以保持向前兼容；未知 `protocolVersion` 则停止消费并显示协议不兼容。

## 10. 状态、错误、缓存与生命周期

### 10.1 状态模型

每个 Feature 至少区分：

- `initial/loading`；
- `ready`；
- `empty`（确实为空，不等于请求失败）；
- `failure`；
- `refreshing`（有旧数据时不回退成全屏 loading）；
- `stale`（断线但保留旧数据）；
- `commandRunning`（局部按钮状态）。

不要用多个互相矛盾的 `bool isLoading/isError/hasData` 拼状态；使用不可变 sealed state 或一个不可变 state 对象。

### 10.2 错误分类

```text
AppFailure
├── InvalidEndpointFailure
├── ConnectionRefusedFailure
├── TimeoutFailure
├── LocalNetworkPermissionFailure
├── HttpFailure(statusCode)
├── ValidationFailure(fields)
├── NotFoundFailure(code)
├── ProtocolFailure
└── UnknownFailure
```

对用户显示本地化、可操作的信息，例如“无法连接设备，请确认手机与设备处于同一局域网”，同时在 debug 日志保留 endpoint、状态码和异常类型。不要记录未来可能出现的 token、完整用户数据或敏感网络信息。

### 10.3 超时和重试建议

| 操作 | 超时 | 自动重试 |
| --- | ---: | --- |
| health | 3 秒 | 用户首次连接时 0 次；后台恢复可 1 次 |
| 普通 GET | 8 秒 | 最多 2 次，指数退避 |
| 写请求 | 8 秒 | 不直接重试；超时后 GET 确认 |
| WebSocket connect | 8 秒 | 按重连策略 |
| WebSocket ping 有效期 | 6 秒 | 下次 ping；连续失败触发重连 |

### 10.4 缓存

- endpoint 持久化；
- scores、layout、settings 和 playback 仅做会话内内存缓存；
- Score 详情可按 ID 做内存缓存，切换设备时全部清空；
- 不把服务端权威状态长期写入本地；
- 没有正式离线能力，断线缓存只用于只读降级，并明确标记 stale。

### 10.5 App 生命周期

`AppLifecycleListener` 统一处理：

- `inactive`：暂停高频视觉刷新，但不要仅因此判定已经进入后台；
- `hidden/paused/detached`：停止进度 Timer 和 ping，并关闭 Socket；
- `resumed`：health/GET 刷新并重连 WebSocket；
- endpoint 改变：取消旧异步任务并清空所有设备级缓存；
- 页面 dispose：ViewModel 取消自己的 Stream subscription，Repository 由 App 级 Provider 生命周期管理。

## 11. 平台网络与安全配置

当前服务使用局域网明文 HTTP/WS 且没有认证。V1 必须明确定位为可信局域网工具，不得把 `8000` 端口直接暴露到公网。

### 11.1 Android

主 Manifest 至少需要：

```xml
<uses-permission android:name="android.permission.INTERNET" />
```

因为 V1 连接动态局域网 IP 的明文 HTTP，需配置 Network Security Config。不要只依赖全局 `usesCleartextTraffic`；较新 target 应以 `android:networkSecurityConfig` 声明清晰的策略。由于动态 IP 很难按固定域名白名单限制，若 V1 允许所有明文流量，必须同时在 App 层限制 HTTP endpoint 为可信局域网地址，并在发布说明中披露风险。生产化的最终方案仍应是设备端或反向代理提供 HTTPS/WSS。

Android 局域网权限正在演进：Android 16 可选择启用局域网保护进行兼容测试；面向 Android 17/API 37 及以上时，直接访问 LAN 需要声明并运行时请求 `ACCESS_LOCAL_NETWORK`。实施时应按项目实际 `targetSdk` 分支处理，用户拒绝权限时进入专门错误状态，而不是泛化成“设备离线”。

### 11.2 iOS

`Info.plist` 需要加入清晰的中文用途说明：

```xml
<key>NSLocalNetworkUsageDescription</key>
<string>用于连接同一局域网内的 DrumNext 设备并控制投影练习。</string>
```

对于当前局域网 HTTP/IP 访问，按实际最低 iOS 版本验证 ATS，并配置最小范围的 `NSAppTransportSecurity` / `NSAllowsLocalNetworking`。不要为了省事长期使用无限制公网明文加载。若未来使用 Bonjour 发现设备，再增加准确的 `NSBonjourServices`，当前手输 IP 阶段不需要伪造服务类型。

### 11.3 Linux

Linux 原生客户端不受浏览器 CORS 限制。若后端运行在同一台机器，endpoint 使用 `127.0.0.1`；若后端在其他设备，使用其 LAN IP，并确认防火墙允许 TCP `8000`。Linux 能验证 Dart 网络栈和绝大部分 UI，但不能验证移动平台的局域网权限弹窗。

## 12. 测试策略

### 12.1 单元测试

每个 Service、Repository、ViewModel 和重要纯逻辑至少有一组单元测试。

重点用例：

- 所有 DTO 的正常 JSON、缺字段、错误类型、未知枚举和额外字段；
- API Error 与 422 `loc` 的错误映射；
- endpoint 规范化、IPv6、默认端口、HTTP/WS scheme 转换；
- `PlaybackClock` 的停止/暂停/播放、倍速、上限收敛、RTT offset；
- WebSocket sequence 仅在单连接内有效；
- layout 坐标和半径校验、revision 冲突；
- PUT 必须提交完整 settings/layout；
- 写超时后执行 GET 确认且不盲目重放；
- endpoint 切换会清空旧缓存并取消旧流；
- ViewModel 不允许同一命令重复并发执行。

网络 Service 应注入 `http.Client` 和 Socket 工厂，测试不能依赖真实设备。

### 12.2 Widget Test

每个主页面覆盖：

- loading、ready、empty、failure、stale；
- 360/390/412/600 宽度无 overflow；
- 长中文标题和 2.0 文字缩放；
- 键盘弹出后的表单；
- SafeArea 顶部/底部 padding；
- 按钮执行中防双击；
- 可访问语义和不小于 48 的点击区域。

`pumpApp` helper 统一注入 Theme、Router、MediaQuery 和 fake repositories，避免测试重复搭壳。

### 12.3 Golden Test

素材未完成阶段只对稳定的设计系统组件和主要布局骨架做 Golden，不对随机占位图逐像素锁定。建议基线：

- 首页 ready；
- 曲库列表；
- 练习页播放中；
- 设置页；
- 连接失败页；
- 基准尺寸 `390 × 844`，另补一个 `360 × 800` 紧凑基线。

字体未内置前，不在不同 OS 间共享文字像素级 Golden；CI 应固定 Linux 版本和字体环境。

### 12.4 集成测试

使用可控 fake server 同时提供 REST 和 WebSocket，覆盖完整流程：

1. 输入地址并通过 health；
2. 启动完成进入首页；
3. 曲库选择乐谱并开始；
4. 暂停、seek、倍速、恢复、停止；
5. 接收远端 layout/settings 变化；
6. 断开 Socket 后自动重连并清空 sequence；
7. 写请求超时后 GET 确认；
8. 切换 endpoint 后旧设备事件不再影响 UI。

最后再对真实 DrumNext 服务跑一组 smoke test，不把真实设备作为普通 CI 的硬依赖。

### 12.5 每次提交的验证命令

```bash
dart format --output=none --set-exit-if-changed lib test integration_test
flutter analyze
flutter test
flutter build linux --debug
```

涉及 Android/iOS 平台配置或一个里程碑结束时，再分别构建对应平台。

## 13. 开发步骤与里程碑

### 阶段 0：工程基线

- 删除默认计数器页面和测试；
- 调整 Linux 默认窗口为 `390 × 844`；
- 增加依赖、目录骨架和代码生成配置；
- 建立 Theme、Design Tokens、Router、Provider 依赖组装；
- 建立 `Result/AppFailure`、日志规范和测试 helper；
- 配置 Android/iOS 局域网访问所需声明。

验收：空业务壳可在 Linux 运行，五项导航可切换，360 宽无 overflow，Analyze/Test 通过。

### 阶段 1：连接与数据基座

- 实现 endpoint 输入、规范化、health 和持久化；
- 实现 DTO、API Service、Repository 抽象与实现；
- 建立 App 启动状态和部分失败策略；
- 完成 connection 页面和全局 connection badge。

验收：可连接真实/模拟服务；错误地址、超时和权限拒绝均有明确反馈。

### 阶段 2：首页与曲库

- 实现首页摘要；
- 实现 scores 列表、详情、客户端标题筛选；
- 实现切歌、切歌并播放的非原子状态提示；
- 完成占位封面和列表骨架。

验收：完整访问 scores API；切歌结果与服务端一致；无虚构统计。

### 阶段 3：练习与实时同步

- 实现播放控制和进度 ViewModel；
- 实现 WebSocket、重连、sequence、ping/pong 和 offset；
- 实现 `PlaybackClock`；
- 实现复用鼓面画布和 notes scheduled 提示；
- 处理前后台生命周期。

验收：连续运行 30 分钟无 Timer/Socket 泄漏；断网重连后状态恢复；播放进度无明显跳变。

### 阶段 4：布局与设置

- 完成鼓面编辑、校验、保存、放弃和 reset；
- 完成 ending animation 和 projection visuals；
- 实现编辑草稿与远端变化冲突提示；
- 为 Slider 使用本地草稿和显式保存。

验收：所有 GET/PUT/reset 接口覆盖；不产生 Slider 请求风暴；异常响应不会破坏草稿。

### 阶段 5：视觉精修与素材替换

- 与设计人员确认独立素材清单和版权；
- 替换背景、封面、宠物/装置和装饰占位；
- 内置正式中文字体；
- 优化缓存尺寸、图片压缩、动画和首帧性能；
- 建立稳定 Golden。

验收：Linux 基准截图与设计目标一致；Android/iOS 不因字体、SafeArea 或 DPR 发生明显位移。

### 阶段 6：发布加固

- 完成错误埋点/本地日志策略；
- 验证 Android/iOS 局域网权限和 ATS/明文策略；
- 完成真机兼容矩阵、弱网和多客户端测试；
- 检查 App 名称、图标、启动图、版本号、隐私说明；
- 对照 API 文档逐项回归 18 REST + WebSocket。

## 14. 单个 Feature 的标准开发流程

每个功能按以下顺序实施：

1. 从 `mobile-app-api.md` 确认请求、响应、错误和并发语义；
2. 定义不可变 Domain Model；
3. 定义 Repository interface；
4. 定义 DTO 与 JSON fixture，先完成解析测试；
5. 实现/扩展 Service；
6. 实现 Repository 和状态流；
7. 仅在逻辑跨 Repository 或会复用时增加 UseCase；
8. 实现 ViewModel 和命令测试；
9. 实现 View 与 Widget Test；
10. 在 Linux 四个尺寸下拖动窗口检查；
11. 接真实 API smoke test；
12. `format + analyze + test + build linux` 全部通过。

以“调整播放速度”为例：

```text
用户拖动 Slider
  -> ViewModel 只更新 draftSpeed
用户松手/确认
  -> ViewModel.setSpeed()
  -> PlaybackRepository.setSpeed()
  -> ApiService POST /playback/speed
  -> Repository 用响应更新 Playback
  -> ViewModel 发布新的 immutable UI state
  -> View 重绘
```

## 15. 团队约定与完成定义

### 15.1 代码约定

- 禁止 View 中直接 `http.get`、打开 Socket 或读 SharedPreferences；
- 禁止在 `build()` 中启动异步任务；
- 禁止用字符串散落 endpoint 路径；
- 所有 Repository/Service/ViewModel 使用构造函数注入；
- 公共状态只读，不向 View 暴露可修改 List/Map；
- 所有 subscription、Timer、AnimationController 必须有清晰 owner 并在 dispose 时释放；
- 仅捕获能够处理的异常，不写空 `catch`；
- 用户文案集中管理，为后续本地化留入口；
- API 行为以 `mobile-app-api.md` 为准，参考 UI 不得覆盖协议事实。

### 15.2 Feature 完成定义

一个 Feature 只有同时满足以下条件才算完成：

- 正常、加载、空、错误、断线/过期状态齐全；
- API 成功和文档中列出的失败语义均处理；
- ViewModel、Repository 核心逻辑有单元测试；
- 页面有 Widget Test；
- `360 × 800` 与 `390 × 844` 无 overflow；
- 2.0 文字缩放仍能操作；
- Linux 已接 fake server，里程碑已接真实服务；
- Analyze/Test/Build 通过；
- 没有写死正式素材到位后难以替换的结构；
- 文档和代码中的路由/API 映射保持同步。

## 16. 风险与后端演进建议

| 风险 | 当前处理 | 后续建议 |
| --- | --- | --- |
| HTTP/WS 无认证且明文 | 仅可信 LAN/VPN，明确提示 | HTTPS/WSS + 设备配对 token |
| 无设备发现 | 手输 IP/端口 | 定义 mDNS 服务协议或系统 picker |
| 设置无 revision | 编辑冲突提示，最后写入者生效 | ETag/If-Match 或 revision |
| 布局 revision 不做冲突校验 | 检测远端变化但不能阻止覆盖 | 服务端条件更新 |
| 启动 REST 与 WS 非原子 | WS 后后台复核 mutable state | WebSocket 初始全量快照 |
| 播放结束不自动 stopped | UI 位置收敛但保留服务状态 | 服务端发送 finished/stopped 事件 |
| 无统计/宠物 API | V1 不展示虚构功能 | 先定义版本化 API 再开发页面 |
| Linux 与手机字体/SafeArea 差异 | 多画布测试 + 真机门槛 | 内置字体和自动化真机截图 |

## 17. 参考资料

- [Flutter：Architecture recommendations](https://docs.flutter.dev/app-architecture/recommendations)
- [Flutter：Guide to app architecture](https://docs.flutter.dev/app-architecture/guide)
- [Flutter：Adaptive and responsive best practices](https://docs.flutter.dev/ui/adaptive-responsive/best-practices)
- [Flutter：General approach to adaptive apps](https://docs.flutter.dev/ui/adaptive-responsive/general)
- [Android：Local network permission](https://developer.android.com/privacy-and-security/local-network-permission)
- [Android：Network Security Configuration](https://developer.android.com/privacy-and-security/security-config)
- [Apple：Understanding local network privacy](https://developer.apple.com/documentation/technotes/tn3179-understanding-local-network-privacy)
- [Apple：NSAllowsLocalNetworking](https://developer.apple.com/documentation/bundleresources/information-property-list/nsapptransportsecurity/nsallowslocalnetworking)
