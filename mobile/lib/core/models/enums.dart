/// The kind of capture a meeting originated from.
///
/// The mobile app initially uses [inPerson], [conference], and [voiceMemo].
/// [desktopCapture] exists for compatibility with the future Nutrivoya
/// desktop client and is not created by the mobile app.
enum MeetingType {
  inPerson,
  conference,
  voiceMemo,
  desktopCapture;

  static MeetingType fromString(String? value) {
    return switch (value) {
      'in_person' || 'inPerson' => MeetingType.inPerson,
      'conference' => MeetingType.conference,
      'voice_memo' || 'voiceMemo' => MeetingType.voiceMemo,
      'desktop_capture' || 'desktopCapture' => MeetingType.desktopCapture,
      _ => MeetingType.inPerson,
    };
  }

  String get wireName => switch (this) {
    MeetingType.inPerson => 'in_person',
    MeetingType.conference => 'conference',
    MeetingType.voiceMemo => 'voice_memo',
    MeetingType.desktopCapture => 'desktop_capture',
  };

  /// Human-readable label for UI.
  String get label => switch (this) {
    MeetingType.inPerson => 'In-person',
    MeetingType.conference => 'Conference',
    MeetingType.voiceMemo => 'Voice memo',
    MeetingType.desktopCapture => 'Desktop',
  };
}

/// Lifecycle status of a meeting/recording pipeline.
enum MeetingStatus {
  scheduled,
  ready,
  recording,
  uploading,
  processing,
  completed,
  failed;

  static MeetingStatus fromString(String? value) {
    return switch (value) {
      'scheduled' => MeetingStatus.scheduled,
      'ready' => MeetingStatus.ready,
      'recording' => MeetingStatus.recording,
      'uploading' => MeetingStatus.uploading,
      'processing' => MeetingStatus.processing,
      'completed' => MeetingStatus.completed,
      'failed' => MeetingStatus.failed,
      _ => MeetingStatus.scheduled,
    };
  }

  String get wireName => name;

  /// User-facing label.
  String get label => switch (this) {
    MeetingStatus.scheduled => 'Scheduled',
    MeetingStatus.ready => 'Ready',
    MeetingStatus.recording => 'Recording',
    MeetingStatus.uploading => 'Uploading',
    MeetingStatus.processing => 'Processing',
    MeetingStatus.completed => 'Completed',
    MeetingStatus.failed => 'Failed',
  };

  /// Whether the meeting is still moving through the pipeline.
  bool get isInProgress =>
      this == MeetingStatus.recording ||
      this == MeetingStatus.uploading ||
      this == MeetingStatus.processing;

  bool get isTerminal =>
      this == MeetingStatus.completed || this == MeetingStatus.failed;
}

/// Where a recording physically came from.
enum RecordingSourceType {
  mobileMicrophone,
  livekitConference,
  desktopCapture;

  static RecordingSourceType fromString(String? value) {
    return switch (value) {
      'mobile_microphone' ||
      'mobileMicrophone' => RecordingSourceType.mobileMicrophone,
      'livekit_conference' ||
      'livekitConference' => RecordingSourceType.livekitConference,
      'desktop_capture' ||
      'desktopCapture' => RecordingSourceType.desktopCapture,
      _ => RecordingSourceType.mobileMicrophone,
    };
  }

  String get wireName => switch (this) {
    RecordingSourceType.mobileMicrophone => 'mobile_microphone',
    RecordingSourceType.livekitConference => 'livekit_conference',
    RecordingSourceType.desktopCapture => 'desktop_capture',
  };
}

/// Status of an action item extracted from a meeting.
enum ActionItemStatus {
  open,
  completed;

  static ActionItemStatus fromString(String? value) {
    return switch (value) {
      'completed' => ActionItemStatus.completed,
      _ => ActionItemStatus.open,
    };
  }

  String get wireName => name;

  String get label => switch (this) {
    ActionItemStatus.open => 'Open',
    ActionItemStatus.completed => 'Completed',
  };
}
