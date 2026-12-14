import 'captured_meeting.dart';
import 'note_seal.dart';

/// Whether a kept note may leave this device. Off is the fresh-install state.
class DeviceSync {
  const DeviceSync({this.enabled = false, this.passphraseReady = false});

  final bool enabled;

  /// A passphrase is held on this device. It is not part of this object.
  final bool passphraseReady;

  bool get isOff => !enabled;

  bool get canSend => enabled && passphraseReady;

  String get notice {
    if (!enabled) return 'Sync is off. Notes stay on this device.';
    if (!passphraseReady) {
      return 'Sync is on. Set a sync passphrase to lock the note before it leaves this device.';
    }
    return 'Sync is on. The note is locked on this device before it is sent. '
        'The server stores that locked copy and cannot read it.';
  }
}

/// A readable note is never the upload. Call [publishSealedNotes] with a locked copy.
void publishKeptNotes(
  DeviceSync sync,
  List<CapturedMeeting> meetings, {
  void Function()? upload,
}) {
  if (sync.isOff || meetings.isEmpty || upload != null) return;
}

enum SyncSendResult { skipped, sent }

/// Sends locked notes only when sync is on, a passphrase is set, and someone is signed in.
Future<SyncSendResult> publishSealedNotes(
  DeviceSync sync,
  List<SealedNote> notes, {
  required bool signedIn,
  required String userId,
  Future<void> Function(Map<String, Object> row)? upload,
}) async {
  if (!sync.canSend || !signedIn || notes.isEmpty || upload == null) {
    return SyncSendResult.skipped;
  }
  for (final note in notes) {
    await upload(sealedNoteRow(userId: userId, note: note));
  }
  return SyncSendResult.sent;
}

/// The passphrase that locks a note. It never goes to the server.
String? validateSyncPassphrase(String value, String confirm) {
  if (value.length < 8) return 'Use at least 8 characters.';
  if (value != confirm) return 'The two passphrases do not match.';
  return null;
}
