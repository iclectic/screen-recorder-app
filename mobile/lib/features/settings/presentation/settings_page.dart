import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes.dart';
import '../../../core/intelligence/device_sync.dart';
import '../../../core/models/user_profile.dart';
import '../../../core/services/providers.dart';
import '../../../shared/widgets/async_value_view.dart';
import '../../memory/application/meeting_memory.dart';
import '../../sync/application/device_sync_controller.dart';

/// Nimiteim settings screen.
///
/// For Milestone 1 this is a shell covering account info, preferences, and
/// about/legal entries. Recording, conferencing, and notification settings
/// are added in later milestones.
class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authControllerProvider);
    final user = auth.user;
    final configured = ref.watch(isSupabaseConfiguredProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 8),
        children: [
          _ProfileSection(user: user),
          if (user == null)
            ListTile(
              leading: const Icon(Icons.login),
              title: const Text('Sign in'),
              subtitle: const Text('Google, Apple, Microsoft, or email'),
              onTap: () => context.go(NimiteimRoutes.login),
            ),
          const SizedBox(height: 8),
          _SectionTitle('Preferences'),
          const _SyncSwitch(),
          const _LockNotesButton(),
          ListTile(
            leading: const Icon(Icons.dark_mode_outlined),
            title: const Text('Theme'),
            subtitle: const Text('Follows your system setting'),
            trailing: const Icon(Icons.chevron_right),
            enabled: false,
          ),
          ListTile(
            leading: const Icon(Icons.notifications_outlined),
            title: const Text('Notifications'),
            subtitle: const Text('Coming soon'),
            trailing: const Icon(Icons.chevron_right),
            enabled: false,
          ),
          const SizedBox(height: 8),
          _SectionTitle('About'),
          ListTile(
            leading: const Icon(Icons.info_outline),
            title: const Text('Nimiteim'),
            subtitle: const Text('Meeting recorder'),
            trailing: const Icon(Icons.chevron_right),
            enabled: false,
          ),
          ListTile(
            leading: const Icon(Icons.privacy_tip_outlined),
            title: const Text('Privacy & consent'),
            subtitle: const Text('Audio stays on this device until you upload'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _showPrivacy(context),
          ),
          if (!configured) const _ConfigNotice(),
          const SizedBox(height: 16),
          if (user != null)
            ListTile(
              leading: const Icon(Icons.logout, color: Colors.redAccent),
              title: const Text(
                'Sign out',
                style: TextStyle(color: Colors.redAccent),
              ),
              onTap: () => _confirmSignOut(context, ref),
            ),
          const SizedBox(height: 24),
          Center(
            child: Text(
              'Nimiteim',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showPrivacy(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Privacy & consent'),
        content: const Text(
          'Nimiteim records only after you tap start, and it keeps a Recording '
          'indicator on screen while the microphone is on. The audio file stays '
          'on this device. Sync sends a locked copy only after you turn it on, '
          'set a passphrase, and sign in. Nimiteim does not put a bot in your call.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmSignOut(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Sign out?'),
        content: const Text(
          'Notes already on this device stay here. Sync stops until you sign in again.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Sign out'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref.read(authControllerProvider.notifier).signOut();
      if (context.mounted) {
        context.go(NimiteimRoutes.home);
      }
    }
  }
}

class _SyncSwitch extends ConsumerWidget {
  const _SyncSwitch();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sync = ref.watch(deviceSyncProvider);
    return SwitchListTile(
      secondary: const Icon(Icons.sync),
      title: const Text('Sync notes'),
      subtitle: Text(sync.notice),
      value: sync.enabled,
      onChanged: (value) async {
        final controller = ref.read(deviceSyncProvider.notifier);
        if (!value) {
          controller.setEnabled(false);
          return;
        }
        final passphrase = await _askPassphrase(context);
        if (passphrase == null) return;
        controller.setPassphrase(passphrase.value, passphrase.confirm);
      },
    );
  }
}

class _PassphraseEntry {
  const _PassphraseEntry(this.value, this.confirm);
  final String value;
  final String confirm;
}

Future<_PassphraseEntry?> _askPassphrase(BuildContext context) {
  return showDialog<_PassphraseEntry>(
    context: context,
    builder: (ctx) => const _PassphraseDialog(),
  );
}

class _PassphraseDialog extends StatefulWidget {
  const _PassphraseDialog();

  @override
  State<_PassphraseDialog> createState() => _PassphraseDialogState();
}

class _PassphraseDialogState extends State<_PassphraseDialog> {
  final _value = TextEditingController();
  final _confirm = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _value.dispose();
    _confirm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Sync passphrase'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'This passphrase locks the note on this device. Nimiteim does not send it. '
            'A new device needs the same passphrase. If you lose it and every device, '
            'the locked copy cannot be opened.',
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _value,
            obscureText: true,
            decoration: const InputDecoration(labelText: 'Passphrase'),
          ),
          TextField(
            controller: _confirm,
            obscureText: true,
            decoration: const InputDecoration(labelText: 'Confirm passphrase'),
          ),
          if (_error != null) ...[
            const SizedBox(height: 8),
            Text(
              _error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () {
            final error = validateSyncPassphrase(_value.text, _confirm.text);
            if (error != null) {
              setState(() => _error = error);
              return;
            }
            Navigator.pop(
              context,
              _PassphraseEntry(_value.text, _confirm.text),
            );
          },
          child: const Text('Lock notes'),
        ),
      ],
    );
  }
}

class _LockNotesButton extends ConsumerWidget {
  const _LockNotesButton();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListTile(
      leading: const Icon(Icons.lock_outline),
      title: const Text('Send locked notes'),
      subtitle: const Text(
        'Locks each kept note, then sends the locked copy if you are signed in',
      ),
      onTap: () => _send(context, ref),
    );
  }

  Future<void> _send(BuildContext context, WidgetRef ref) async {
    final sync = ref.read(deviceSyncProvider);
    final messenger = ScaffoldMessenger.of(context);
    if (!sync.canSend) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Turn sync on and set a passphrase first.'),
        ),
      );
      return;
    }
    final meetings = ref.read(meetingMemoryProvider);
    final notes = await ref
        .read(deviceSyncProvider.notifier)
        .lockNotes(meetings);
    if (notes.isEmpty) {
      messenger.showSnackBar(
        const SnackBar(content: Text('There is no kept note to lock.')),
      );
      return;
    }
    final user = ref.read(authControllerProvider).user;
    final configured = ref.read(isSupabaseConfiguredProvider);
    if (user == null || !configured) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            'The notes are locked on this phone. Sign in to send the locked copy.',
          ),
        ),
      );
      return;
    }
    try {
      final client = ref.read(supabaseClientProvider);
      final result = await publishSealedNotes(
        sync,
        notes,
        signedIn: true,
        userId: user.id,
        upload: (row) async {
          await client.from('sealed_notes').upsert(row);
        },
      );
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            result == SyncSendResult.sent
                ? 'Sent ${notes.length} locked notes.'
                : 'The locked copy stayed on this phone.',
          ),
        ),
      );
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            'Could not send the locked copy. The notes stay on this phone.',
          ),
        ),
      );
    }
  }
}

class _ProfileSection extends StatelessWidget {
  const _ProfileSection({required this.user});
  final UserProfile? user;

  @override
  Widget build(BuildContext context) {
    final name = user?.displayName.isNotEmpty == true
        ? user!.displayName
        : 'Not signed in';
    final email = user?.email;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Row(
        children: [
          const NimiteimLogo(size: 48),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (email != null)
                  Text(
                    email,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
      child: Text(
        text,
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
          color: Theme.of(context).colorScheme.onSurfaceVariant,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _ConfigNotice extends StatelessWidget {
  const _ConfigNotice();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: scheme.tertiaryContainer.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Icon(Icons.info_outline, color: scheme.onTertiaryContainer),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Nimiteim is not configured. Add Supabase keys to mobile/.env '
                '(see .env.example) to enable sign in and meetings.',
                style: TextStyle(
                  color: scheme.onTertiaryContainer,
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
