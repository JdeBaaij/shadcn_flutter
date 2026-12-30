# shadcn_flutter monorepo

## Temporary repo

This is a temporary fork until this [PR](https://github.com/sunarya-thito/shadcn_flutter/pull/443) on the original repo clears.

On top of that feature (choosing the first day of the week in the calendar), this version also has bug fixes that are not in the original 0.0.55:

- **Back button:** back, and Escape in a dialog, closes an open popover or sheet before the page or dialog under it.
- **Popovers:** they stay clear of the keyboard and the system bars, ignore taps while they close, use `showDuration` and `dismissDuration` the right way around, and can be closed immediately while already closing.
- **Sheets and drawers:** a quick flick closes them, and a double tap no longer runs an item twice.
- **Calendar:** the date picker marks today.
- **Chips:** a chip without `onPressed` lets taps through to what is under it.
- **Forms:** a submit uses the current validator of a field.
- **Text fields:** the Tab key goes past the icons and buttons inside a field to the next field, and a field stops listening to its controller when it goes away.

The fix of the text fields was made here. The others are ported from [atzr95/shadcn_flutter](https://github.com/atzr95/shadcn_flutter), which is based on an older version. Each of those commits names the original it comes from.

## Packages

- [`packages/shadcn_flutter/`](packages/shadcn_flutter/) — the published
  library ([README](packages/shadcn_flutter/README.md), [pub.dev](https://pub.dev/packages/shadcn_flutter))
- [`packages/shadcn_flutter_genui/`](packages/shadcn_flutter_genui/) — a
  [GenUI](https://docs.flutter.dev/ai/genui) catalog that renders AI-generated
  interfaces using shadcn_flutter widgets
- [`packages/docs/`](packages/docs/) — the Flutter Web docs/component gallery
  ([sunarya-thito.github.io/shadcn_flutter](https://sunarya-thito.github.io/shadcn_flutter/))
- [`packages/shadcn_flutter/example/`](packages/shadcn_flutter/example/) — a minimal consumer app
- [`packages/gen/`](packages/gen/) — developer tooling (icon/style/color
  generators, docs and LLM reference generators)

## Getting started

```shell
flutter pub get   # resolves every package in the workspace at once
flutter analyze
```

See [CONTRIBUTING.md](CONTRIBUTING.md) for the full contributor guide.
