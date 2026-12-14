import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nimiteim/core/services/providers.dart';
import 'package:nimiteim/features/meetings/application/meeting_providers.dart';

import 'fake_meeting_repository.dart';
import 'fake_repositories.dart';

/// Builds a [ProviderContainer] with the auth and meeting repositories
/// overridden by fakes, so widget/unit tests never touch Supabase.
ProviderContainer makeTestContainer({
  FakeAuthRepository? authRepository,
  FakeMeetingRepository? meetingRepository,
  List<Override> extraOverrides = const [],
}) {
  final auth = authRepository ?? FakeAuthRepository();
  final meetings = meetingRepository ?? FakeMeetingRepository();
  final container = ProviderContainer(
    overrides: [
      authRepositoryProvider.overrideWithValue(auth),
      meetingRepositoryProvider.overrideWithValue(meetings),
      ...extraOverrides,
    ],
  );
  return container;
}
