abstract final class AppRoutes {
  static const home = '/';
  static const login = '/login';
  static const splash = '/splash';
  static const _productSegment = 'product';
  static const productDetail = '$_productSegment/:id';
  static const cartSegment = 'cart';
  static const cart = '/$cartSegment';
  static const checkoutSegment = 'checkout';
  static const checkout = '/$checkoutSegment';
  static const orderSuccessSegment = 'order-success';
  static const orderSuccess = '/$orderSuccessSegment';
  static const favoritesSegment = 'favorites';
  static const favorites = '/$favoritesSegment';
  static const settingsSegment = 'settings';
  static const settings = '/$settingsSegment';

  static String productPath(int id) => '/$_productSegment/$id';

  static const showcase = '/showcase';
}
