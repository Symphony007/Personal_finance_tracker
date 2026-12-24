/// Maps raw storage/database exceptions to plain-language user messages
/// while reassuring the user that entered details were kept.
String describeStorageWriteError(
  Object error, {
  String fallback = 'Could not save right now. Your details are still here.',
}) {
  final text = error.toString().toLowerCase();
  if (text.contains('sqlite_full') ||
      text.contains('disk is full') ||
      text.contains('no space left') ||
      text.contains('enospc') ||
      text.contains('code 13')) {
    return 'Storage is full. Free up space and try again — your details are still here.';
  }
  if (text.contains('sqlite_busy') ||
      text.contains('database is locked') ||
      text.contains('code 5')) {
    return 'Storage is busy right now. Please try again — your details are still here.';
  }
  return fallback;
}
