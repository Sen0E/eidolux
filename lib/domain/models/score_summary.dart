class ScoreSummary {
  const ScoreSummary({
    required this.id,
    required this.title,
    required this.durationMs,
    required this.noteCount,
  });

  final String id;
  final String title;
  final int durationMs;
  final int noteCount;

  Duration get duration => Duration(milliseconds: durationMs);
}
