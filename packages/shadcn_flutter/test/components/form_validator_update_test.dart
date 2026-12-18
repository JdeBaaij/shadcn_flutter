import 'package:flutter_test/flutter_test.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

/// Pumps a form with one filled in field whose validator follows [validator].
Future<BuildContext> _pumpForm(
  WidgetTester tester,
  FormController controller,
  ValueNotifier<Validator<String>?> validator,
) async {
  late BuildContext inForm;
  await tester.pumpWidget(
    ShadcnApp(
      home: Scaffold(
        child: Form(
          controller: controller,
          child: ValueListenableBuilder(
            valueListenable: validator,
            builder: (context, validator, _) {
              inForm = context;
              return FormField<String>(
                key: const FormKey<String>('name'),
                label: const Text('Name'),
                validator: validator,
                child: const TextField(initialValue: 'value'),
              );
            },
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return inForm;
}

ValidatorBuilder<String> _always(String? message) {
  return ValidatorBuilder<String>(
    (value) => message == null
        ? null
        : InvalidResult(message, state: FormValidationMode.submitted),
  );
}

void main() {
  testWidgets('a submit uses the validator of the last rebuild', (
    tester,
  ) async {
    final controller = FormController();
    final validator = ValueNotifier<Validator<String>?>(_always(null));
    final inForm = await _pumpForm(tester, controller, validator);
    expect(controller.errors, isEmpty);

    validator.value = _always('now wrong');
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(controller.errors, isEmpty);

    inForm.submitForm();
    await tester.pumpAndSettle();
    expect(controller.errors, hasLength(1));
  });

  testWidgets('a validator that was taken away no longer blocks a submit', (
    tester,
  ) async {
    final controller = FormController();
    final validator = ValueNotifier<Validator<String>?>(_always('wrong'));
    final inForm = await _pumpForm(tester, controller, validator);
    expect(controller.errors, hasLength(1));

    validator.value = null;
    await tester.pumpAndSettle();
    inForm.submitForm();
    await tester.pumpAndSettle();
    expect(controller.errors, isEmpty);
  });

  test('validators with a typed function can be compared', () {
    bool isLong(String? value) => (value ?? '').length > 3;
    ValidationResult? accept(String? value) => null;
    expect(ValidatorBuilder<String>(accept), ValidatorBuilder<String>(accept));
    expect(
      ValidatorBuilder<String>(accept),
      isNot(ValidatorBuilder<int>((_) => null)),
    );
    expect(
      ConditionalValidator<String>(isLong, message: 'short'),
      ConditionalValidator<String>(isLong, message: 'short'),
    );
  });
}
