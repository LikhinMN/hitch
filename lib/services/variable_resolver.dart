import '../models/environment.dart';

class VariableResolver {
  static String resolve(String input, Environment? environment) {
    if (environment == null || environment.variables.isEmpty) {
      return input;
    }

    final varMap = <String, String>{};
    for (final v in environment.variables) {
      if (v.enabled && v.key.isNotEmpty) {
        varMap[v.key] = v.value;
      }
    }

    final regex = RegExp(r'\{\{(.+?)\}\}');
    return input.replaceAllMapped(regex, (match) {
      final key = match.group(1)!.trim();
      return varMap.containsKey(key) ? varMap[key]! : match.group(0)!;
    });
  }
}
