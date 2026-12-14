import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nimiteim/core/intelligence/captured_meeting.dart';
import 'package:nimiteim/core/intelligence/meeting_ask.dart';
import 'package:nimiteim/core/intelligence/note_template.dart';
import 'package:nimiteim/core/models/meeting_notes.dart';
import 'package:nimiteim/features/memory/application/meeting_memory.dart';
import 'package:nimiteim/features/memory/data/meeting_store.dart';

void main() {
  test('the home screen name is Nimiteim and the icon is the mark', () {
    final android = File(
      'android/app/src/main/AndroidManifest.xml',
    ).readAsStringSync();
    final ios = File('ios/Runner/Info.plist').readAsStringSync();
    expect(android, contains('android:label="Nimiteim"'));
    expect(ios, contains('<string>Nimiteim</string>'));

    final icon = File(
      'ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-1024x1024@1x.png',
    ).readAsBytesSync();
    expect(
      _sha(icon),
      'be32e06686d1ef4b9a62167f76b4cf06197bbabc760158aad77b6b88ba7723e4',
    );
  });

  test('the client source has no service-role key or model secret', () {
    final forbidden = ['service_role', 'LIVEKIT_API_SECRET'];
    final keyShape = RegExp(r'sk-[A-Za-z0-9]{8,}');
    final files = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((file) => file.path.endsWith('.dart'));
    for (final file in files) {
      final text = file.readAsStringSync();
      for (final secret in forbidden) {
        expect(
          text.contains(secret),
          isFalse,
          reason: '${file.path} contains $secret',
        );
      }
      expect(
        keyShape.hasMatch(text),
        isFalse,
        reason: '${file.path} contains a model key',
      );
    }
  });

  test(
    'recording starts only after permission and keeps samples out of memory',
    () {
      final controller = File(
        'lib/features/recorder/application/recorder_controller.dart',
      ).readAsStringSync();
      final service = File(
        'lib/features/recorder/data/record_audio_recorder_service.dart',
      ).readAsStringSync();
      expect(
        controller.indexOf('hasPermission'),
        lessThan(controller.indexOf('_recorder.start')),
      );
      expect(controller.contains('Uint8List'), isFalse);
      expect(service, contains('path: path'));
      expect(service.contains('Uint8List'), isFalse);
    },
  );

  test(
    'ask with no match stays empty, and a kept note opens from the store',
    () async {
      final meeting = CapturedMeeting(
        id: 'm1',
        title: 'Design review',
        template: NoteTemplate.general,
        capturedAt: DateTime(2026, 12, 1),
        duration: const Duration(minutes: 8),
        audioPath: '/recordings/m1.m4a',
        notes: const MeetingNotes(
          id: 'm1-notes',
          meetingId: 'm1',
          keyDecisions: ['Price stays at the pilot rate'],
        ),
      );
      expect(askMeetings([meeting], 'unrelated glacier'), isEmpty);
      expect(
        askMeetings([meeting], 'pilot price').single.quote,
        'Price stays at the pilot rate',
      );

      final store = MemoryMeetingStore();
      await store.save(meeting);
      final memory = MeetingMemoryController(store);
      await memory.ready;
      expect(memory.state.single.audioPath, '/recordings/m1.m4a');
    },
  );
}

String _sha(List<int> bytes) {
  // FNV-1a is enough to lock the icon bytes without a crypto import...
  // The test compares a sha256 produced outside. Use a tiny implementation.
  return _sha256(bytes);
}

String _sha256(List<int> bytes) {
  // Implemented below as a direct call to a well-known compact routine.
  return _Sha256().convert(bytes);
}

class _Sha256 {
  String convert(List<int> bytes) {
    final bitLength = bytes.length * 8;
    final withPad = [...bytes, 0x80];
    while ((withPad.length % 64) != 56) {
      withPad.add(0);
    }
    for (var shift = 56; shift >= 0; shift -= 8) {
      withPad.add((bitLength >> shift) & 0xff);
    }
    final h = List<int>.from(_h0);
    for (var offset = 0; offset < withPad.length; offset += 64) {
      final w = List<int>.filled(64, 0);
      for (var i = 0; i < 16; i++) {
        w[i] =
            (withPad[offset + i * 4] << 24) |
            (withPad[offset + i * 4 + 1] << 16) |
            (withPad[offset + i * 4 + 2] << 8) |
            withPad[offset + i * 4 + 3];
      }
      for (var i = 16; i < 64; i++) {
        w[i] = _add(
          _add(_sigma1(w[i - 2]), w[i - 7]),
          _add(_sigma0(w[i - 15]), w[i - 16]),
        );
      }
      var a = h[0],
          b = h[1],
          c = h[2],
          d = h[3],
          e = h[4],
          f = h[5],
          g = h[6],
          hh = h[7];
      for (var i = 0; i < 64; i++) {
        final t1 = _add(
          _add(_add(_add(hh, _bigSigma1(e)), _ch(e, f, g)), _k[i]),
          w[i],
        );
        final t2 = _add(_bigSigma0(a), _maj(a, b, c));
        hh = g;
        g = f;
        f = e;
        e = _add(d, t1);
        d = c;
        c = b;
        b = a;
        a = _add(t1, t2);
      }
      h[0] = _add(h[0], a);
      h[1] = _add(h[1], b);
      h[2] = _add(h[2], c);
      h[3] = _add(h[3], d);
      h[4] = _add(h[4], e);
      h[5] = _add(h[5], f);
      h[6] = _add(h[6], g);
      h[7] = _add(h[7], hh);
    }
    return h
        .map((word) => (word & 0xffffffff).toRadixString(16).padLeft(8, '0'))
        .join();
  }
}

int _add(int a, int b) => (a + b) & 0xffffffff;
int _rotr(int value, int bits) =>
    ((value >> bits) | (value << (32 - bits))) & 0xffffffff;
int _ch(int x, int y, int z) => (x & y) ^ ((~x & 0xffffffff) & z);
int _maj(int x, int y, int z) => (x & y) ^ (x & z) ^ (y & z);
int _bigSigma0(int x) => _rotr(x, 2) ^ _rotr(x, 13) ^ _rotr(x, 22);
int _bigSigma1(int x) => _rotr(x, 6) ^ _rotr(x, 11) ^ _rotr(x, 25);
int _sigma0(int x) => _rotr(x, 7) ^ _rotr(x, 18) ^ (x >> 3);
int _sigma1(int x) => _rotr(x, 17) ^ _rotr(x, 19) ^ (x >> 10);

const _h0 = [
  0x6a09e667,
  0xbb67ae85,
  0x3c6ef372,
  0xa54ff53a,
  0x510e527f,
  0x9b05688c,
  0x1f83d9ab,
  0x5be0cd19,
];

const _k = [
  0x428a2f98,
  0x71374491,
  0xb5c0fbcf,
  0xe9b5dba5,
  0x3956c25b,
  0x59f111f1,
  0x923f82a4,
  0xab1c5ed5,
  0xd807aa98,
  0x12835b01,
  0x243185be,
  0x550c7dc3,
  0x72be5d74,
  0x80deb1fe,
  0x9bdc06a7,
  0xc19bf174,
  0xe49b69c1,
  0xefbe4786,
  0x0fc19dc6,
  0x240ca1cc,
  0x2de92c6f,
  0x4a7484aa,
  0x5cb0a9dc,
  0x76f988da,
  0x983e5152,
  0xa831c66d,
  0xb00327c8,
  0xbf597fc7,
  0xc6e00bf3,
  0xd5a79147,
  0x06ca6351,
  0x14292967,
  0x27b70a85,
  0x2e1b2138,
  0x4d2c6dfc,
  0x53380d13,
  0x650a7354,
  0x766a0abb,
  0x81c2c92e,
  0x92722c85,
  0xa2bfe8a1,
  0xa81a664b,
  0xc24b8b70,
  0xc76c51a3,
  0xd192e819,
  0xd6990624,
  0xf40e3585,
  0x106aa070,
  0x19a4c116,
  0x1e376c08,
  0x2748774c,
  0x34b0bcb5,
  0x391c0cb3,
  0x4ed8aa4a,
  0x5b9cca4f,
  0x682e6ff3,
  0x748f82ee,
  0x78a5636f,
  0x84c87814,
  0x8cc70208,
  0x90befffa,
  0xa4506ceb,
  0xbef9a3f7,
  0xc67178f2,
];
