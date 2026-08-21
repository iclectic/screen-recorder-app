import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutrivoya/core/models/meeting.dart';
import 'package:nutrivoya/features/meetings/application/meeting_providers.dart';
import 'package:nutrivoya/features/meetings/application/meetings_controller.dart';

import '../../helpers/fake_meeting_repository.dart';

void main() {
  late FakeMeetingRepository repository;

  setUp(() {
    repository = FakeMeetingRepository(
      meetings: [
        Meeting(
          id: 'm1',
          ownerId: 'u1',
          title: 'Product Review',
          type: MeetingType.inPerson,
          status: MeetingStatus.completed,
          createdAt: DateTime(2026, 8, 21, 10),
        ),
        Meeting(
          id: 'm2',
          ownerId: 'u1',
          title: 'Customer Interview',
          type: MeetingType.conference,
          status: MeetingStatus.processing,
          createdAt: DateTime(2026, 8, 20, 14),
        ),
      ],
    );
  });

  ProviderContainer makeContainer() {
    final container = ProviderContainer(
      overrides: [meetingRepositoryProvider.overrideWithValue(repository)],
    );
    addTearDown(container.dispose);
    return container;
  }

  test('refresh loads meetings into success state', () async {
    final container = makeContainer();
    final controller = container.read(meetingsControllerProvider.notifier);

    await controller.refresh();

    final state = container.read(meetingsControllerProvider);
    expect(state.status, ListStatus.success);
    expect(state.meetings, hasLength(2));
    expect(state.meetings.first.title, 'Product Review');
  });

  test('refresh with no meetings sets empty state', () async {
    repository = FakeMeetingRepository(meetings: []);
    final container = makeContainer();
    final controller = container.read(meetingsControllerProvider.notifier);

    await controller.refresh();

    expect(container.read(meetingsControllerProvider).status, ListStatus.empty);
  });

  test('refresh on failure sets error state with message', () async {
    repository.failList = true;
    final container = makeContainer();
    final controller = container.read(meetingsControllerProvider.notifier);

    await controller.refresh();

    final state = container.read(meetingsControllerProvider);
    expect(state.status, ListStatus.error);
    expect(state.error, isNotNull);
  });

  test('meetingByIdProvider fetches a single meeting', () async {
    final container = makeContainer();
    final meeting = await container.read(meetingByIdProvider('m1').future);
    expect(meeting.title, 'Product Review');
  });
}
