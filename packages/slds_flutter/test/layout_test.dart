import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:slds_flutter/slds_flutter.dart';

void main() {
  Future<void> pump(WidgetTester tester, Widget child) async {
    tester.view.physicalSize = const Size(375, 812);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(375, 812),
        builder: (context, _) => SldsTheme(
          data: SldsTokenSet.light(),
          child: MaterialApp(home: Scaffold(body: Center(child: child))),
        ),
      ),
    );
  }

  testWidgets('dialog actions with long labels fit and stay tappable', (
    tester,
  ) async {
    final pressed = <String>[];
    SldsButton action(String label) => SldsButton(
          onPressed: () => pressed.add(label),
          child: Text(label),
        );
    const later = 'Remind me again tomorrow';
    const next = 'Continue to the next step';

    // An overflow fails the test by itself.
    await pump(
      tester,
      SldsDialog(
        title: 'Title',
        message: 'Message',
        secondaryAction: action(later),
        primaryAction: action(next),
      ),
    );
    await tester.tap(find.text(later));
    await tester.tap(find.text(next));
    expect(pressed, [later, next]);
  });

  testWidgets('a long fallback action fits and stays tappable', (tester) async {
    var pressed = 0;
    await pump(
      tester,
      SldsDialog(
        title: 'Title',
        message: 'Message',
        fallbackActionLabel: 'Close this message and go back to the home page',
        onFallbackAction: () => pressed++,
      ),
    );
    await tester.tap(find.byType(SldsButton));
    expect(pressed, 1);
  });

  testWidgets('the whole toggle tap target responds', (tester) async {
    final values = <bool>[];
    await pump(tester, SldsToggle(value: false, onChanged: values.add));
    final area = tester.getRect(find.byType(SldsToggle));
    await tester.tapAt(area.topLeft + const Offset(2, 2));
    await tester.tapAt(area.bottomRight - const Offset(2, 2));
    expect(values, [true, true]);
  });
}
