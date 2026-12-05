import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:just_signals/just_signals.dart' hide AsyncSnapshot;

import '../../app/app_info.dart';
import '../../app/demo_data.dart';
import '../../app/router.dart';
import 'account_section.dart';
import 'smart_tips_tile.dart';
import 'speech_model_tile.dart';
import '../../app/services.dart';
import '../../core/theme.dart';
import '../../core/brand.dart';
import '../../core/widgets.dart';
import '../../data/models/content.dart';
import '../../data/models/settings.dart';
import '../../services/audio/reference_voice.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _pickTime(BuildContext context, AppSettings s) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: s.reminderHour, minute: s.reminderMinute),
    );
    if (picked == null) return;
    await appState.setReminders(enabled: true, hour: picked.hour, minute: picked.minute);
  }

  Future<void> _toggleReminders(BuildContext context, bool on) async {
    final ok = await appState.setReminders(enabled: on);
    if (on && !ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Notifications are blocked. Allow them for Just Echo in your system settings.'),
      ));
    }
  }

  Future<void> _deleteAll(BuildContext context) async {
    final signedIn = appState.sync?.active ?? false;
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete all practice data?'),
        content: Text(
          signedIn
              ? 'This removes every recording, its feedback, and your streak history from this device '
                    'and from your cloud backup on all your devices. It cannot be undone.'
              : 'This removes every recording, its feedback, and your streak history from this device. '
                    'It cannot be undone.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Theme.of(context).colorScheme.error),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete everything'),
          ),
        ],
      ),
    );
    if (yes != true) return;
    await appState.deleteAllData();
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('All practice data deleted.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = appState;
    return Scaffold(
      body: SafeArea(
        child: SignalBuilder(
          signal: state.settings,
          builder: (context, s, _) => AdaptivePageBody(
            startFlex: 1,
            endFlex: 1,
            builder: (context, wide) => (
              top: [
                const SizedBox(height: 12),
                Text('Settings', style: context.text.headlineMedium),
              ],
              start: [
                const SectionHeader('Account & sync', top: 20),
                AccountSection(state: state),
                const SectionHeader('Practice'),
                Card(
                  child: Column(
                    children: [
                      ListTile(
                        leading: const Icon(Icons.public_rounded),
                        title: const Text('Target accent'),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Drill voice and stress hints'),
                            const SizedBox(height: 10),
                            SegmentedButton<Accent>(
                              segments: [for (final a in Accent.values) ButtonSegment(value: a, label: Text(a.short))],
                              selected: {s.accent},
                              showSelectedIcon: false,
                              onSelectionChanged: (v) => state.updateSettings((x) => x.copyWith(accent: v.first)),
                            ),
                            const SizedBox(height: 4),
                          ],
                        ),
                      ),
                      SignalConsumer(
                        signals: [state.voices.deviceVoices, for (final p in state.voices.packs) p.status],
                        builder: (context, _) => ListTile(
                          leading: const Icon(Icons.record_voice_over_outlined),
                          title: const Text('Reading voice'),
                          subtitle: Text('${s.accent.label}: ${state.voiceFor(s.accent).label}'),
                          trailing: const Icon(Icons.chevron_right_rounded),
                          onTap: () => context.push(Routes.voices),
                        ),
                      ),
                      SwitchListTile(
                        secondary: const Icon(Icons.headphones_rounded),
                        value: s.shadowAlong,
                        onChanged: ReferenceVoice.canSpeak(state.voiceFor(s.accent))
                            ? (v) => state.updateSettings((x) => x.copyWith(shadowAlong: v))
                            : null,
                        title: const Text('Shadow along by default'),
                        subtitle: const Text('Speak with the reference voice instead of after it'),
                      ),
                    ],
                  ),
                ),
                const SectionHeader('Reminders'),
                Card(
                  child: Column(
                    children: [
                      SwitchListTile(
                        secondary: const Icon(Icons.notifications_active_outlined),
                        value: s.remindersEnabled && state.reminders.supported,
                        onChanged: state.reminders.supported ? (v) => _toggleReminders(context, v) : null,
                        title: const Text('Daily practice reminder'),
                        subtitle: Text(
                          state.reminders.supported
                              ? 'A nudge for your 5-minute warm-up'
                              : 'Available in the Android, iOS, macOS and Windows apps',
                        ),
                      ),
                      if (s.remindersEnabled && state.reminders.supported)
                        ListTile(
                          leading: const Icon(Icons.schedule_rounded),
                          title: const Text('Time'),
                          trailing: Text(
                            TimeOfDay(hour: s.reminderHour, minute: s.reminderMinute).format(context),
                            style: context.text.titleMedium,
                          ),
                          onTap: () => _pickTime(context, s),
                        ),
                    ],
                  ),
                ),
                const SectionHeader('Appearance'),
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.contrast_rounded),
                    title: const Text('Theme'),
                    trailing: SegmentedButton<AppThemeMode>(
                      segments: const [
                        ButtonSegment(value: AppThemeMode.system, label: Text('Auto')),
                        ButtonSegment(value: AppThemeMode.light, label: Text('Light')),
                        ButtonSegment(value: AppThemeMode.dark, label: Text('Dark')),
                      ],
                      selected: {s.themeMode},
                      showSelectedIcon: false,
                      onSelectionChanged: (v) => state.updateSettings((x) => x.copyWith(themeMode: v.first)),
                    ),
                  ),
                ),
              ],
              end: [
                // Beside "Account & sync" on wide screens, so the same gap.
                SectionHeader('Coaching engine', top: wide ? 20 : 28),
                Card(
                  child: Column(
                    children: [
                      const SpeechModelTile(),
                      const Divider(indent: 16, endIndent: 16),
                      ListTile(
                        leading: const Icon(Icons.rule_rounded),
                        title: const Text('Coaching tips'),
                        subtitle: Text(state.analyzer.coach.name),
                      ),
                      const Divider(indent: 16, endIndent: 16),
                      SmartTipsTile(state: state),
                    ],
                  ),
                ),
                const SectionHeader('Your data'),
                Card(
                  child: Column(
                    children: [
                      SignalBuilder(
                        signal: state.user,
                        builder: (context, user, _) => ListTile(
                          leading: Icon(user == null ? Icons.lock_outline_rounded : Icons.cloud_done_outlined),
                          title: Text(user == null ? 'Stored only on this device' : 'Saved here and backed up'),
                          subtitle: Text(
                            '${user == null ? 'No account, no uploads. ' : 'History, scores and settings sync to your account. '}'
                            '${state.audioStore.persistsAudio ? 'Audio recordings stay in this device\'s app folder until you delete them.' : 'On the web, audio is kept until you reload.'}',
                          ),
                          isThreeLine: true,
                        ),
                      ),
                      ListTile(
                        leading: Icon(Icons.delete_outline_rounded, color: context.colors.error),
                        title: Text('Delete all practice data', style: TextStyle(color: context.colors.error)),
                        onTap: () => _deleteAll(context),
                      ),
                    ],
                  ),
                ),
                const SectionHeader('About'),
                Card(
                  child: Column(
                    children: [
                      ListTile(
                        leading: const Icon(Icons.privacy_tip_outlined),
                        title: const Text('Privacy policy'),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () => context.push(Routes.privacy),
                      ),
                      ListTile(
                        leading: const Icon(Icons.mail_outline_rounded),
                        title: const Text('Contact'),
                        subtitle: const Text(AppInfo.supportEmail),
                        trailing: const Icon(Icons.copy_rounded, size: 20),
                        onTap: () async {
                          await Clipboard.setData(const ClipboardData(text: AppInfo.supportEmail));
                          if (context.mounted) {
                            ScaffoldMessenger.of(context)
                                .showSnackBar(const SnackBar(content: Text('Email address copied.')));
                          }
                        },
                      ),
                      ListTile(
                        leading: const Icon(Icons.description_outlined),
                        title: const Text('Open-source licences'),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () => showLicensePage(
                          context: context,
                          applicationName: AppInfo.name,
                          applicationVersion: AppInfo.version,
                          applicationIcon: const Padding(padding: EdgeInsets.all(12), child: BrandIcon(size: 56)),
                        ),
                      ),
                    ],
                  ),
                ),
                if (!kReleaseMode) ...[
                  const SectionHeader('Developer'),
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.dataset_outlined),
                      title: const Text('Add sample sessions'),
                      subtitle: const Text(
                        'Two weeks of example practice, analysed by the real engine (no audio). '
                        'Debug and profile builds only.',
                      ),
                      isThreeLine: true,
                      onTap: () async {
                        final n = await DemoData.seed(state);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context)
                              .showSnackBar(SnackBar(content: Text('Added $n sample sessions.')));
                        }
                      },
                    ),
                  ),
                ],
              ],
              bottom: [
                const SizedBox(height: 24),
                Center(
                  child: Column(
                    children: [
                      const BrandIcon(size: 64),
                      const SizedBox(height: 8),
                      Text('${AppInfo.name} ${AppInfo.version}', style: context.text.labelLarge),
                      Text(
                        'Your daily voice gym',
                        style: context.text.bodySmall?.copyWith(color: context.colors.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
              ],
              narrow: null,
            ),
          ),
        ),
      ),
    );
  }
}
