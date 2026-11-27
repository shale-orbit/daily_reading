# 每日拾光 · Daily Light

一款图文轻阅读 App：每天一张高清风景壁纸 + 一句治愈短句，支持刷新换内容、保存带文案的图文卡片、回看历史。

- 运行平台：Android（已在 vivo V2405A / Android 16 真机验证）
- 图片来源：Unsplash API（`/search/photos`）
- 短句来源：内置 100 条（`assets/quotes.json`），10 个标签各 10 条

## 下载方式

**方式一：扫码打开下载页（推荐手机用户）**

<img src="docs/download-qr.jpg" width="180" />

用手机扫码（或电脑访问 <https://shale-orbit.github.io/daily_reading/>）打开应用演示站，点页面上「下载安卓安装包（推荐）」即可下载 arm64 版本；站内还能先看真机截图与功能介绍，再决定要不要装。

**方式二：GitHub Releases（适合自选架构）**

进入 [Releases 页面](https://github.com/shale-orbit/daily_reading/releases)，在最新版本的 Assets 里下载对应 APK：`arm64-v8a` 适用于绝大多数手机，`armeabi-v7a` 给较老的 32 位设备，`x86_64` 给模拟器；历史版本也都在这里保留。

## 真机演示

<table>
  <tr>
    <th width="50%">1. 首页：全屏壁纸 + 毛玻璃短句卡</th>
    <th width="50%">2. 换一张：刷新为新图新句</th>
  </tr>
  <tr>
    <td><img src="docs/screenshots/01-home.jpg" width="100%" /></td>
    <td><img src="docs/screenshots/02-refresh.jpg" width="100%" /></td>
  </tr>
  <tr>
    <td valign="top">打开即展示当天的一期内容：顶部是日期胶囊「2026.11.27 · 星期五 · 第 331 期」，底部毛玻璃卡片内是当日短句与标签，图片下方按 Unsplash 要求展示摄影署名（可点击跳转摄影师主页）。短句主题「星空」、期号 <code>NO.331</code> 均来自内置短句库与「当年第几天」的计算，同一天多次打开内容保持一致。</td>
    <td valign="top">点「换一张」（或下拉刷新）会异步请求下一张照片并随机换一句短句，短句主题从「星空」变成「出发」。<br><br>刷新过程的体验细节：<br>• 新图下载期间，先显示上一张照片垫底，再铺一层模糊缩略图，随后高清图淡入替换，全程不会出现纯色块；<br>• 底部状态文字在加载期间显示「正在加载高清大图…」，加载完成后恢复为操作提示；<br>• 图片下载失败时显示「图片没加载出来 · 点此重试」，点击会清除该图缓存并重新请求。</td>
  </tr>
</table>

<table>
  <tr>
    <th width="50%">3. 历史图文：离线回看往期</th>
    <th width="50%">4. 保存图文：合成为一张带文案的卡片</th>
  </tr>
  <tr>
    <td><img src="docs/screenshots/03-history.jpg" width="100%" /></td>
    <td><img src="docs/screenshots/04-save-card.jpg" width="100%" /></td>
  </tr>
  <tr>
    <td valign="top">「查看历史」进入归档页，按日期倒序列出最近 30 期，每期显示缩略图、日期、星期、期号、短句与标签；数据全部来自本地缓存，断网也能翻看。顶部「清空」带二次确认。</td>
    <td valign="top">点「保存图文」会用 Canvas 把壁纸与短句合成为 1080×1440 的卡片，卡片上带短句、期号、品牌行与 <code>Photo by ... on Unsplash</code> 署名；弹窗内可先预览，确认后写入系统相册「每日拾光」文件夹。首次保存会请求相册权限。</td>
  </tr>
</table>

## 网络访问与异步交互

### 一、网络访问

| 位置 | 用到的网络能力 |
| --- | --- |
| `lib/services/unsplash_service.dart` | 用 `package:http` 发起 HTTPS 请求调用 Unsplash REST API：`GET /search/photos`，通过请求头 `Authorization: Client-ID <Access Key>` 鉴权，`Accept-Version: v1` 指定接口版本，Query 参数控制关键词、竖屏方向、`per_page` 与随机 `page` |
| 同上（`triggerDownload`） | 用户保存图片时向 Unsplash 的 `download_location` 再发一次 GET，满足官方「下载需上报」的调用规范 |
| 同上（`_withOptions`） | 按宽度/质量/格式拼装 CDN 图片地址，背景图用 WebP 900 宽（约 75KB），卡片图用 JPEG 1080 宽，减少移动网络下载量 |
| `lib/pages/home_page.dart` | `cached_network_image` 负责壁纸的 HTTP 下载与磁盘缓存；`precacheImage` 在后台预取队列中的图片，点击刷新时直接命中缓存 |
| `lib/widgets/glass_quote_card.dart` | `url_launcher` 调用系统浏览器打开摄影师主页（跨应用跳转） |

网络异常处理：对 `401 / 403 / 非 200` 状态码分别给出「Key 无效 / 请求过于频繁 / 服务异常」的中文提示，并捕获 `TimeoutException`（20 秒超时）、`SocketException`、`http.ClientException`（断网）统一转换成用户可读的文案，写入页面顶部的错误横幅。

### 二、异步交互

1. **async / await 串联的多步流程**
   - 启动：`_bootstrap()` → 读取本地历史（`SharedPreferences`）→ 若当天已有内容直接展示，否则进入取图流程；
   - 刷新：`_fetch()` → `await` 取短句（`rootBundle` 加载 JSON）→ `await` 取图片元数据 → `await` 写入本地缓存 → `setState` 更新界面。
   - 保存：下载卡片底图 → Canvas 合成为 PNG → `await` 请求相册权限（`Gal.hasAccess` / `requestAccess`）→ `await Gal.putImageBytes` 写入相册 → 上报下载事件。
2. **加载状态机**：`_loading`、`_error`、`_imageReady`、`_entry` 四个状态驱动首屏骨架、刷新按钮转圈、错误横幅、底部加载提示，避免重复点击（加载中按钮置灰）。
3. **非阻塞预取**：`precacheImage` 与 `Future.delayed(6s)` 在后台执行，不阻塞当前渲染；当前图渲染完成后（`imageBuilder` 回调）再启动下一张的预取，避免抢带宽。
4. **本地队列消费**：一次接口请求取回 24 张照片，之后点「换一张」直接从内存队列取，不再发请求，兼顾体验与 API 配额（Unsplash Demo 限额 50 次/小时）。
5. **帧回调里更新状态**：图片真正解码完成时通过 `addPostFrameCallback` 修改 `_imageReady`，规避在 `build` 期间调用 `setState`。
6. **异常兜底**：所有网络调用均包裹在 `try/catch` 中，失败时保留上一次内容并提示，不清空界面。

## 功能清单

- 每天自动展示一张风景壁纸 + 一句治愈短句（按当年第几天固定）
- 点按「换一张」或下拉刷新，换图换句，短句尽量不与当前重复
- 保存图文：壁纸 + 短句合成 1080×1440 卡片，存入系统相册「每日拾光」
- 历史图文：本地保留最近 30 期，可离线回看、可清空
- 摄影署名与 Unsplash 来源链接
- 深色沉浸式界面：全屏壁纸、上下渐隐遮罩、毛玻璃卡片、衬线标题

## 技术栈

| 分类 | 技术 |
| --- | --- |
| 语言 / 框架 | Dart 3.13 · Flutter 3.47（Material 3，仅 Android） |
| 状态管理 | `StatefulWidget` + `setState` |
| 网络 | `http` 调用 Unsplash REST API |
| 图片 | `cached_network_image` 下载与缓存；`dart:ui` Canvas 合成卡片 |
| 本地存储 | `shared_preferences` 保存历史 |
| 系统能力 | `gal` 写相册；`url_launcher` 打开摄影师主页 |
| 视觉 | `BackdropFilter` 毛玻璃、三层图片过渡、渐隐遮罩 |
| 质量 | `flutter_lints` 静态检查、`flutter_test` 单元测试、Gradle 分 ABI 构建 |

代码分层：`config` → `models` → `services` → `pages` / `widgets`，界面不直接写网络与存储逻辑。

## 运行

```bash
flutter pub get
flutter run                       # 连接真机或模拟器
flutter build apk --release --split-per-abi   # 产物在 build/app/outputs/flutter-apk/
```

> 若项目在 D 盘而 Pub 缓存在 C 盘，`android/gradle.properties` 需保留 `kotlin.incremental=false`，否则 Kotlin 增量编译会因跨盘符报错。

## 目录结构

```
lib/
├── main.dart                 # 入口，注册主题与首页
├── app_theme.dart            # 配色与字体样式
├── config/api_config.dart    # Unsplash Key、搜索关键词、尺寸与相册名
├── models/daily_entry.dart   # 一期内容模型（期号/日期/序列化）
├── pages/
│   ├── home_page.dart        # 首页：壁纸、短句卡、刷新与预取
│   ├── history_page.dart     # 历史列表
│   └── history_detail_page.dart
├── services/
│   ├── unsplash_service.dart # Unsplash 接口与图片地址拼装
│   ├── quote_service.dart    # 短句读取与随机取句
│   ├── storage_service.dart  # 本地历史缓存
│   └── card_composer.dart    # Canvas 合成 1080×1440 卡片
└── widgets/
    ├── glass_quote_card.dart # 毛玻璃短句卡与署名行
    ├── save_card_dialog.dart # 保存预览弹窗
    └── soft_action_button.dart
assets/quotes.json            # 内置 100 条治愈短句
docs/screenshots/             # 真机演示截图
test/daily_entry_test.dart    # 期号、日期格式、序列化单元测试
```

## 说明

- 图片版权归 Unsplash 及其摄影师所有，App 内已展示署名与来源链接，仅用于学习与演示。
- Unsplash Demo 应用限额 50 次/小时，正常使用（每次换图只消耗队列）够用；若提示请求过于频繁，等一小时或换一个 Access Key。
- `lib/config/api_config.dart` 中的 Access Key 为演示用明文配置，正式发布建议改为 `--dart-define` 注入。
