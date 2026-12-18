import 'package:flutter_test/flutter_test.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

const _popover = ValueKey('popover');

/// Opens a popover of [size] from a button in the middle of a phone of 400 by
/// 800 logical pixels.
Future<void> _openPopover(
  WidgetTester tester, {
  required Size size,
  PopoverConstraint heightConstraint = PopoverConstraint.flexible,
}) async {
  tester.view.physicalSize = const Size(400, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ShadcnApp(
      home: Center(
        child: Builder(
          builder: (context) => PrimaryButton(
            onPressed: () => showOverlay<void>(
              context,
              PopoverConfiguration(
                alignment: Alignment.topCenter,
                heightConstraint: heightConstraint,
              ),
              adaptive: false,
              builder: (context) => SizedBox(
                key: _popover,
                width: size.width,
                height: size.height,
              ),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await _settle(tester);
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 25; i++) {
    await tester.pump(const Duration(milliseconds: 40));
  }
}

void main() {
  testWidgets('a popover stays clear of the system bars', (tester) async {
    tester.view.padding = const FakeViewPadding(top: 40, bottom: 48);
    tester.view.viewPadding = const FakeViewPadding(top: 40, bottom: 48);
    await _openPopover(tester, size: const Size(200, 2000));
    final popover = tester.getRect(find.byKey(_popover));
    expect(popover.top, greaterThanOrEqualTo(40));
    expect(popover.bottom, lessThanOrEqualTo(800 - 48));
  });

  testWidgets('an open popover moves out of the way of the keyboard', (
    tester,
  ) async {
    await _openPopover(tester, size: const Size(200, 300));
    tester.view.viewInsets = const FakeViewPadding(bottom: 320);
    await _settle(tester);
    final popover = tester.getRect(find.byKey(_popover));
    expect(popover.bottom, lessThanOrEqualTo(800 - 320));
    expect(popover.height, 300);
  });

  testWidgets('a popover as high as its anchor fits in little room', (
    tester,
  ) async {
    await _openPopover(
      tester,
      size: const Size(200, 300),
      heightConstraint: PopoverConstraint.anchorMinSize,
    );
    tester.view.viewInsets = const FakeViewPadding(bottom: 770);
    await _settle(tester);
    expect(tester.takeException(), isNull);
  });
}
