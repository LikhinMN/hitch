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

  Map<String, dynamic> toJson() => {
    'statusCode': statusCode,
    'statusMessage': statusMessage,
    'headers': headers,
    'body': body,
    'durationMs': durationMs,
    'sizeBytes': sizeBytes,
    'error': error,
  };

  factory HttpResponse.fromJson(Map<String, dynamic> json) {
    return HttpResponse(
      statusCode: json['statusCode'] as int? ?? 0,
      statusMessage: json['statusMessage'] as String? ?? '',
      headers: Map<String, String>.from(json['headers'] ?? {}),
      body: json['body'] as String? ?? '',
      durationMs: json['durationMs'] as int? ?? 0,
      sizeBytes: json['sizeBytes'] as int? ?? 0,
      error: json['error'] as String?,
    );
  }
}
