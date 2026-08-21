import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nutrivoya/core/services/providers.dart';
import 'package:nutrivoya/features/meetings/application/meeting_providers.dart';

import 'fake_meeting_repository.dart';
import 'fake_repositories.dart';

/// Builds a [ProviderContainer] with the auth and meeting repositories
/// overridden by fakes, so widget/unit tests never touch Supabase.
ProviderContainer makeTestContainer({
  FakeAuthRepository? authRepository,
  FakeMeetingRepository? meetingRepository,
}) {
  final auth = authRepository ?? FakeAuthRepository();
  final meetings = meetingRepository ?? FakeMeetingRepository();
  final container = ProviderContainer(
    overrides: [
      authRepositoryProvider.overrideWithValue(auth),
      meetingRepositoryProvider.overrideWithValue(meetings),
    ],
  );
  return container;
}
