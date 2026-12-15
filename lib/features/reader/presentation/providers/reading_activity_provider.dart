import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/services/reading_activity_listener.dart';

final readingActivityListenerProvider = Provider<ReadingActivityListener>(
  (ref) => const SilentReadingActivityListener(),
);
