class HttpResponse {
  final int statusCode;
  final String statusMessage;
  final Map<String, String> headers;
  final String body;
  final int durationMs;
  final int sizeBytes;
  final String? error;

  HttpResponse({
    this.statusCode = 0,
    this.statusMessage = '',
    this.headers = const {},
    this.body = '',
    this.durationMs = 0,
    this.sizeBytes = 0,
    this.error,
  });
}
