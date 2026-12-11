/// The shape of the notes taken for a conversation.
///
/// Chosen before recording starts, so the review screen matches the meeting
/// instead of a single generic summary.
enum NoteTemplate {
  general,
  standup,
  client,
  interview,
  oneOnOne,
  decisions;

  String get label => switch (this) {
    NoteTemplate.general => 'General',
    NoteTemplate.standup => 'Standup',
    NoteTemplate.client => 'Client call',
    NoteTemplate.interview => 'Interview',
    NoteTemplate.oneOnOne => '1:1',
    NoteTemplate.decisions => 'Decisions',
  };

  String get blurb => switch (this) {
    NoteTemplate.general =>
      'A short summary, the points that mattered, and what was decided.',
    NoteTemplate.standup =>
      'What moved, what is blocked, and who does the next thing.',
    NoteTemplate.client =>
      'What the client asked for, what you promised, and when you follow up.',
    NoteTemplate.interview =>
      'The role, the signal you heard, and the decision you still owe.',
    NoteTemplate.oneOnOne =>
      'What they need, what you agreed, and what you will follow up.',
    NoteTemplate.decisions =>
      'The decision, who owns it, and what happens if it slips.',
  };

  String get summaryHint => switch (this) {
    NoteTemplate.general => 'What happened, in a few sentences',
    NoteTemplate.standup => 'What moved since last time',
    NoteTemplate.client => 'What the client needs from you',
    NoteTemplate.interview => 'The signal worth remembering',
    NoteTemplate.oneOnOne => 'What they needed from this conversation',
    NoteTemplate.decisions => 'The decision, in one paragraph',
  };
}
