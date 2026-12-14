import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/intelligence/captured_meeting.dart';
import '../../../core/intelligence/device_sync.dart';
import '../../../core/intelligence/note_seal.dart';

class DeviceSyncController extends StateNotifier<DeviceSync> {
  DeviceSyncController() : super(const DeviceSync());

  /// Held in memory for this run. It is not written to the note or the server.
  String? _passphrase;

  void setEnabled(bool enabled) {
    if (!enabled) {
      _passphrase = null;
      state = const DeviceSync();
      return;
    }
    state = DeviceSync(enabled: true, passphraseReady: _passphrase != null);
  }

  /// Returns an error message, or null when the passphrase is stored for this run.
  String? setPassphrase(String value, String confirm) {
    final error = validateSyncPassphrase(value, confirm);
    if (error != null) return error;
    _passphrase = value;
    state = const DeviceSync(enabled: true, passphraseReady: true);
    return null;
  }

  Future<List<SealedNote>> lockNotes(List<CapturedMeeting> meetings) {
    final passphrase = _passphrase;
    if (!state.canSend || passphrase == null || meetings.isEmpty) {
      return Future.value(const []);
    }
    return sealMeetings(meetings, passphrase: passphrase);
  }
}

final deviceSyncProvider =
    StateNotifierProvider<DeviceSyncController, DeviceSync>((ref) {
      return DeviceSyncController();
    });
