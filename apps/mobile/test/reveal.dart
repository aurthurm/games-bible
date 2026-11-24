import 'package:bible_games/features/home/game_shelves.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Confirms All in the book chooser so the round uses the whole pack.
Future<void> chooseAll(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('book-all')));
  await tester.pumpAndSettle();
}

/// Brings [finder] fully inside the window.
///
/// Scrolling is done on the scroll position, not by a drag through the middle
/// of the screen, so a button does not absorb the gesture. A horizontal shelf
/// is scrolled after the vertical list, so a tile that only peeks can be tapped.
Future<void> reveal(WidgetTester tester, Finder finder) async {
  final height = tester.view.physicalSize.height / tester.view.devicePixelRatio;
  final width = tester.view.physicalSize.width / tester.view.devicePixelRatio;
  final vertical = _firstScrollable(tester, Axis.vertical);
  if (vertical != null) {
    await _fitOnAxis(tester, finder, vertical, height, Axis.vertical);
  }
  final horizontal = _ancestorScrollable(finder, Axis.horizontal);
  if (horizontal != null) {
    await _fitOnAxis(tester, finder, horizontal, width, Axis.horizontal);
  }
}

/// Opens the start sheet from a catalogue tile, then taps its primary action.
///
/// The tile keeps [tileKey]. The sheet button is [sheetActionKey], so the two
/// controls do not share a key.
Future<void> startListedGame(WidgetTester tester, String tileKey) async {
  final tile = find.byKey(Key(tileKey));
  await reveal(tester, tile);
  await tester.tap(tile);
  await tester.pumpAndSettle();
  await confirmGameSheet(tester, tileKey);
}

/// Taps the sheet action for a tile that is already open.
Future<void> confirmGameSheet(WidgetTester tester, String tileKey) async {
  await tester.tap(find.byKey(sheetActionKey(Key(tileKey))));
  await tester.pumpAndSettle();
}

ScrollableState? _firstScrollable(WidgetTester tester, Axis axis) {
  final matches = find.byType(Scrollable);
  for (final element in matches.evaluate()) {
    final state = (element as StatefulElement).state;
    if (state is ScrollableState && state.position.axis == axis) return state;
  }
  return null;
}

ScrollableState? _ancestorScrollable(Finder finder, Axis axis) {
  final matches = finder.evaluate();
  if (matches.isEmpty) return null;
  ScrollableState? found;
  matches.first.visitAncestorElements((ancestor) {
    if (ancestor is StatefulElement && ancestor.state is ScrollableState) {
      final state = ancestor.state as ScrollableState;
      if (state.position.axis == axis) {
        found = state;
        return false;
      }
    }
    return true;
  });
  return found;
}

Future<void> _fitOnAxis(
  WidgetTester tester,
  Finder finder,
  ScrollableState scrollable,
  double limit,
  Axis axis,
) async {
  final position = scrollable.position;
  position.jumpTo(0);
  await tester.pumpAndSettle();
  for (var attempt = 0; attempt < 80; attempt++) {
    if (finder.evaluate().isNotEmpty) {
      final rect = tester.getRect(finder);
      final start = axis == Axis.vertical ? rect.top : rect.left;
      final end = axis == Axis.vertical ? rect.bottom : rect.right;
      if (start >= 1 && end <= limit - 1) return;
      final delta = end > limit - 1 ? (limit - 12) - end : 12 - start;
      if (delta.abs() < 1) return;
      final next = (position.pixels - delta).clamp(
        0.0,
        position.maxScrollExtent,
      );
      if ((next - position.pixels).abs() < 1) return;
      position.jumpTo(next);
    } else if (position.pixels < position.maxScrollExtent) {
      position.jumpTo(
        (position.pixels + 220).clamp(0.0, position.maxScrollExtent),
      );
    } else {
      return;
    }
    await tester.pumpAndSettle();
  }
}
