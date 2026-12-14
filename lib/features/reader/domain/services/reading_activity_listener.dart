/// The reader's outbound hook for features that care about reading activity.
///
/// The reader only reports what happens; it does not know who is listening.
abstract interface class ReadingActivityListener {
  /// Called once a document is on screen.
  ///
  /// [bookKey] is unique across libraries. [initialProgress] is the saved
  /// progress (0 to 1) from before this session.
  ReadingActivitySession open({
    required String bookKey,
    required String title,
    required double initialProgress,
  });
}

abstract interface class ReadingActivitySession {
  void pageShown({required int page, required double progress});

  /// The user touched the screen.
  void interaction();

  void pause();

  void resume();

  void close();
}

class SilentReadingActivityListener implements ReadingActivityListener {
  const SilentReadingActivityListener();

  @override
  ReadingActivitySession open({
    required String bookKey,
    required String title,
    required double initialProgress,
  }) => const _SilentSession();
}

class _SilentSession implements ReadingActivitySession {
  const _SilentSession();

  @override
  void pageShown({required int page, required double progress}) {}

  @override
  void interaction() {}

  @override
  void pause() {}

  @override
  void resume() {}

  @override
  void close() {}
}
