/// Microphone capture behind the recorder. Tests supply a fake.
abstract class AudioRecorderService {
  Future<bool> hasPermission();
  Future<void> start(String path);
  Future<void> pause();
  Future<void> resume();
  Future<String?> stop();
}

/// Where a new recording file should live, and how to drop one the user discards.
abstract class RecordingPathProvider {
  Future<String> newRecordingPath();
  Future<void> deleteIfPresent(String path);
}
