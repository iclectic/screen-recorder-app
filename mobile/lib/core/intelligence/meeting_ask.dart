import 'captured_meeting.dart';

/// A line Nimiteim can point at. This is search over text you kept, not a
/// generated answer and not a call to a model.
class MeetingAskHit {
  const MeetingAskHit({
    required this.meetingId,
    required this.meetingTitle,
    required this.quote,
    required this.source,
    this.startMs,
    this.segmentId,
  });

  final String meetingId;
  final String meetingTitle;
  final String quote;

  /// Speaker label, or Summary / Decision / Action / Point.
  final String source;

  /// Start of the quoted transcript line, when the hit is a transcript line.
  final int? startMs;

  /// Id of that transcript line, so the meeting screen can scroll to it.
  final String? segmentId;

  /// `MM:SS` or `H:MM:SS`. Empty when this hit is not a timed line.
  String get formattedStart {
    final ms = startMs;
    if (ms == null || ms < 0) return '';
    final totalSeconds = ms ~/ 1000;
    final hours = totalSeconds ~/ 3600;
    final minutes = (totalSeconds % 3600) ~/ 60;
    final seconds = totalSeconds % 60;
    final mm = minutes.toString().padLeft(2, '0');
    final ss = seconds.toString().padLeft(2, '0');
    return hours > 0 ? '$hours:$mm:$ss' : '$mm:$ss';
  }

  String get citation {
    final time = formattedStart;
    return [source, meetingTitle, if (time.isNotEmpty) time].join(' · ');
  }
}

const _stopWords = {
  'the',
  'and',
  'for',
  'was',
  'were',
  'what',
  'who',
  'did',
  'say',
  'said',
  'about',
  'this',
  'that',
  'with',
  'from',
  'have',
  'has',
  'had',
  'you',
  'your',
  'our',
  'any',
  'how',
  'why',
  'when',
  'where',
  'meeting',
  'meetings',
};

/// Finds lines in [meetings] that share words with [question].
///
/// Returns at most [limit] hits, highest overlap first. A question made only
/// of stop-words returns nothing, so "what was said" does not match every line.
List<MeetingAskHit> askMeetings(
  List<CapturedMeeting> meetings,
  String question, {
  int limit = 5,
}) {
  final terms = _terms(question);
  if (terms.isEmpty) return const [];

  final scored = <_ScoredHit>[];
  for (final meeting in meetings) {
    void consider(
      String quote,
      String source, {
      int? startMs,
      String? segmentId,
    }) {
      final text = quote.trim();
      if (text.isEmpty) return;
      final score = _score(text, terms);
      if (score <= 0) return;
      scored.add(
        _ScoredHit(
          score,
          MeetingAskHit(
            meetingId: meeting.id,
            meetingTitle: meeting.title,
            quote: text,
            source: source,
            startMs: startMs,
            segmentId: segmentId,
          ),
        ),
      );
    }

    final summary = meeting.notes.summary;
    if (summary != null) consider(summary, 'Summary');
    for (final decision in meeting.notes.keyDecisions) {
      consider(decision, 'Decision');
    }
    for (final point in meeting.notes.keyPoints) {
      consider(point, 'Point');
    }
    for (final action in meeting.actions) {
      consider(action.description, 'Action');
    }
    for (final segment in meeting.transcript) {
      consider(
        segment.text,
        segment.speakerLabel?.trim().isNotEmpty == true
            ? segment.speakerLabel!.trim()
            : 'Transcript',
        startMs: segment.startMs,
        segmentId: segment.id,
      );
    }
  }

  scored.sort((a, b) => b.score.compareTo(a.score));
  return scored.take(limit).map((hit) => hit.hit).toList();
}

class _ScoredHit {
  const _ScoredHit(this.score, this.hit);
  final int score;
  final MeetingAskHit hit;
}

Set<String> _terms(String question) {
  return question
      .toLowerCase()
      .split(RegExp(r'[^a-z0-9]+'))
      .where((word) => word.length >= 3 && !_stopWords.contains(word))
      .toSet();
}

int _score(String text, Set<String> terms) {
  final words = text
      .toLowerCase()
      .split(RegExp(r'[^a-z0-9]+'))
      .where((word) => word.isNotEmpty)
      .toSet();
  var score = 0;
  for (final term in terms) {
    if (words.contains(term)) score += 1;
  }
  if (score == terms.length && terms.length > 1) score += 1;
  return score;
}
