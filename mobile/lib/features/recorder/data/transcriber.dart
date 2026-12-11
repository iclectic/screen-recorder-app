import 'dart:developer' as developer;
import 'dart:io';

/// Why a transcript did not come back. Logged as the code only.
enum TranscriptErrorCode { silence, failed, unsupported }

/// One line from a local transcription, before it belongs to a meeting.
class TimedUtterance {
  const TimedUtterance({
    required this.startMs,
    required this.endMs,
    required this.text,
  });

  final int startMs;
  final int endMs;
  final String text;
}

/// Segments, or a typed error. Never both a useful transcript and an error.
class TranscriptResult {
  const TranscriptResult.lines(this.lines) : error = null;

  const TranscriptResult._error(this.error) : lines = const [];

  final List<TimedUtterance> lines;
  final TranscriptErrorCode? error;

  /// What the review screen says. It does not include the audio path.
  String? get notice => switch (error) {
    TranscriptErrorCode.silence =>
      'No speech was heard. The audio file was kept.',
    TranscriptErrorCode.failed =>
      'Transcription failed. The audio file was kept.',
    TranscriptErrorCode.unsupported =>
      'This device cannot transcribe on its own yet. The audio file was kept.',
    null => null,
  };

  factory TranscriptResult.silence() =>
      const TranscriptResult._error(TranscriptErrorCode.silence);

  factory TranscriptResult.failed() =>
      const TranscriptResult._error(TranscriptErrorCode.failed);

  factory TranscriptResult.unsupported() =>
      const TranscriptResult._error(TranscriptErrorCode.unsupported);
}

/// Turns an audio file into text. Implementations must not upload the file.
abstract class Transcriber {
  Future<TranscriptResult> transcribe(String audioPath);
}

/// Local speech decoder. Null means this device has no on-device model.
///
/// A decoder reads the file and returns lines. It does not take a network
/// client, a URL, or the transcript text of a previous meeting.
abstract class LocalSpeechDecoder {
  Future<List<TimedUtterance>?> decode(String audioPath);
}

/// The phone has no bundled speech model yet. The file stays on device.
class UnavailableLocalDecoder implements LocalSpeechDecoder {
  const UnavailableLocalDecoder();

  @override
  Future<List<TimedUtterance>?> decode(String audioPath) async => null;
}

/// Reads the recording on this device and never sends it anywhere.
class OnDeviceTranscriber implements Transcriber {
  OnDeviceTranscriber({
    LocalSpeechDecoder? decoder,
    void Function(TranscriptErrorCode code)? log,
  }) : _decoder = decoder ?? const UnavailableLocalDecoder(),
       _log = log ?? logTranscriptCode;

  final LocalSpeechDecoder _decoder;
  final void Function(TranscriptErrorCode code) _log;

  @override
  Future<TranscriptResult> transcribe(String audioPath) async {
    try {
      final file = File(audioPath);
      if (!await file.exists()) {
        _log(TranscriptErrorCode.failed);
        return TranscriptResult.failed();
      }
      if (await file.length() == 0) {
        _log(TranscriptErrorCode.silence);
        return TranscriptResult.silence();
      }
      final lines = await _decoder.decode(audioPath);
      if (lines == null) {
        _log(TranscriptErrorCode.unsupported);
        return TranscriptResult.unsupported();
      }
      final spoken = [
        for (final line in lines)
          if (line.text.trim().isNotEmpty) line,
      ];
      if (spoken.isEmpty) {
        _log(TranscriptErrorCode.silence);
        return TranscriptResult.silence();
      }
      return TranscriptResult.lines(spoken);
    } catch (_) {
      _log(TranscriptErrorCode.failed);
      return TranscriptResult.failed();
    }
  }
}

/// Logs the code and nothing else. The transcript text is not available here.
void logTranscriptCode(TranscriptErrorCode code) {
  developer.log(code.name, name: 'nimiteim.transcript');
}
