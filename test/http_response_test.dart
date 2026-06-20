import 'package:flutter_test/flutter_test.dart';
import 'package:hitch/models/http_response.dart';

void main() {
  group('HttpResponse', () {
    test('initializes correctly with data', () {
      final response = HttpResponse(
        statusCode: 200,
        statusMessage: 'OK',
        headers: {'Content-Type': 'application/json'},
        body: '{"status": "success"}',
        durationMs: 120,
        sizeBytes: 23,
      );

      expect(response.statusCode, 200);
      expect(response.statusMessage, 'OK');
      expect(response.headers['Content-Type'], 'application/json');
      expect(response.body, '{"status": "success"}');
      expect(response.durationMs, 120);
      expect(response.sizeBytes, 23);
      expect(response.error, isNull);
    });

    test('initializes correctly with error', () {
      final response = HttpResponse(
        durationMs: 50,
        error: 'Network Error',
      );

      expect(response.statusCode, 0);
      expect(response.error, 'Network Error');
      expect(response.durationMs, 50);
      expect(response.sizeBytes, 0);
    });
  });
}
