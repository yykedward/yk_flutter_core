# yk_flutter_core

Flutter 核心工具库，提供文件管理、权限处理、动作路由、日志系统、通知中心和可复用 UI 组件。

[English](README.md) | [中文](README_zh.md)

## 安装

```yaml
dependencies:
  yk_flutter_core: ^0.0.22
```

## 快速开始

```dart
import 'package:yk_flutter_core/yk_flutter_core.dart';
```

所有类通过 barrel 统一导出。

## 模块

### YkFileManager

跨平台文件操作。所有方法在 Web 环境返回 false/null。

```dart
await YkFileManager.save(bytes: data, filePath: '/path/to/file');
final bytes = await YkFileManager.getData(path: '/path/to/file');
final exists = await YkFileManager.exists(path: '/path/to/file');
await YkFileManager.deleteFile(path: '/path/to/file');
```

### YkFileCacheManager

基于 URL 的文件缓存。文件缓存在临时目录下的 `file_cache/`，命中则直接读取，未命中则通过 http 下载后落盘并返回。下载失败或状态码非 200 时通过 `YkLog.error` 记录并返回 null；Web 平台直接返回 null。

```dart
final cache = YkFileCacheManager.getInstance();
final bytes = await cache.getFileData('https://example.com/anim.svga'); // 失败为 null
final path = await cache.cachePath('https://example.com/anim.svga'); // 本地缓存路径
```

### YkPermission

统一权限请求，Android 相册权限 SDK 版本自适应，Web 平台自动返回 false。

```dart
final granted = await YkPermission.check(
  type: YkPermissionType.camera,
  onDenied: (openSettings) async {
    await openSettings();
    return false;
  },
);
// 支持类型: mic, camera, photo, notification, file
```

### YkActionManager

集中式动作注册与执行。支持 code 和 inApp 两级路由。

```dart
YkActionManager.instance.registerCodeAction('login', (data) async {
  return 'result';
});
final result = await YkActionManager.instance.executeAction('login', payload);

YkActionManager.instance.onError = (error) async {
  print('Action error: $error');
};
```

### YkLog

委托模式日志，调试模式自动回退到 `dart:developer`。`init` 为异步，delegate 可实现 `init()` 完成自身初始化。

```dart
class MyLogger with YkLogDelegate {
  Future init() async {}                // 可选的 delegate 初始化
  Future log(String msg) async => print(msg);
  Future error(String msg) async => print(msg);
}

await YkLog.init(delegate: MyLogger());
await YkLog.log(msg: 'App started');
```

### YkDigLogUtil

持久化日志，支持文件轮转（默认 5KB）、归档和上传。`archiveAndUpload()` 会等待待处理日志写入完成，并串行处理归档文件；上传回调返回 false 或抛出异常时，归档会保留供下次重试。

```dart
await YkDigLogUtil.setup(delegate: YkDigLogUtilDelegate(
  setup: () async {},
  handleData: (event, title, params) async => '$title: $params',
  uploadCallBack: (data) async {
    // 上传成功返回 true；返回 false 或抛出异常会保留归档。
    return true;
  },
  // 路径需以路径分隔符结尾。
  saveDocumentPath: () async => '/logs/',
));

YkDigLogUtil.addLog(event: 'click', title: 'Button', params: {'id': 1});
await YkDigLogUtil.archiveAndUpload();
```

### YkNotificationCenter

观察者模式事件总线，基于 `StreamController.broadcast`。

```dart
final sub = YkNotificationCenter.instance.addObserver('event', (n) {
  print(n.object);
});

YkNotificationCenter.instance.post('event', object: data, userInfo: {'key': 'v'});
sub.cancel();
YkNotificationCenter.instance.dispose(); // 释放 StreamController
```

### YkCoreInfo

全局配置单例：主题色、加载/空状态组件、运行时 token/config。

```dart
YkCoreInfo.mainColor = Color(0xFFFFC016);
final token = YkCoreInfo.instance.token;
YkCoreInfo.loadingWidget = MyCustomLoadingWidget();
```

### YkCoreExtension

Dart 扩展方法。

```dart
1640995200000.formatTime();                // "2022-01-01 00:00:00"
'1640995200000'.formatTime();              // 字符串时间戳 → 格式化
DateTime.now().formatTime();               // DateTime → 格式化
originalMap.deepCopy();                    // Map/List 深拷贝，其他类型返回原值
```

### YkWebWidget

基于 webview_flutter 封装的网页组件，自带顶部加载进度条。

```dart
// App 启动时全局配置一次
YkWebViewConfig.instance
  ..userAgentCallback = (ua) => '$ua ykApp'
  ..externalNavigationCallback = (uri) => launchExternal(uri); // 支付宝等外部跳转

final controller = YkWebWidgetController();
controller.registerJsHandler('appBridge', (message, reply) async {
  reply('window.onBridgeResult("ok")'); // 回调 H5
});

YkWebWidget(
  url: 'https://example.com',
  controller: controller,
  onPageFinished: (url) {},
);
// controller.loadUrl(...) / reload() / evaluate(...) / goBack() 可在挂载后控制加载
```

### YkPayWidget

delegate 模式支付组件，泛型支持自定义支付类型。

```dart
class MyPayDelegate<T> with YkPayWidgetDelegate<T> {
  Future init() async {}                                  // 初始化支付渠道
  Widget getMainWidget() => OrderInfoWidget();
  YkPayTypeWidgetDelegate getTypeWidget() => PayTypeListWidget();
  Widget getBottomPay(Function() payCallBack) => PayButton(onTap: payCallBack);
  Future createOrder(T type) async {}                     // 创建订单并发起支付
}

YkPayWidget(delegate: MyPayDelegate()); // 初始化期间展示 loading，可自定义 loadingWidget / errorWidget
```

### UI 组件

| 组件 | 说明 |
|------|------|
| `YkClickWidget` | 防重复点击，可配置间隔（默认 1000ms），支持 onDoubleTap |
| `YkFutureWidget<T>` | FutureBuilder 封装，自动处理 loading/empty 状态，回退到 YkCoreInfo 默认值 |
| `YkLoadingWidget` | 统一加载指示器，可选文本 |
| `YkEmptyWidget` | 统一空状态组件，可选文本 |
| `YkTextWidget` | Text 子类，支持自定义 fontFamily |
| `YkWebWidget` | WebView 网页组件，自带进度条，支持 JS 通道与 UA 定制 |
| `YkPayWidget<T>` | 支付组件，delegate 模式组装主内容、支付类型与支付按钮 |

## 架构

```
lib/
├── yk_flutter_core.dart          ← barrel
└── src/
    ├── managers/   YkActionManager, YkNotificationCenter, YkFileManager, YkFileCacheManager, YkPermissionManager
    ├── services/   YkDigLogUtil, YkLogWriter
    ├── logging/    YkLog
    ├── core/       YkCoreInfo, YkState
    ├── extensions/ YkCoreExtension
    └── widgets/    YkClickWidget, YkFutureWidget, ...
```

**设计模式**：核心类使用单例（`static final instance`），日志系统使用委托模式（mixin/class），所有 I/O 模块包含 `kIsWeb` 守卫。

## License

MIT
