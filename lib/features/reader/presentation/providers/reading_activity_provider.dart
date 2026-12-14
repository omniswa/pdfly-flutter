import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/services/reading_activity_listener.dart';

/// Does nothing unless a feature overrides it.
final readingActivityListenerProvider = Provider<ReadingActivityListener>(
  (ref) => const SilentReadingActivityListener(),
);
