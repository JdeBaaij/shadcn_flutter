import 'package:flutter_test/flutter_test.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../test_helper.dart';

void main() {
  group('DatePicker', () {
    testWidgets('renders with initial value', (tester) async {
      final date = DateTime(2023, 1, 1);
      await tester.pumpWidget(
        SimpleApp(
          child: DatePicker(value: date, onChanged: (value) {}),
        ),
      );

      expect(find.byType(DatePicker), findsOneWidget);
      expect(find.text('January 1, 2023'), findsOneWidget);
    });

    testWidgets('shows placeholder when value is null', (tester) async {
      await tester.pumpWidget(
        SimpleApp(
          child: DatePicker(
            value: null,
            onChanged: (value) {},
            placeholder: const Text('Select Date'),
          ),
        ),
      );

      expect(find.text('Select Date'), findsOneWidget);
    });

    testWidgets('marks today in the calendar', (tester) async {
      await tester.pumpWidget(
        SimpleApp(
          child: DatePicker(
            value: null,
            onChanged: (value) {},
            theme: DatePickerTheme(mode: PromptMode.dialog),
            placeholder: const Text('Pick Date'),
          ),
        ),
      );
      await tester.tap(find.text('Pick Date'));
      await tester.pumpAndSettle();

      final today = find.byWidgetPredicate(
        (widget) =>
            widget is CalendarItem && widget.type == CalendarItemType.today,
      );
      expect(today, findsOneWidget);
      expect(
        find.descendant(
          of: today,
          matching: find.text('${DateTime.now().day}'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('opens picker on tap', (tester) async {
      await tester.pumpWidget(
        SimpleApp(
          child: DatePicker(
            value: null,
            onChanged: (value) {}, // Use dialog for easier testing,
            theme: DatePickerTheme(mode: PromptMode.dialog),
          ),
        ),
      );

      await tester.tap(find.byType(DatePicker));
      await tester.pumpAndSettle();

      expect(find.byType(DatePickerDialog), findsOneWidget);
    });
  });

  group('ControlledDatePicker', () {
    testWidgets('works with controller', (tester) async {
      final date = DateTime(2023, 1, 1);
      final controller = DatePickerController(date);

      await tester.pumpWidget(
        SimpleApp(child: ControlledDatePicker(controller: controller)),
      );

      expect(find.text('January 1, 2023'), findsOneWidget);

      controller.value = DateTime(2023, 2, 1);
      await tester.pump();

      expect(find.text('February 1, 2023'), findsOneWidget);
    });

    testWidgets('works with initialValue', (tester) async {
      final date = DateTime(2023, 1, 1);
      await tester.pumpWidget(
        SimpleApp(child: ControlledDatePicker(initialValue: date)),
      );

      expect(find.text('January 1, 2023'), findsOneWidget);
    });
  });
}
