import 'calendar_brief.dart';

/// How long before a meeting the consent offer can appear.
const consentLead = Duration(hours: 24);

/// A note to the other people. It never carries the recording.
class ConsentNote {
  const ConsentNote({
    required this.subject,
    required this.body,
    required this.recipients,
  });

  final String subject;
  final String body;
  final List<String> recipients;
}

class ConsentDelivery {
  const ConsentDelivery({required this.sent, required this.notice});

  /// True only when a mail transport actually accepted the note.
  final bool sent;
  final String notice;
}

/// Sends the consent note. The note is the only content.
abstract class ConsentMailer {
  Future<ConsentDelivery> send(ConsentNote note);
}

/// This build has no mail account. The tap still names the recipients.
class LocalConsentMailer implements ConsentMailer {
  const LocalConsentMailer();

  @override
  Future<ConsentDelivery> send(ConsentNote note) async {
    final people = note.recipients.join(', ');
    return ConsentDelivery(
      sent: false,
      notice:
          'This build does not send mail yet. The note is ready for $people.',
    );
  }
}

/// The offer is for the 24 hours before an event that has attendees.
bool consentOfferOpen(CalendarEvent event, DateTime now) {
  if (event.attendees.every((person) => person.trim().isEmpty)) return false;
  if (now.isAfter(event.startsAt)) return false;
  return event.startsAt.difference(now) <= consentLead;
}

/// The body says a recording will be made on this device.
/// It is built only from the event title and the attendees.
ConsentNote? consentNoteFor(CalendarEvent event) {
  final recipients = [
    for (final person in event.attendees)
      if (person.trim().isNotEmpty) person.trim(),
  ];
  if (recipients.isEmpty) return null;
  return ConsentNote(
    subject: 'Recording on my device',
    body:
        'I will record ${event.title} on my device. '
        'The recording stays on that device. '
        'This note does not include the audio or a transcript.',
    recipients: recipients,
  );
}
