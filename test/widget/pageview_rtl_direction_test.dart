import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// يتحقق من سلوك شاشة المصحف المطلوب: السحب من اليمين إلى اليسار ينقل إلى
/// السورة التالية، والعكس إلى السابقة. في واجهة RTL يضع PageView الصفحة
/// التالية على يسار الحالية، فيصبح السحب نحو اليمين هو «التالي» افتراضياً،
/// ويحتاج الاتجاه المطلوب إلى `reverse: true`.
void main() {
  testWidgets('RTL PageView: drag left = next, drag right = previous', (
    tester,
  ) async {
    final controller = PageController(initialPage: 1);
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.rtl,
        child: PageView.builder(
          controller: controller,
          reverse: true,
          itemCount: 5,
          itemBuilder: (_, i) => Center(child: Text('p$i')),
        ),
      ),
    );

    await tester.drag(find.byType(PageView), const Offset(-600, 0));
    await tester.pumpAndSettle();
    expect(controller.page, 2.0);

    await tester.drag(find.byType(PageView), const Offset(600, 0));
    await tester.pumpAndSettle();
    expect(controller.page, 1.0);
  });
}
