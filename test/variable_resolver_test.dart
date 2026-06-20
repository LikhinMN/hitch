import 'package:flutter_test/flutter_test.dart';
import 'package:hitch/models/environment.dart';
import 'package:hitch/services/variable_resolver.dart';

void main() {
  group('VariableResolver', () {
    test('returns input unchanged if environment is null', () {
      expect(VariableResolver.resolve('{{host}}/api', null), '{{host}}/api');
    });

    test('returns input unchanged if environment has no variables', () {
      final env = Environment(name: 'Empty');
      expect(VariableResolver.resolve('{{host}}/api', env), '{{host}}/api');
    });

    test('resolves a simple variable', () {
      final env = Environment(
        name: 'Test',
        variables: [
          EnvironmentVariable(key: 'host', value: 'https://example.com'),
        ],
      );
      expect(VariableResolver.resolve('{{host}}/api', env), 'https://example.com/api');
    });

    test('resolves multiple variables', () {
      final env = Environment(
        name: 'Test',
        variables: [
          EnvironmentVariable(key: 'host', value: 'https://example.com'),
          EnvironmentVariable(key: 'port', value: '8080'),
        ],
      );
      expect(VariableResolver.resolve('{{host}}:{{port}}/api', env), 'https://example.com:8080/api');
    });

    test('ignores disabled variables', () {
      final env = Environment(
        name: 'Test',
        variables: [
          EnvironmentVariable(key: 'host', value: 'https://example.com', enabled: false),
        ],
      );
      expect(VariableResolver.resolve('{{host}}/api', env), '{{host}}/api');
    });

    test('does not resolve missing variables', () {
      final env = Environment(
        name: 'Test',
        variables: [
          EnvironmentVariable(key: 'other', value: 'value'),
        ],
      );
      expect(VariableResolver.resolve('{{host}}/api', env), '{{host}}/api');
    });

    test('resolves variable with spaces inside brackets', () {
      final env = Environment(
        name: 'Test',
        variables: [
          EnvironmentVariable(key: 'host', value: 'https://example.com'),
        ],
      );
      expect(VariableResolver.resolve('{{ host }}/api', env), 'https://example.com/api');
      expect(VariableResolver.resolve('{{  host  }}/api', env), 'https://example.com/api');
    });
  });
}
