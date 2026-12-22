import 'package:flutter_test/flutter_test.dart';
import 'package:murattel_qoraan_app/core/data/developer_support.dart';

/// يحرس العنوان من أي تعديل غير مقصود: أي حرف خاطئ يعني ضياع أموال.
void main() {
  test('USDT TRC20 address is exactly the one the developer provided', () {
    expect(kDeveloperUsdtTrc20, 'TGuynw2dtArDUizbQ3s6xYzQQNq9ZF27SJ');
    expect(kDeveloperUsdtTrc20.length, 34);
    expect(kDeveloperUsdtTrc20.startsWith('T'), isTrue);
  });
}
