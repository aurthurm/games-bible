import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/feature_flags.dart';
import '../../design_system/bible_theme.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Turned off'),
        leading: IconButton(
          tooltip: 'Back',
          onPressed: () => context.pop(),
          icon: const Icon(Icons.arrow_back),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            'Finish the Verse works offline for a guest on this device. The items below stay off until the reason beside each one is resolved.',
            style: TextStyle(fontSize: 16, height: 1.45),
          ),
          const SizedBox(height: 16),
          const _OffRow('Public matchmaking', FeatureFlags.multiplayer, 'Private rooms use a saved server address. There is no public lobby.'),
          const _OffRow('Accounts and score sync', FeatureFlags.backendSync, 'Local practice does not need an account. Cross-device sync needs an idempotent server.'),
          const _OffRow('Subscriptions', FeatureFlags.subscriptions, 'Store billing, restore, refund, and merchant checks are not done.'),
          const _OffRow('Diamonds, gifts, and payouts', FeatureFlags.diamondsGiftsPayouts, 'No cash-out or player prizes in this build.'),
          const _OffRow('AI scripture', FeatureFlags.aiScripture, 'Displayed verses come from the supplied text, never a generated quotation.'),
          const _OffRow('Child social play', FeatureFlags.childSocial, 'Parent profiles stay on this phone. There is no chat.'),
          const _OffRow('Public scripture release', FeatureFlags.publicDistribution, 'Pure Cambridge Edition rights and a full text check are unresolved.'),
          const _OffRow('Licensed scene art', false, 'Detective, Escape, Journey, Character Quest, and the sling use unreviewed drafts. They are not a public release.'),
          const _OffRow('Voice and creator payouts', FeatureFlags.aiScripture, 'Voice and payouts stay off. OpenAI may comment on your words only when a key is configured outside this app.'),
          const _OffRow('Reviewed scene art', false, 'The draft pictures can be played. A reviewer has not approved them.'),
          const _OffRow('Published clues', false, 'A saved clue is a draft. It is not scored scripture.'),
          const _OffRow('Bible Map Explorer', false, 'No licensed geographic dataset is in this project.'),
          const _OffRow('Cooperative Escape', false, 'Role-specific shared clues are not in this build. A private live quiz can still use Escape.'),
          const SizedBox(height: 16),
          const Text(
            'The placeholder name VerseQuest is not used. It is not a cleared trademark.',
            style: TextStyle(fontSize: 14, height: 1.4, color: BibleColors.muted),
          ),
        ],
      ),
    );
  }
}

class _OffRow extends StatelessWidget {
  const _OffRow(this.title, this.enabled, this.reason);

  final String title;
  final bool enabled;
  final String reason;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(enabled ? Icons.check_circle : Icons.block, color: enabled ? BibleColors.success : BibleColors.error),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                Text(
                  enabled ? 'On' : reason,
                  style: const TextStyle(fontSize: 14, height: 1.4, color: BibleColors.muted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
