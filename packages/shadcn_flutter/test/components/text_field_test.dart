import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../test_helper.dart';

void main() {
  group('the controller of a TextField', () {
    testWidgets('is let go when the field goes away', (tester) async {
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      final reportedTexts = <String>[];
      await tester.pumpWidget(
        SimpleApp(
          child: TextField(
            controller: controller,
            onChanged: reportedTexts.add,
          ),
        ),
      );

      controller.text = 'while it is there';
      await tester.pumpWidget(const SimpleApp(child: SizedBox()));
      controller.text = 'after it is gone';

      expect(reportedTexts, ['while it is there']);
    });

    testWidgets('may be disposed before the field goes away', (tester) async {
      final controller = TextEditingController();
      await tester.pumpWidget(
        SimpleApp(child: TextField(controller: controller)),
      );

      controller.dispose();
      await tester.pumpWidget(const SimpleApp(child: SizedBox()));

      expect(tester.takeException(), isNull);
    });
  });

  group('the Tab key', () {
    late FocusNode firstField;
    late FocusNode button;
    late FocusNode lastField;

    setUp(() {
      firstField = FocusNode();
      button = FocusNode();
      lastField = FocusNode();
    });

    tearDown(() {
      firstField.dispose();
      button.dispose();
      lastField.dispose();
    });

    Future<void> pumpFields(
      WidgetTester tester, {
      required InputFeature feature,
      bool skipsFeatures = false,
    }) async {
      await tester.pumpWidget(
        SimpleApp(
          child: Column(
            children: [
              TextField(
                focusNode: firstField,
                skipInputFeatureFocusTraversal: skipsFeatures,
                features: [feature],
              ),
              TextField(focusNode: lastField),
            ],
          ),
        ),
      );
    }

    Widget buildButton() {
      return IconButton.text(
        focusNode: button,
        icon: const Icon(LucideIcons.x),
        onPressed: () {},
      );
    }

    Future<void> pressTab(WidgetTester tester) async {
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
    }

    Future<void> pressShiftTab(WidgetTester tester) async {
      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await tester.pump();
    }

    testWidgets('goes from a trailing button to the next field and back', (
      tester,
    ) async {
      await pumpFields(tester, feature: InputFeature.trailing(buildButton()));
      firstField.requestFocus();
      await tester.pump();

      await pressTab(tester);
      expect(button.hasPrimaryFocus, isTrue);
      await pressTab(tester);
      expect(lastField.hasPrimaryFocus, isTrue);

      await pressShiftTab(tester);
      expect(button.hasPrimaryFocus, isTrue);
      await pressShiftTab(tester);
      expect(firstField.hasPrimaryFocus, isTrue);
    });

    testWidgets('goes from a leading button to its field', (tester) async {
      await pumpFields(tester, feature: InputFeature.leading(buildButton()));
      button.requestFocus();
      await tester.pump();

      await pressTab(tester);

      expect(firstField.hasPrimaryFocus, isTrue);
    });

    testWidgets('passes an icon that cannot be pressed', (tester) async {
      await pumpFields(
        tester,
        feature: const InputFeature.trailing(Icon(LucideIcons.search)),
      );
      firstField.requestFocus();
      await tester.pump();

      await pressTab(tester);

      expect(lastField.hasPrimaryFocus, isTrue);
    });

    testWidgets('skips the buttons of a field that asks for it', (
      tester,
    ) async {
      await pumpFields(
        tester,
        feature: InputFeature.trailing(buildButton()),
        skipsFeatures: true,
      );
      firstField.requestFocus();
      await tester.pump();

      await pressTab(tester);

      expect(lastField.hasPrimaryFocus, isTrue);
    });
  });

  testWidgets('the placeholder labels the text and not the features', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      const SimpleApp(
        child: TextField(
          placeholder: Text('Amount'),
          features: [InputFeature.trailing(Text('EUR'))],
        ),
      ),
    );

    expect(
      tester.getSemantics(find.text('Amount')),
      isSemantics(label: 'Amount', isTextField: true),
    );
    expect(
      tester.getSemantics(find.text('EUR')),
      isSemantics(label: 'EUR', isTextField: false),
    );
    semantics.dispose();
  });
}
