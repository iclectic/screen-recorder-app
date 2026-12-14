import 'captured_meeting.dart';

/// Whether a kept note may leave this device. Off is the fresh-install state.
class DeviceSync {
  const DeviceSync({this.enabled = false});

  final bool enabled;

  bool get isOff => !enabled;

  String get notice => enabled
      ? 'Sync is on. This build cannot encrypt the note, so the server can read it.'
      : 'Sync is off. Notes stay on this device.';
}

/// Sends notes only when sync is on. The off state does not call [upload].
void publishKeptNotes(
  DeviceSync sync,
  List<CapturedMeeting> meetings, {
  void Function()? upload,
}) {
  if (sync.isOff || meetings.isEmpty) return;
  upload?.call();
}
