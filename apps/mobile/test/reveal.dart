import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Brings [finder] fully inside the window.
///
/// Scrolling is done on the scroll position, not by a drag through the middle
/// of the screen, so a button does not absorb the gesture.
Future<void> reveal(WidgetTester tester, Finder finder) async {
  final height = tester.view.physicalSize.height / tester.view.devicePixelRatio;
  final scrollable = find.byType(Scrollable);
  if (scrollable.evaluate().isEmpty) return;

  final position = tester.state<ScrollableState>(scrollable.first).position;
  position.jumpTo(0);
  await tester.pumpAndSettle();

  for (var attempt = 0; attempt < 30; attempt++) {
    if (finder.evaluate().isNotEmpty) {
      final rect = tester.getRect(finder);
      if (rect.top >= 1 && rect.bottom <= height - 1) return;
      final dy = rect.bottom > height - 1 ? (height - 12) - rect.bottom : 12 - rect.top;
      if (dy.abs() < 1) return;
      final next = (position.pixels - dy).clamp(0.0, position.maxScrollExtent);
      if ((next - position.pixels).abs() < 1) return;
      position.jumpTo(next);
    } else if (position.pixels < position.maxScrollExtent) {
      position.jumpTo((position.pixels + 220).clamp(0.0, position.maxScrollExtent));
    } else {
      return;
    }
    await tester.pumpAndSettle();
  }
}
