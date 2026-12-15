/// Each switch makes the next mock call fail once, to show the error state and the rollback.
abstract final class DebugFailures {
  static bool failNextLoad = false;
  static bool failNextSave = false;
}
