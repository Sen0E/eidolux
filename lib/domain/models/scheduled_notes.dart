class ScheduledNote {
  const ScheduledNote({
    required this.id,
    required this.timeMs,
    required this.noteKey,
    required this.velocity,
  });

  final String id;
  final double timeMs;
  final String noteKey;
  final double velocity;
}

class ScheduledNotesWindow {
  const ScheduledNotesWindow({
    required this.scoreId,
    required this.windowStartMs,
    required this.windowEndMs,
    required this.notes,
  });

  final String scoreId;
  final double windowStartMs;
  final double windowEndMs;
  final List<ScheduledNote> notes;
}
