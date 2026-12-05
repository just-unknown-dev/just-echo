import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:just_signals/just_signals.dart' hide AsyncSnapshot;

import '../../app/app_state.dart';
import '../../app/router.dart';
import '../../core/theme.dart';
import '../../services/cloud/cloud_auth.dart';
import '../../services/cloud/sync_service.dart';

/// "Account & sync" in Settings. Entirely optional.
class AccountSection extends StatelessWidget {
  const AccountSection({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) => SignalBuilder(
    signal: state.cloudStatus,
    builder: (context, status, _) {
      final sync = state.sync;
      if (status == CloudStatus.starting) {
        return const Card(
          child: ListTile(
            leading: SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5)),
            title: Text('Connecting to cloud backup...'),
            subtitle: Text('Everything works offline in the meantime.'),
          ),
        );
      }
      if (!state.cloudAvailable || sync == null) {
        return const Card(
          child: ListTile(
            leading: Icon(Icons.cloud_off_outlined),
            title: Text('Cloud backup unavailable here'),
            subtitle: Text(
              'Your practice is saved on this device. Sign in on Android, iOS, macOS, Windows or the web to back it up.',
            ),
            isThreeLine: true,
          ),
        );
      }
      return SignalConsumer(
        signals: [state.user, sync.phase, sync.lastSyncedAt, sync.lastError],
        builder: (context, _) {
          final user = state.user.value;
          return user == null ? const _SignedOut() : _SignedIn(state: state, user: user, sync: sync);
        },
      );
    },
  );
}

class _SignedOut extends StatelessWidget {
  const _SignedOut();

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.cloud_upload_outlined, color: context.colors.primary),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Back up & sync (optional)', style: context.text.titleSmall),
                    const SizedBox(height: 2),
                    Text(
                      'Sign in to keep your history safe and use it on all your devices. '
                      'Everything keeps working offline without an account.',
                      style: context.text.bodySmall?.copyWith(color: context.colors.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          FilledButton.tonal(
            onPressed: () => context.push(Routes.account),
            child: const Text('Sign in or create account'),
          ),
        ],
      ),
    ),
  );
}

class _SignedIn extends StatelessWidget {
  const _SignedIn({required this.state, required this.user, required this.sync});

  final AppState state;
  final CloudUser user;
  final SyncService sync;

  String _status() {
    switch (sync.phase.value) {
      case SyncPhase.syncing:
        return 'Syncing...';
      case SyncPhase.offline:
        return 'Offline. Changes are saved here and will sync when you\'re back online.';
      case SyncPhase.error:
        return sync.lastError.value ?? 'Sync hit a problem. It will try again.';
      case SyncPhase.off:
        return 'Starting sync...';
      case SyncPhase.idle:
        final at = sync.lastSyncedAt.value;
        if (at == null) return 'Up to date';
        final mins = DateTime.now().difference(at).inMinutes;
        if (mins < 1) return 'Synced just now';
        if (mins < 60) return 'Synced $mins min ago';
        return 'Synced at ${at.hour.toString().padLeft(2, '0')}:${at.minute.toString().padLeft(2, '0')}';
    }
  }

  Future<void> _signOut(BuildContext context) async {
    var removeLocal = false;
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Sign out?'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Your backup stays in your account. Sync stops on this device.'),
              const SizedBox(height: 8),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: removeLocal,
                onChanged: (v) => setState(() => removeLocal = v ?? false),
                title: const Text('Also remove my practice from this device'),
                controlAffinity: ListTileControlAffinity.leading,
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Sign out')),
          ],
        ),
      ),
    );
    if (yes != true) return;
    await state.signOut(removeLocalData: removeLocal);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Signed out.')));
    }
  }

  Future<void> _deleteAccount(BuildContext context) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete your account?'),
        content: const Text(
          'This permanently deletes your account and everything backed up in it. '
          'Practice saved on this device stays here. This can\'t be undone.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Theme.of(context).colorScheme.error),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete account'),
          ),
        ],
      ),
    );
    if (yes != true || !context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    final error = await state.deleteAccount();
    messenger.showSnackBar(SnackBar(content: Text(error ?? 'Your account and cloud backup were deleted.')));
  }

  @override
  Widget build(BuildContext context) {
    final phase = sync.phase.value;
    final syncing = phase == SyncPhase.syncing;
    final statusColor = switch (phase) {
      SyncPhase.error => context.colors.error,
      SyncPhase.offline => context.echo.warning,
      _ => context.colors.onSurfaceVariant,
    };
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 22,
                  backgroundColor: context.colors.primaryContainer,
                  foregroundImage: user.photoUrl == null ? null : NetworkImage(user.photoUrl!),
                  // Offline or a dead link: keep showing the initial.
                  onForegroundImageError: user.photoUrl == null ? null : (_, _) {},
                  child: Text(user.initial, style: context.text.titleMedium),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(user.label, style: context.text.titleSmall, overflow: TextOverflow.ellipsis),
                      if (user.email != null && user.email != user.label)
                        Text(
                          user.email!,
                          style: context.text.bodySmall?.copyWith(color: context.colors.onSurfaceVariant),
                          overflow: TextOverflow.ellipsis,
                        ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                if (syncing)
                  const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                else
                  Icon(
                    switch (phase) {
                      SyncPhase.error => Icons.sync_problem_rounded,
                      SyncPhase.offline => Icons.cloud_off_outlined,
                      _ => Icons.cloud_done_outlined,
                    },
                    size: 18,
                    color: statusColor,
                  ),
                const SizedBox(width: 8),
                Expanded(child: Text(_status(), style: context.text.bodySmall?.copyWith(color: statusColor))),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                OutlinedButton.icon(
                  onPressed: syncing ? null : () => sync.syncNow(),
                  icon: const Icon(Icons.sync_rounded, size: 18),
                  label: const Text('Sync now'),
                ),
                TextButton(onPressed: () => _signOut(context), child: const Text('Sign out')),
                TextButton(
                  onPressed: () => _deleteAccount(context),
                  style: TextButton.styleFrom(foregroundColor: context.colors.error),
                  child: const Text('Delete account'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
