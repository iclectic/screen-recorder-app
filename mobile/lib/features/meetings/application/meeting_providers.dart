import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/providers.dart';
import '../../meetings/data/meeting_repository.dart';
import '../../meetings/data/supabase_meeting_repository.dart';

/// Supabase-backed meeting repository.
final meetingRepositoryProvider = Provider<MeetingRepository>((ref) {
  final client = ref.watch(supabaseClientProvider);
  return SupabaseMeetingRepository(client: client);
});
