import 'package:material_ui/material_ui.dart';

import '../../app/services.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../data/models/content.dart';
import '../../data/models/session.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _pages = PageController();
  int _page = 0;
  Accent _accent = Accent.india;
  bool _reminders = false;
  TimeOfDay _time = const TimeOfDay(hour: 8, minute: 30);
  bool _finishing = false;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _next() {
    if (_page < 2) {
      _pages.nextPage(duration: const Duration(milliseconds: 350), curve: Curves.easeOutCubic);
    } else {
      _finish();
    }
  }

  Future<void> _finish() async {
    setState(() => _finishing = true);
    final state = appState;
    await state.updateSettings((s) => s.copyWith(accent: _accent));
    if (_reminders && state.reminders.supported) {
      final ok = await state.setReminders(enabled: true, hour: _time.hour, minute: _time.minute);
      if (!ok && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text("Reminders weren't allowed. You can turn them on later in Settings."),
        ));
      }
    }
    // Flipping this sends the router to Today.
    await state.updateSettings((s) => s.copyWith(onboardingDone: true));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ContentWidth(
          maxWidth: 560,
          child: Column(
            children: [
              Expanded(
                child: PageView(
                  controller: _pages,
                  onPageChanged: (i) => setState(() => _page = i),
                  children: [
                    _IntroPage(),
                    _HabitPage(),
                    _SetupPage(
                      accent: _accent,
                      onAccent: (a) => setState(() => _accent = a),
                      reminders: _reminders,
                      onReminders: (v) => setState(() => _reminders = v),
                      time: _time,
                      onTime: (t) => setState(() => _time = t),
                      remindersSupported: appState.reminders.supported,
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                child: Row(
                  children: [
                    for (var i = 0; i < 3; i++)
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 250),
                        margin: const EdgeInsets.only(right: 6),
                        width: i == _page ? 22 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: i == _page ? context.colors.primary : context.colors.outlineVariant,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    const Spacer(),
                    FilledButton(
                      onPressed: _finishing ? null : _next,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Text(_page < 2 ? 'Next' : 'Start practicing'),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _IntroPage extends StatelessWidget {
  @override
  Widget build(BuildContext context) => _PageFrame(
    art: const EchoMark(size: 200),
    title: 'Hear how you really sound',
    body: 'Just Echo records you, plays it back, and marks exactly where you '
        'stumbled, rushed or reached for an "um". Then it shows you how to recover.',
  );
}

class _HabitPage extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    Widget row(PracticeMode mode, String text) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          ModeAvatar(mode, size: 40),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(mode.label, style: context.text.titleSmall),
                Text(text, style: context.text.bodySmall?.copyWith(color: context.colors.onSurfaceVariant)),
              ],
            ),
          ),
        ],
      ),
    );
    return _PageFrame(
      art: Column(
        children: [
          row(PracticeMode.pronunciation, 'Repeat after a clear voice'),
          row(PracticeMode.pacing, 'Mimic great speeches and conversations'),
          row(PracticeMode.eli5, 'Explain a big idea in 60 seconds'),
          row(PracticeMode.journal, 'Talk freely about your day'),
        ],
      ),
      title: 'Five minutes a day',
      body: 'Each day you get a quick warm-up plan. Perfect before meetings, '
          'interviews or presentations.',
    );
  }
}

class _SetupPage extends StatelessWidget {
  const _SetupPage({
    required this.accent,
    required this.onAccent,
    required this.reminders,
    required this.onReminders,
    required this.time,
    required this.onTime,
    required this.remindersSupported,
  });

  final Accent accent;
  final ValueChanged<Accent> onAccent;
  final bool reminders;
  final ValueChanged<bool> onReminders;
  final TimeOfDay time;
  final ValueChanged<TimeOfDay> onTime;
  final bool remindersSupported;

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.fromLTRB(20, 32, 20, 16),
    children: [
      Text('Set up your coach', style: context.text.headlineMedium),
      const SizedBox(height: 8),
      Text(
        'Pick the accent for drill voices and stress hints. You can change it any time.',
        style: context.text.bodyLarge?.copyWith(color: context.colors.onSurfaceVariant),
      ),
      const SizedBox(height: 20),
      for (final a in const [Accent.india, Accent.uk, Accent.us])
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: _ChoiceCard(
            selected: a == accent,
            title: a.label,
            subtitle: switch (a) {
              Accent.india => 'e.g. SHED-yool, MOH-byle',
              Accent.uk => 'e.g. SHED-yool, DAH-tuh',
              Accent.us => 'e.g. SKEJ-ool, DAT-uh',
            },
            onTap: () => onAccent(a),
          ),
        ),
      const SizedBox(height: 16),
      Card(
        child: Column(
          children: [
            SwitchListTile(
              value: reminders && remindersSupported,
              onChanged: remindersSupported ? onReminders : null,
              title: const Text('Daily reminder'),
              subtitle: Text(remindersSupported
                  ? 'A gentle nudge for your warm-up'
                  : 'Available in the mobile and Windows/macOS apps'),
            ),
            if (reminders && remindersSupported)
              ListTile(
                leading: const Icon(Icons.schedule_rounded),
                title: const Text('Remind me at'),
                trailing: Text(time.format(context), style: context.text.titleMedium),
                onTap: () async {
                  final picked = await showTimePicker(context: context, initialTime: time);
                  if (picked != null) onTime(picked);
                },
              ),
          ],
        ),
      ),
      const SizedBox(height: 16),
      InfoBanner(
        icon: Icons.lock_outline_rounded,
        text: 'No account needed. Your recordings and progress stay on this device. You can turn on cloud backup later in Settings.',
      ),
    ],
  );
}

class _ChoiceCard extends StatelessWidget {
  const _ChoiceCard({required this.selected, required this.title, required this.subtitle, required this.onTap});
  final bool selected;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: selected ? context.colors.primaryContainer.withValues(alpha: 0.5) : context.colors.surfaceContainerLow,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(18),
      side: BorderSide(color: selected ? context.colors.primary : context.colors.outlineVariant, width: selected ? 1.6 : 1),
    ),
    child: InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: context.text.titleMedium),
                  const SizedBox(height: 2),
                  Text(subtitle, style: context.text.bodySmall?.copyWith(color: context.colors.onSurfaceVariant)),
                ],
              ),
            ),
            Icon(
              selected ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
              color: selected ? context.colors.primary : context.colors.outline,
            ),
          ],
        ),
      ),
    ),
  );
}

class _PageFrame extends StatelessWidget {
  const _PageFrame({required this.art, required this.title, required this.body});
  final Widget art;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) => SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: c.maxHeight - 40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(child: art),
            const SizedBox(height: 36),
            Text(title, style: context.text.headlineMedium),
            const SizedBox(height: 10),
            Text(body, style: context.text.bodyLarge?.copyWith(color: context.colors.onSurfaceVariant)),
          ],
        ),
      ),
    ),
  );
}
