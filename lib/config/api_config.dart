/// 全局配置：Unsplash 开发者应用的配置项集中在这里。
class ApiConfig {
  ApiConfig._();

  /// Unsplash Access Key（Client ID），只用于 Public 数据读取。
  static const String unsplashAccessKey =
      'xRChYnE7hE7GcOdV9j-HwK93Vw03lafJPhFISbiSHm4';

  static const String unsplashBaseUrl = 'https://api.unsplash.com';

  /// 风景类关键词（搜索接口用，空格分隔）。
  static const String searchQuery = 'landscape nature mountain sea sunset forest';

  /// 每次批量取图数量，取一次可以连续换很多张。
  static const int photosPerBatch = 24;

  /// 搜索接口随机页码上限，页码越大越不容易重复。
  static const int searchMaxPage = 8;

  /// 首页背景图宽度与质量：越小加载越快，900 宽在手机屏幕上仍然清晰。
  static const int bgImageWidth = 900;
  static const int bgImageQuality = 72;

  static const String appName = '每日拾光';
  static const String albumName = '每日拾光';

  /// 历史最多保留的天数。
  static const int historyLimit = 30;

  /// 合成卡片尺寸。
  static const int cardWidth = 1080;
  static const int cardHeight = 1440;
}
