import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

/// Hands the note to the system share sheet. It does not upload the recording.
abstract class NoteShare {
  Future<void> share(String markdown, {required String title});
}

class ShareSheetNoteShare implements NoteShare {
  const ShareSheetNoteShare();

  @override
  Future<void> share(String markdown, {required String title}) {
    return Share.share(markdown, subject: title);
  }
}

final noteShareProvider = Provider<NoteShare>((ref) {
  return const ShareSheetNoteShare();
});
