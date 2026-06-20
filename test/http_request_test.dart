import 'package:flutter_test/flutter_test.dart';
import 'package:hitch/models/http_request.dart';

void main() {
  group('HttpRequest', () {
    test('toJson and fromJson work correctly', () {
      final req = HttpRequest(
        name: 'Test Req',
        method: HttpMethod.POST,
        url: 'https://example.com',
        headers: [
          HttpHeader(key: 'Content-Type', value: 'application/json'),
        ],
        body: '{"foo": "bar"}',
        bodyType: BodyType.json,
        collectionId: 'col_123',
      );

      final json = req.toJson();
      final decoded = HttpRequest.fromJson(json);

      expect(decoded.id, req.id);
      expect(decoded.name, req.name);
      expect(decoded.method, req.method);
      expect(decoded.url, req.url);
      expect(decoded.headers.length, req.headers.length);
      expect(decoded.headers.first.key, req.headers.first.key);
      expect(decoded.body, req.body);
      expect(decoded.bodyType, req.bodyType);
      expect(decoded.collectionId, req.collectionId);
      expect(decoded.createdAt, req.createdAt);
      expect(decoded.updatedAt, req.updatedAt);
    });

    test('fromJson handles nulls and missing fields gracefully', () {
      final json = <String, dynamic>{};
      final req = HttpRequest.fromJson(json);

      expect(req.name, 'Untitled Request');
      expect(req.method, HttpMethod.GET);
      expect(req.url, '');
      expect(req.headers, isEmpty);
      expect(req.body, '');
      expect(req.bodyType, BodyType.none);
      expect(req.collectionId, isNull);
    });
  });
}
