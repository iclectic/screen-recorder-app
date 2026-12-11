/// Something that happened to a live recording. The controller decides the
/// ending. The service only reports it.
enum RecordingIncident {
  /// Another app took the microphone. The controller pauses if resume is possible.
  micInterrupted,

  /// The system permission was removed while the file was open.
  permissionRevoked,

  /// The file can no longer be written.
  diskFull,
}

/// Microphone capture behind the recorder. Tests supply a fake.
abstract class AudioRecorderService {
  Future<bool> hasPermission();

  /// Opens [path] and writes into it for the whole take, not only at stop.
  Future<void> start(String path);
  Future<void> pause();
  Future<void> resume();
  Future<String?> stop();

  /// True only while the platform recorder is writing the file.
  bool get isCapturing;

  /// Pause, rather than stop, is possible after [RecordingIncident.micInterrupted].
  bool get canResumeAfterInterruption;

  /// True only when a system indicator stays visible if the app leaves the screen.
  ///
  /// There is no foreground notification or iOS background-audio mode yet, so
  /// the phone implementation returns false and the controller stops the take.
  bool get keepsIndicatorWhenBackgrounded;

  Stream<RecordingIncident> get incidents;
}

/// Where a new recording file should live, and how to drop one the user discards.
abstract class RecordingPathProvider {
  Future<String> newRecordingPath();
  Future<void> deleteIfPresent(String path);
}
