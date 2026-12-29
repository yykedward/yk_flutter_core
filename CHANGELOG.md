## 0.0.22

* FEAT: add YkFileCacheManager — 基于 URL 的文件缓存，命中临时目录 `file_cache/` 直接读取，未命中通过 http 下载后落盘；提供 `getFileData` / `cachePath` / `getCacheDirPath`，并通过 barrel 公开导出
* FIX: YkFileCacheManager 增加错误处理 — 下载失败、状态码非 200、Web 平台均返回 null 并通过 `YkLog.error` 记录；修复写文件未 await 的问题
* REFACTOR: YkFileManager、YkPermissionManager 从 `src/services/` 移至 `src/managers/`（barrel 导出路径同步更新，对外 API 不变）
* CHORE: 收紧 http 约束（`any` → `^0.13.6`）

## 0.0.21

* FIX: 放宽 device_info_plus 约束（^9.0.2 → '>=9.0.2 <14.0.0'），解决与其他依赖 win32 ^6 的插件（如 flutter_ume_kit_console_plus 5.3 引入的 share_plus ^13）的版本冲突

## 0.0.20

* FIX: YkDigLogUtil 串行扫描和上传日志，避免并发重复上传；上传或文件操作异常后保留归档并允许后续重试
* FIX: archiveAndUpload 等待待处理日志和文件写入完成，避免归档正在写入的文件；快速轮转使用微秒时间戳命名，避免覆盖归档
* TEST: 新增日志并发上传、异常重试、活动文件保护和快速轮转回归测试
* FIX: change intl 0.20.3

## 0.0.18

* FEAT: YkLog.init 改为异步 — YkLogDelegate 新增 `Future init()`，YkLog.init 返回 Future 并透传 delegate 初始化结果
* FIX: barrel 补充导出 YkPayWidget、YkWebWidget（0.0.17 新增但未导出），并统一 export 排序
* CHORE: 格式化 YkEmptyWidget、YkLoadingWidget（无功能变化）

## 0.0.17

* FEAT: add YkPayWidget — delegate 模式支付组件，泛型支持自定义支付类型
* FEAT: add YkWebWidget — 基于 webview_flutter 封装的网页组件，自带顶部加载进度条，支持 YkWebViewConfig 全局配置（UA 定制、外部跳转拦截、进度条颜色）与 YkWebWidgetController（JS 通道注册、加载控制）

## 0.0.16

* FEAT: add YkLogWriter, YkClickWidget, YkEmptyWidget, YkFutureWidget, YkLoadingWidget, YkTextWidget to barrel export

## 0.0.15

* REFACTOR: restructure lib/ into src/ with modular subdirectories (managers/services/logging/core/extensions/widgets)
* REFACTOR: split YkDigLogUtil - extract YkLogWriter for file I/O concerns
* REFACTOR: rename YKNotificationCenter → YkNotificationCenter for consistent naming
* FIX: add kIsWeb guard to YkPermission.check()
* FIX: await delegate calls in YkLog.log() and YkLog.error()
* FIX: add dispose() to YkNotificationCenter for StreamController cleanup
* FIX: deepCopy() returns original value instead of null for unsupported types
* FIX: replace deprecated textScaleFactor with textScaler in YkTextWidget
* CHORE: remove empty yk_material.dart and unused imports
* TEST: add 30 unit tests covering extensions, managers, logging, and widgets

## 0.0.14

* ADD: YkState abstract class with didDispose lifecycle flag
* REFACTOR: YkClickWidget extends YkState instead of State
* REFACTOR: YkCoreInfo.token and YkCoreInfo.config replace async getCoreToken()/getConfig()
* REMOVE: yk_widget.dart widget barrel file (widgets now imported individually)
* FIX: remove yk_widget.dart export from yk_flutter_core.dart barrel

## 0.0.12

* FEAT: YkFutureWidget add emptyWidget & loadingWidget

## 0.0.12

* FIX: getCoreToken & getConfig
* ADD: YkEmptyWidget

## 0.0.11

* ADD: yk supabase manager
* ADD: yk log

## 0.0.10

* FIX: add text widget

## 0.0.9

* FIX: fix warning

## 0.0.8

* ADD: YkDigLogUtil
* ADD: YKNotificationCenter
* FEAT：change get token action name

## 0.0.7

* ADD: YkClickWidget
* ADD: YkLoadingWidget

## 0.0.6

* FEAT: fix debug target

## 0.0.5

* FIX: all util kIsWeb

## 0.0.4

* FEAT: add YkActionManager and token

## 0.0.3

* FEAT: add YkPermission

## 0.0.2

* FEAT: optimized code

## 0.0.1

* TODO: Add YkFileManager
