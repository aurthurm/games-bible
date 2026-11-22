import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../design_system/bible_theme.dart';
import '../gameplay/application/play_session.dart';
import '../gameplay/application/find_the_evidence_session.dart';
import '../gameplay/application/verse_scramble_session.dart';
import '../gameplay/application/who_am_i_session.dart';
import '../gameplay/domain/find_the_evidence.dart';
import '../gameplay/domain/finish_the_verse.dart';
import '../gameplay/domain/verse_scramble.dart';
import '../gameplay/domain/who_am_i.dart';

class WelcomeScreen extends ConsumerStatefulWidget {
  const WelcomeScreen({super.key});

  @override
  ConsumerState<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends ConsumerState<WelcomeScreen> {
  var _exactMemory = false;
  var _busy = false;

  Future<void> _startWho({required bool resume}) async {
    if (_busy) return;
    setState(() => _busy = true);
    final controller = ref.read(whoAmIControllerProvider.notifier);
    final restored = resume ? await controller.resume() : false;
    if (!resume || !restored) await controller.startNew();
    if (!mounted) return;
    final phase = ref.read(whoAmIControllerProvider).phase;
    setState(() => _busy = false);
    if (!mounted) return;
    if (phase == WhoPhase.complete) {
      context.go('/who/results');
    } else {
      context.go('/who');
    }
  }

  Future<void> _startScramble({required bool resume}) async {
    if (_busy) return;
    setState(() => _busy = true);
    final controller = ref.read(verseScrambleControllerProvider.notifier);
    final restored = resume ? await controller.resume() : false;
    if (!resume || !restored) await controller.startNew();
    if (!mounted) return;
    final phase = ref.read(verseScrambleControllerProvider).phase;
    setState(() => _busy = false);
    if (!mounted) return;
    if (phase == ScramblePhase.complete) {
      context.go('/scramble/results');
    } else {
      context.go('/scramble');
    }
  }

  Future<void> _startEvidence({required bool resume}) async {
    if (_busy) return;
    setState(() => _busy = true);
    final controller = ref.read(findTheEvidenceControllerProvider.notifier);
    final restored = resume ? await controller.resume() : false;
    if (!resume || !restored) await controller.startNew();
    if (!mounted) return;
    final phase = ref.read(findTheEvidenceControllerProvider).phase;
    setState(() => _busy = false);
    if (!mounted) return;
    if (phase == EvidencePhase.complete) {
      context.go('/evidence/results');
    } else {
      context.go('/evidence');
    }
  }

  Future<void> _start({required bool resume}) async {
    if (_busy) return;
    setState(() => _busy = true);
    final controller = ref.read(playControllerProvider.notifier);
    final restored = resume ? await controller.resume() : false;
    if (!resume || !restored) {
      await controller.startNew(exactMemory: _exactMemory);
    }
    if (!mounted) return;
    final phase = ref.read(playControllerProvider).phase;
    setState(() => _busy = false);
    if (!mounted) return;
    if (phase == PlayPhase.complete) {
      context.go('/results');
    } else {
      context.go('/play');
    }
  }

  @override
  Widget build(BuildContext context) {
    final home = ref.watch(homeSnapshotProvider);
    final pack = ref.watch(packProvider);
    return Scaffold(
      body: SafeArea(
        child: home.when(
          loading: () => const Padding(
            padding: EdgeInsets.all(20),
            child: Text('Loading practice…'),
          ),
          error: (error, stack) => Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Progress could not be read on this device.'),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: () => ref.invalidate(homeSnapshotProvider),
                  child: const Text('Try again'),
                ),
              ],
            ),
          ),
          data: (snapshot) {
            final checkpoint = snapshot.checkpoint;
            final inProgress = checkpoint != null && !checkpoint.completed;
            final finished = checkpoint != null && checkpoint.completed;
            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
              children: [
                const _OfflineBadge(),
                const SizedBox(height: 16),
                Text('Bible Games', style: Theme.of(context).textTheme.headlineMedium),
                const SizedBox(height: 8),
                const Text(
                  'Finish the Verse',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: BibleColors.primary),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Fill in the missing words, then read the verse they came from. This round is untimed and stays on this device.',
                  style: TextStyle(fontSize: 16, height: 1.5),
                ),
                const SizedBox(height: 16),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      '${pack.editionLabel}. Public release is off until the edition rights and a text check are cleared. ${pack.independentReview ? '' : 'This starter pack is local practice, not an independently reviewed question set.'}',
                      style: const TextStyle(fontSize: 14, height: 1.45, color: BibleColors.muted),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  key: const Key('exact-memory'),
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Exact memory'),
                  subtitle: Text(
                    _exactMemory ? exactMemoryRules : practiceRules,
                    style: const TextStyle(fontSize: 14, height: 1.4, color: BibleColors.muted),
                  ),
                  value: _exactMemory,
                  onChanged: _busy ? null : (value) => setState(() => _exactMemory = value),
                ),
                if (inProgress) ...[
                  const SizedBox(height: 8),
                  FilledButton(
                    key: const Key('resume'),
                    onPressed: _busy ? null : () => _start(resume: true),
                    child: const Text('Resume this round'),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton(
                    key: const Key('start-over'),
                    onPressed: _busy ? null : () => _start(resume: false),
                    child: const Text('Start over'),
                  ),
                ] else ...[
                  const SizedBox(height: 8),
                  FilledButton(
                    key: const Key('play-now'),
                    onPressed: _busy ? null : () => _start(resume: false),
                    child: Text(finished ? 'Play again' : 'Play now'),
                  ),
                  if (finished)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: OutlinedButton(
                        key: const Key('round-summary'),
                        onPressed: _busy ? null : () => _start(resume: true),
                        child: const Text('Round summary'),
                      ),
                    ),
                ],
                const SizedBox(height: 20),
                const Text(
                  'Who Am I?',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: BibleColors.primary),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Read up to five clues and name the person. An earlier answer is worth more practice XP. No portrait is shown.',
                  style: TextStyle(fontSize: 16, height: 1.5),
                ),
                const SizedBox(height: 8),
                if (snapshot.whoHome == WhoHome.playing) ...[
                  FilledButton(
                    key: const Key('who-resume'),
                    onPressed: _busy ? null : () => _startWho(resume: true),
                    child: const Text('Resume Who Am I?'),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton(
                    key: const Key('who-am-i'),
                    onPressed: _busy ? null : () => _startWho(resume: false),
                    child: const Text('Start Who Am I? over'),
                  ),
                ] else ...[
                  OutlinedButton(
                    key: const Key('who-am-i'),
                    onPressed: _busy ? null : () => _startWho(resume: false),
                    child: const Text('Who Am I?'),
                  ),
                  if (snapshot.whoHome == WhoHome.complete)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: OutlinedButton(
                        key: const Key('who-summary'),
                        onPressed: _busy ? null : () => _startWho(resume: true),
                        child: const Text('Who Am I? summary'),
                      ),
                    ),
                ],
                const SizedBox(height: 20),
                const Text(
                  'Verse Scramble',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: BibleColors.primary),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Put the tiles back in the verse order. Repeated words stay separate, and capitals and punctuation count.',
                  style: TextStyle(fontSize: 16, height: 1.5),
                ),
                const SizedBox(height: 8),
                if (snapshot.scrambleHome == ScrambleHome.playing) ...[
                  FilledButton(
                    key: const Key('scramble-resume'),
                    onPressed: _busy ? null : () => _startScramble(resume: true),
                    child: const Text('Resume Verse Scramble'),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton(
                    key: const Key('verse-scramble'),
                    onPressed: _busy ? null : () => _startScramble(resume: false),
                    child: const Text('Start Verse Scramble over'),
                  ),
                ] else ...[
                  OutlinedButton(
                    key: const Key('verse-scramble'),
                    onPressed: _busy ? null : () => _startScramble(resume: false),
                    child: const Text('Verse Scramble'),
                  ),
                  if (snapshot.scrambleHome == ScrambleHome.complete)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: OutlinedButton(
                        key: const Key('scramble-summary'),
                        onPressed: _busy ? null : () => _startScramble(resume: true),
                        child: const Text('Verse Scramble summary'),
                      ),
                    ),
                ],
                const SizedBox(height: 20),
                const Text(
                  'Find the Evidence',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: BibleColors.primary),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Choose the passage that supports the claim. The supporting words are marked after you answer.',
                  style: TextStyle(fontSize: 16, height: 1.5),
                ),
                const SizedBox(height: 8),
                if (snapshot.evidenceHome == EvidenceHome.playing) ...[
                  FilledButton(
                    key: const Key('evidence-resume'),
                    onPressed: _busy ? null : () => _startEvidence(resume: true),
                    child: const Text('Resume Find the Evidence'),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton(
                    key: const Key('find-the-evidence'),
                    onPressed: _busy ? null : () => _startEvidence(resume: false),
                    child: const Text('Start Find the Evidence over'),
                  ),
                ] else ...[
                  OutlinedButton(
                    key: const Key('find-the-evidence'),
                    onPressed: _busy ? null : () => _startEvidence(resume: false),
                    child: const Text('Find the Evidence'),
                  ),
                  if (snapshot.evidenceHome == EvidenceHome.complete)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: OutlinedButton(
                        key: const Key('evidence-summary'),
                        onPressed: _busy ? null : () => _startEvidence(resume: true),
                        child: const Text('Find the Evidence summary'),
                      ),
                    ),
                ],
                const SizedBox(height: 20),
                const Text(
                  'Daily Bible Five',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: BibleColors.primary),
                ),
                const SizedBox(height: 8),
                const Text(
                  'One trail of the four games already on this device. Today is free, and a missed day is not for sale.',
                  style: TextStyle(fontSize: 16, height: 1.5),
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  key: const Key('daily-five'),
                  onPressed: _busy ? null : () => context.go('/daily'),
                  child: const Text('Daily Bible Five'),
                ),
                const SizedBox(height: 8),
                TextButton(
                  key: const Key('progress-link'),
                  onPressed: () => context.push('/progress'),
                  child: Text(
                    snapshot.mastered == 0
                        ? 'Your progress'
                        : '${snapshot.mastered} verses practiced · ${snapshot.totalXp} XP',
                  ),
                ),
                TextButton(
                  key: const Key('about-link'),
                  onPressed: () => context.push('/about'),
                  child: const Text('What is turned off'),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _OfflineBadge extends StatelessWidget {
  const _OfflineBadge();

  @override
  Widget build(BuildContext context) {
    return const Row(
      children: [
        Icon(Icons.offline_pin, color: BibleColors.primary, size: 20),
        SizedBox(width: 8),
        Text('On this device', style: TextStyle(color: BibleColors.primary, fontWeight: FontWeight.w700)),
      ],
    );
  }
}
