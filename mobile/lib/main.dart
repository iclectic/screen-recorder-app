import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app/app.dart';
import 'core/config/app_config.dart';
import 'core/intelligence/speaker_names.dart';
import 'features/memory/application/meeting_memory.dart';
import 'features/memory/data/meeting_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Load environment configuration. The committed `.env.example` documents the
  // required variables; a real `.env` is git-ignored. If `.env` is absent we
  // continue booting so the app can surface a clear configuration error
  // instead of crashing.
  try {
    await dotenv.load(fileName: '.env');
  } catch (_) {
    // `.env` not present — fall back to empty config (e.g. fresh checkout).
  }

  final config = AppConfig.fromEnvironment();

  // Initialise Supabase. When real values are missing we still initialise with
  // placeholders so the client object exists and the app boots; any real auth
  // or data call will fail and be mapped to a user-friendly error. Configure
  // `.env` (see `.env.example`) to enable authentication and meetings.
  await Supabase.initialize(
    url: config.supabaseUrl.isNotEmpty
        ? config.supabaseUrl
        : 'https://placeholder.supabase.co',
    publishableKey: config.supabaseAnonKey.isNotEmpty
        ? config.supabaseAnonKey
        : 'placeholder-anon-key',
  );

  final store = await _openMeetingStore();
  final names = await store.speakerNames();
  final kept = [
    for (final meeting in await store.load()) applySpeakerNames(meeting, names),
  ];

  runApp(
    ProviderScope(
      overrides: [
        meetingStoreProvider.overrideWithValue(store),
        meetingSeedProvider.overrideWithValue(kept),
      ],
      child: const NimiteimApp(),
    ),
  );
}

Future<MeetingStore> _openMeetingStore() async {
  try {
    final documents = await getApplicationDocumentsDirectory();
    final folder = Directory('${documents.path}/nimiteim');
    await folder.create(recursive: true);
    return SqliteMeetingStore('${folder.path}/meetings.db');
  } catch (_) {
    return MemoryMeetingStore();
  }
}
