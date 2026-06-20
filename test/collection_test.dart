import 'package:flutter_test/flutter_test.dart';
import 'package:hitch/models/collection.dart';
import 'package:hitch/models/http_request.dart';

void main() {
  group('Collection', () {
    test('toJson and fromJson work correctly', () {
      final req = HttpRequest(name: 'Req 1', url: 'https://example.com');
      final col = Collection(
        name: 'My Collection',
        requests: [req],
      );

      final json = col.toJson();
      final decoded = Collection.fromJson(json);

      expect(decoded.id, col.id);
      expect(decoded.name, col.name);
      expect(decoded.requests.length, 1);
      expect(decoded.requests.first.id, req.id);
      expect(decoded.requests.first.name, req.name);
      expect(decoded.createdAt, col.createdAt);
      expect(decoded.updatedAt, col.updatedAt);
    });

    test('fromJson handles nulls and missing fields gracefully', () {
      final json = <String, dynamic>{};
      final col = Collection.fromJson(json);

      expect(col.name, 'Unnamed Collection');
      expect(col.requests, isEmpty);
    });
  });
}
