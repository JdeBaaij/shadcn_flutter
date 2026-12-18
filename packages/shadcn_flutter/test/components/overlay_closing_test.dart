import 'package:flutter_test/flutter_test.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

/// Shows a button that opens [configuration] with [content], opens it and
/// returns its completer.
Future<OverlayCompleter<String?>> _open(
  WidgetTester tester,
  OverlayConfiguration configuration,
  WidgetBuilder content,
) async {
  late OverlayCompleter<String?> opened;
  await tester.pumpWidget(
    ShadcnApp(
      home: DrawerOverlay(
        child: Center(
          child: Builder(
            builder: (context) => PrimaryButton(
              onPressed: () => opened = showOverlay<String>(
                context,
                configuration,
                adaptive: false,
                builder: content,
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await _settle(tester);
  return opened;
}

/// Pumps long enough for every overlay animation. An open popover keeps
/// asking for frames, so pumpAndSettle would never return.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 25; i++) {
    await tester.pump(const Duration(milliseconds: 40));
  }
}

const _popover = PopoverConfiguration(alignment: Alignment.topCenter);
const _sheet = SheetConfiguration(draggable: true);

void main() {
  for (final (name, configuration) in [
    ('popover', _popover),
    ('sheet', _sheet),
  ]) {
    testWidgets('a double tap runs an item of a $name once', (tester) async {
      var runs = 0;
      await _open(
        tester,
        configuration,
        (context) => GhostButton(
          onPressed: () {
            runs++;
            closeOverlay<String>(context, 'picked');
          },
          child: const Text('item'),
        ),
      );
      final position = tester.getCenter(find.text('item'));
      await tester.tapAt(position);
      await tester.pump(const Duration(milliseconds: 40));
      await tester.tapAt(position);
      await _settle(tester);
      expect(tester.takeException(), isNull);
      expect(runs, 1);
      expect(find.text('item'), findsNothing);
    });

    testWidgets('closing a $name twice keeps the first result', (tester) async {
      late BuildContext content;
      final overlay = await _open(tester, configuration, (context) {
        content = context;
        return const SizedBox(height: 200, child: Text('content'));
      });
      closeOverlay<String>(content, 'first');
      closeOverlay<String>(content, 'second');
      await _settle(tester);
      expect(tester.takeException(), isNull);
      expect(await overlay.future, 'first');
    });
  }

  testWidgets('a popover can be closed at once while it is closing', (
    tester,
  ) async {
    final overlay = await _open(
      tester,
      _popover,
      (context) => const Text('content'),
    );
    overlay.close();
    await tester.pump(const Duration(milliseconds: 20));
    overlay.close(true);
    overlay.close();
    await tester.pump();
    expect(find.text('content'), findsNothing);
    expect(overlay.isAnimationCompleted, isTrue);
    await _settle(tester);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a popover opens and closes in the durations it is given', (
    tester,
  ) async {
    final overlay = await _open(
      tester,
      _popover.copyWith(
        showDuration: () => const Duration(milliseconds: 800),
        dismissDuration: () => const Duration(milliseconds: 80),
      ),
      (context) => const Text('content'),
    );
    overlay.close();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));
    await tester.pump();
    expect(find.text('content'), findsNothing);
  });

  testWidgets('a drag that is going on does not stop a sheet from closing', (
    tester,
  ) async {
    late BuildContext sheet;
    await _open(tester, _sheet, (context) {
      sheet = context;
      return const SizedBox(height: 300, child: Text('content'));
    });
    final gesture = await tester.startGesture(
      tester.getCenter(find.text('content')),
    );
    await gesture.moveBy(const Offset(0, 30));
    await tester.pump();
    closeOverlay<String>(sheet);
    await tester.pump(const Duration(milliseconds: 40));
    for (var i = 0; i < 5; i++) {
      await gesture.moveBy(const Offset(0, -10));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await gesture.up();
    await _settle(tester);
    expect(find.text('content'), findsNothing);
  });

  testWidgets('a quick flick closes a sheet that is mostly open', (
    tester,
  ) async {
    await _open(
      tester,
      _sheet,
      (context) => const SizedBox(height: 400, child: Text('content')),
    );
    await tester.flingFrom(
      tester.getCenter(find.text('content')),
      const Offset(0, 100),
      1500,
    );
    await _settle(tester);
    expect(find.text('content'), findsNothing);
  });

  testWidgets('a slow short drag leaves a sheet open', (tester) async {
    await _open(
      tester,
      _sheet,
      (context) => const SizedBox(height: 400, child: Text('content')),
    );
    await tester.timedDragFrom(
      tester.getCenter(find.text('content')),
      const Offset(0, 100),
      const Duration(seconds: 1),
    );
    await _settle(tester);
    expect(find.text('content'), findsOneWidget);
  });
}
