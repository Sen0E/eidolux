# Eidolux（影光灵宠）

DrumNext 空灵鼓投影的 Flutter 移动控制端。产品与接口基线见
[`docs/mobile-app-development-guide.md`](docs/mobile-app-development-guide.md) 和
[`docs/mobile-app-api.md`](docs/mobile-app-api.md)。

## 当前进度

目前已完成正式视觉素材接入、可交互界面、REST 数据基座与实时同步：

- 设备连接入口与明确标识的界面预览模式；
- 首页、曲库、练习、鼓面、设置五个主页面；
- 手机底部导航与宽屏侧栏导航；
- 六套国风场景背景、五组双态导航图标和按连接/播放状态切换的蓝猫角色素材；
- 背景使用跨平台优化 PNG 打包并按视口限制解码尺寸，透明角色保持 PNG 与原始比例；
- 统一页面标题、区块标题、状态胶囊与半透明纸张面板，让正文层级和山水背景保持一致；
- 手机练习页首屏同时展示鼓面、实时提示与播放控制，宽屏使用完整陪伴控制侧栏；
- 暂无正式封面的乐谱继续使用统一占位，15 音空灵鼓画布保持实时绘制；
- 选曲、筛选、播放控制、进度、倍速、鼓面拖动、尺寸调整与设置草稿交互；
- Android/iOS 局域网声明和 Linux `390 × 844` 默认调试窗口。
- 基于 `http` 的 health、playback、scores、layout 与 projection settings 接入；
- 服务端 15 音布局读取、完整 PUT 保存和恢复默认；
- 播放、暂停、恢复、停止、seek、倍速及切歌控制；
- Domain/Data/UI 分层、Repository 权威状态与 DTO 协议校验。
- WebSocket 全局单连接、sequence 去重、ping/pong 时钟偏移和退避重连；
- `notes.scheduled` 下一音提示与基于服务端 anchor 的平滑播放进度；
- 设备地址持久化、启动自动恢复，以及前后台切换时的连接生命周期管理。
- 布局草稿保存/放弃/reset、本地协议校验，以及远端 revision 冲突选择；
- 鼓面布局同时支持直接拖动和方向摇杆微调，方向键长按可连续移动；
- 完整投影视觉草稿（接近环与低/中/高/中心倍率）、显式保存和远端设置冲突处理；
- 投影倍率会同步反映到练习鼓面，Slider 拖动期间不会连续发送 PUT。

预览数据只用于未连接时演示界面状态，不代表设备返回结果。连接成功后，乐谱、播放、
鼓面和设置均使用服务端权威状态替换本地状态；WebSocket 负责后续广播和时间同步，写操作
仍通过 REST API 完成。

## 运行

项目需要包含 Dart `3.12.2` 或更高版本的 Flutter SDK：

```bash
flutter run -d linux \
  --dart-define=DRUMNEXT_DEFAULT_BASE_URL=http://192.168.1.129:8000
```

首次启动可以输入设备地址并执行真实 health 检查及初始化，或点击“暂不连接，预览界面”
查看无设备 UI。

## 验证

```bash
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
flutter build linux --debug
```

真实设备 REST + WebSocket 冒烟测试：

```bash
flutter test test/data/services/live_api_smoke_test.dart \
  --dart-define=DRUMNEXT_LIVE_TEST_ENDPOINT=192.168.1.129
```
