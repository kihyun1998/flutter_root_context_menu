# Example playground

## What it is
The example app shipped under `example/`: a playground page whose control panel edits every option and a demo menu that uses every item kind, plus a second page that shows auto-close on navigation.

## Governing decisions
**None.**

## Design model
From reading the source and CHANGELOG:
- Each feature release adds a matching control-panel section (CHANGELOG `example` lines for 0.7.0, 0.9.0, 0.10.0, 0.11.0).
- `PlaygroundSettings` holds the state the control panel edits; `PlaygroundContent` builds the `ContextMenuConfig` and opens the menu from inside a `ContextMenuArea`.
- `MyApp` registers `ContextMenuRouteObserver`; `SecondPage` demonstrates it.
- Depends on the package by `path: ../` (`example/pubspec.yaml`).
- `ControlPanel` is a fixed 300 px column; each switch row is an `Expanded` label beside a `Switch`, so a label that does not fit wraps instead of overflowing. With `Text` + `Spacer` + `Switch`, flutter_test's font (every glyph one em wide) overflowed the row at `control_panel.dart:68` by 20 px; with Segoe UI loaded as `Roboto` the same row fit (measured 2026-12-08).

## Code
- `example/lib/main.dart — MyApp`
- `example/lib/models/playground_settings.dart — PlaygroundSettings`
- `example/lib/pages/playground_page.dart — PlaygroundPage`
- `example/lib/pages/second_page.dart — SecondPage`
- `example/lib/widgets/control_panel.dart — ControlPanel` (one `_build…Section` per feature: `grep -n '_build.*Section()' example/lib/widgets/control_panel.dart`)
- `example/lib/widgets/playground_content.dart — PlaygroundContent`

## Reference behaviour
**None.**

## Cross-cutting invariants
**None.**

## Blast radius
- [Package release](package-release.md): `example/` is published with the package and is what pub.dev shows as the example.

## Known holes / open
- `example/test/widget_test.dart` is a smoke test: it pumps `MyApp` on a 1280x800 surface, opens the menu with a secondary click on the playground, and sees its items. It covers the wide layout only, since the narrow one overflows (next line).
- At widths of 800 or less `PlaygroundPage` stacks the playground over the control panel, and at 800x600 the `Column` at `playground_content.dart:258` overflows by 223 px at the bottom under the test font. Not measured with real fonts; whether the example supports narrow windows is not decided.
