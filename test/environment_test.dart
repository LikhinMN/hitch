import 'package:flutter_test/flutter_test.dart';
import 'package:hitch/models/environment.dart';

void main() {
  group('Environment', () {
    test('toJson and fromJson work correctly', () {
      final env = Environment(
        name: 'Production',
        variables: [
          EnvironmentVariable(key: 'API_URL', value: 'https://api.example.com', enabled: true),
          EnvironmentVariable(key: 'DEBUG', value: 'false', enabled: false),
        ],
      );

      final json = env.toJson();
      final decoded = Environment.fromJson(json);

      expect(decoded.id, env.id);
      expect(decoded.name, env.name);
      expect(decoded.variables.length, 2);
      expect(decoded.variables[0].key, 'API_URL');
      expect(decoded.variables[0].value, 'https://api.example.com');
      expect(decoded.variables[0].enabled, isTrue);
      expect(decoded.variables[1].key, 'DEBUG');
      expect(decoded.variables[1].enabled, isFalse);
      expect(decoded.createdAt, env.createdAt);
      expect(decoded.updatedAt, env.updatedAt);
    });

    test('fromJson handles nulls gracefully', () {
      final json = <String, dynamic>{};
      final env = Environment.fromJson(json);

      expect(env.name, 'Unnamed Environment');
      expect(env.variables, isEmpty);
    });
  });
}
