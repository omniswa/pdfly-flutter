abstract interface class ReadingActivityListener {
  ReadingActivitySession open({
    required String bookKey,
    required String title,
    required double initialProgress,
  });
}

abstract interface class ReadingActivitySession {
  void pageShown({required int page, required double progress});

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
