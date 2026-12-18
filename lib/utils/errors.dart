/// Turns an error into text that can be shown to the user.
String errorMessage(Object error, {String fallback = 'Something went wrong.'}) {
  if (error is Exception) {
    final text = error.toString();
    const prefix = 'Exception: ';
    if (text.startsWith(prefix) && text.length > prefix.length) {
      return text.substring(prefix.length);
    }
  }
  return fallback;
}
