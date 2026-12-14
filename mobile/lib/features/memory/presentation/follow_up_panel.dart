import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/intelligence/captured_meeting.dart';
import '../../../core/intelligence/follow_up.dart';

/// Drafts a follow-up from one kept meeting and copies it. Nothing is sent.
class FollowUpPanel extends StatefulWidget {
  const FollowUpPanel({
    super.key,
    required this.meeting,
    this.buttonLabel = 'Draft follow-up',
    this.clipboard,
  });

  final CapturedMeeting meeting;
  final String buttonLabel;

  /// Defaults to the device clipboard. Tests pass a clipboard that stores text.
  final TextClipboard? clipboard;

  @override
  State<FollowUpPanel> createState() => _FollowUpPanelState();
}

class _FollowUpPanelState extends State<FollowUpPanel> {
  FollowUpDraft? _draft;
  TextEditingController? _text;
  var _copied = false;

  @override
  void didUpdateWidget(FollowUpPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.meeting.id != widget.meeting.id) {
      _text?.dispose();
      _text = null;
      _draft = null;
      _copied = false;
    }
  }

  @override
  void dispose() {
    _text?.dispose();
    super.dispose();
  }

  void _open() {
    final draft = draftFollowUp(widget.meeting);
    _text?.dispose();
    setState(() {
      _draft = draft;
      _text = TextEditingController(text: draft.text);
      _copied = false;
    });
  }

  Future<void> _copy() async {
    final text = _text?.text ?? '';
    if (text.trim().isEmpty) return;
    await copyFollowUp(text, widget.clipboard ?? const _FlutterClipboard());
    if (!mounted) return;
    setState(() => _copied = true);
  }

  @override
  Widget build(BuildContext context) {
    final draft = _draft;
    final field = _text;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: OutlinedButton(
            onPressed: _open,
            child: Text(widget.buttonLabel),
          ),
        ),
        if (draft != null && field != null) ...[
          const SizedBox(height: 8),
          TextField(
            controller: field,
            minLines: 6,
            maxLines: 14,
            decoration: const InputDecoration(
              border: OutlineInputBorder(),
              labelText: 'Follow-up',
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'From these lines',
            style: Theme.of(context).textTheme.labelLarge,
          ),
          for (final quote in draft.quotes)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text('${quote.source} · ${quote.text}'),
            ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: FilledButton(
              onPressed: _copy,
              child: Text(_copied ? 'Copied' : 'Copy'),
            ),
          ),
        ],
      ],
    );
  }
}

class _FlutterClipboard implements TextClipboard {
  const _FlutterClipboard();

  @override
  Future<void> write(String text) {
    return Clipboard.setData(ClipboardData(text: text));
  }
}
