/// دعم مطوّر التطبيق وذويه مباشرة (ليس تبرعاً خيرياً ولا زكاة).
///
/// ⚠️ سياسات المتاجر: Google Play وApp Store يقيّدان طلب الدعم المالي للمطوّر
/// خارج نظام الدفع الخاص بهما. ابنِ نسخة المتجر بـ
/// `--dart-define=SHOW_WALLET=false` إن لم تتأكد من السماح به.
const bool kShowDeveloperWallet = bool.fromEnvironment(
  'SHOW_WALLET',
  defaultValue: true,
);

/// عنوان استقبال USDT على شبكة Tron (TRC20) فقط.
const String kDeveloperUsdtTrc20 = 'TGuynw2dtArDUizbQ3s6xYzQQNq9ZF27SJ';

const String kDeveloperUsdtQrAsset = 'assets/images/usdt_trc20_qr.png';
