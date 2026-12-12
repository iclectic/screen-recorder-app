import 'note_template.dart';

/// Where a shape's field is stored.
///
/// The brief reads decisions and actions. Ask reads the summary, decisions,
/// actions, and points. A field keeps its own label on the review screen.
enum NoteSlot { summary, decision, action, point }

/// One labeled box for a note shape.
class NoteFieldSpec {
  const NoteFieldSpec(this.name, this.cues, this.slot);

  final String name;

  /// Lower-case labels a transcript line can start with.
  final List<String> cues;
  final NoteSlot slot;
}

/// The three fields a shape promised. Order is the order on the review screen.
List<NoteFieldSpec> fieldsFor(NoteTemplate template) => switch (template) {
  NoteTemplate.standup => const [
    NoteFieldSpec('What moved', ['what moved'], NoteSlot.summary),
    NoteFieldSpec('What is blocked', ['what is blocked'], NoteSlot.action),
    NoteFieldSpec('Who is next', ['who is next'], NoteSlot.action),
  ],
  NoteTemplate.client => const [
    NoteFieldSpec('What they asked', [
      'what they asked',
      'what the client asked',
    ], NoteSlot.summary),
    NoteFieldSpec('What you promised', [
      'what you promised',
      'what we promised',
    ], NoteSlot.decision),
    NoteFieldSpec('When you follow up', [
      'when you follow up',
      'when we follow up',
    ], NoteSlot.action),
  ],
  NoteTemplate.interview => const [
    NoteFieldSpec('The role', ['the role'], NoteSlot.point),
    NoteFieldSpec('The signal', ['the signal'], NoteSlot.summary),
    NoteFieldSpec('The decision still open', [
      'the decision still open',
      'decision still open',
    ], NoteSlot.decision),
  ],
  NoteTemplate.oneOnOne => const [
    NoteFieldSpec('What they needed', ['what they needed'], NoteSlot.summary),
    NoteFieldSpec('What you agreed', [
      'what you agreed',
      'what we agreed',
    ], NoteSlot.decision),
    NoteFieldSpec('The follow-up', [
      'the follow-up',
      'the follow up',
    ], NoteSlot.action),
  ],
  NoteTemplate.decisions => const [
    NoteFieldSpec('The decision', ['the decision'], NoteSlot.decision),
    NoteFieldSpec('The owner', ['the owner'], NoteSlot.action),
    NoteFieldSpec('What happens if it slips', [
      'what happens if it slips',
    ], NoteSlot.point),
  ],
  NoteTemplate.general => const [
    NoteFieldSpec('Summary', ['summary'], NoteSlot.summary),
    NoteFieldSpec('Points', ['points', 'point'], NoteSlot.point),
    NoteFieldSpec('Decisions', ['decisions', 'decision'], NoteSlot.decision),
  ],
};

/// One filled or empty field.
class NoteField {
  const NoteField({required this.name, required this.text, required this.slot});

  final String name;
  final String text;
  final NoteSlot slot;
}

/// A draft sitting in the review fields. Empty text means the transcript
/// never stated that field. Nothing here is invented.
class NoteDraft {
  const NoteDraft({required this.template, required this.fields, this.notice});

  final NoteTemplate template;
  final List<NoteField> fields;

  /// Set when a network draft did not run. It does not contain transcript text.
  final String? notice;

  static const nothingSent =
      'Nothing was sent. Network drafting is not set up.';

  String textFor(String name) {
    for (final field in fields) {
      if (field.name == name) return field.text;
    }
    return '';
  }

  bool get hasText => fields.any((field) => field.text.trim().isNotEmpty);
}

/// Reads a transcript and fills the shape's fields. Implementations that
/// need the network say so with [usesNetwork].
abstract class NoteDrafter {
  bool get usesNetwork;

  Future<NoteDraft> draft(NoteTemplate template, List<String> lines);
}

/// Fills a shape from lines that name its fields. It does not call a model
/// and it does not invent a line the transcript did not state.
class OnDeviceNoteDrafter implements NoteDrafter {
  const OnDeviceNoteDrafter();

  @override
  bool get usesNetwork => false;

  @override
  Future<NoteDraft> draft(NoteTemplate template, List<String> lines) async {
    final specs = fieldsFor(template);
    final found = <String, List<String>>{};
    final cues = [
      for (final spec in specs)
        for (final cue in spec.cues) (spec: spec, cue: cue),
    ]..sort((a, b) => b.cue.length.compareTo(a.cue.length));

    for (final raw in lines) {
      for (final part in raw.split(RegExp(r'\r?\n'))) {
        final body = _withoutSpeaker(part, specs);
        if (body.isEmpty) continue;
        for (final candidate in cues) {
          final value = _readCue(body, candidate.cue);
          if (value == null) continue;
          found.putIfAbsent(candidate.spec.name, () => []).add(value);
          break;
        }
      }
    }

    return NoteDraft(
      template: template,
      fields: [
        for (final spec in specs)
          NoteField(
            name: spec.name,
            slot: spec.slot,
            text: (found[spec.name] ?? const []).join('\n'),
          ),
      ],
    );
  }
}

/// Drafts only when [send] is called. Constructing it does not send anything.
class NetworkNoteDrafter implements NoteDrafter {
  const NetworkNoteDrafter({required this.send});

  final Future<NoteDraft> Function(NoteTemplate template, List<String> lines)
  send;

  @override
  bool get usesNetwork => true;

  @override
  Future<NoteDraft> draft(NoteTemplate template, List<String> lines) {
    return send(template, lines);
  }
}

/// Used when the button is tapped and no network drafter is configured.
/// It does not open a connection and it does not read the lines into a log.
Future<NoteDraft> unavailableNetworkDraft(
  NoteTemplate template,
  List<String> lines,
) async {
  return NoteDraft(
    template: template,
    notice: NoteDraft.nothingSent,
    fields: [
      for (final spec in fieldsFor(template))
        NoteField(name: spec.name, text: '', slot: spec.slot),
    ],
  );
}

/// The text Keep should store for the fields the person left on screen.
class KeptFields {
  const KeptFields({
    required this.summary,
    required this.decisionsText,
    required this.actionsText,
    required this.pointsText,
  });

  final String summary;
  final String decisionsText;
  final String actionsText;
  final String pointsText;
}

KeptFields keepFields(NoteTemplate template, List<String> fieldTexts) {
  final specs = fieldsFor(template);
  final summaries = <String>[];
  final decisions = <String>[];
  final actions = <String>[];
  final points = <String>[];
  for (var i = 0; i < specs.length && i < fieldTexts.length; i++) {
    final text = fieldTexts[i].trim();
    if (text.isEmpty) continue;
    final lines = _nonEmptyLines(text);
    switch (specs[i].slot) {
      case NoteSlot.summary:
        summaries.add(text);
      case NoteSlot.decision:
        decisions.addAll(lines);
      case NoteSlot.action:
        actions.addAll(lines);
      case NoteSlot.point:
        points.addAll(lines);
    }
  }
  var summary = summaries.join('\n\n');
  if (summary.isEmpty && decisions.isNotEmpty) {
    summary = decisions.join('\n');
  }
  return KeptFields(
    summary: summary,
    decisionsText: decisions.join('\n'),
    actionsText: actions.join('\n'),
    pointsText: points.join('\n'),
  );
}

String _withoutSpeaker(String line, List<NoteFieldSpec> specs) {
  final trimmed = line.trim();
  final match = RegExp(r'^([^:]{1,40}):\s*(.+)$').firstMatch(trimmed);
  if (match == null) return trimmed;
  final left = match.group(1)!.trim().toLowerCase();
  for (final spec in specs) {
    for (final cue in spec.cues) {
      if (left == cue || left.startsWith(cue)) return trimmed;
    }
  }
  return match.group(2)!.trim();
}

String? _readCue(String body, String cue) {
  if (body.length <= cue.length) return null;
  if (!body.toLowerCase().startsWith(cue)) return null;
  final boundary = body.substring(cue.length);
  if (RegExp(r'^[A-Za-z0-9]').hasMatch(boundary)) return null;
  var rest = boundary.trimLeft();
  if (rest.isEmpty) return null;
  if (rest.startsWith(':') || rest.startsWith('-') || rest.startsWith('—')) {
    rest = rest.substring(1).trim();
  } else if (rest.toLowerCase().startsWith('is ')) {
    rest = rest.substring(3).trim();
  } else {
    return null;
  }
  if (rest.isEmpty) return null;
  return rest;
}

List<String> _nonEmptyLines(String raw) {
  return raw
      .split(RegExp(r'\r?\n'))
      .map((line) => line.trim())
      .where((line) => line.isNotEmpty)
      .toList();
}
