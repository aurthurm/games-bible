import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// System Back leaves the game for home. A game keeps its place first.
class SafeBack extends ConsumerWidget {
  const SafeBack({super.key, this.pause, required this.child});

  final Future<void> Function(WidgetRef ref)? pause;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        await pause?.call(ref);
        if (context.mounted) context.go('/');
      },
      child: child,
    );
  }
}
