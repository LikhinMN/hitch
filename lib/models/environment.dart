import 'package:uuid/uuid.dart';

class EnvironmentVariable {
  final String id;
  final bool enabled;
  final String key;
  final String value;

  EnvironmentVariable({
    String? id,
    this.enabled = true,
    this.key = '',
    this.value = '',
  }) : id = id ?? const Uuid().v4();

  EnvironmentVariable copyWith({
    bool? enabled,
    String? key,
    String? value,
  }) {
    return EnvironmentVariable(
      id: id,
      enabled: enabled ?? this.enabled,
      key: key ?? this.key,
      value: value ?? this.value,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'enabled': enabled,
    'key': key,
    'value': value,
  };

  factory EnvironmentVariable.fromJson(Map<String, dynamic> json) => EnvironmentVariable(
    id: json['id'] as String?,
    enabled: json['enabled'] as bool? ?? true,
    key: json['key'] as String? ?? '',
    value: json['value'] as String? ?? '',
  );
}

class Environment {
  final String id;
  final String name;
  final List<EnvironmentVariable> variables;
  final DateTime createdAt;
  final DateTime updatedAt;

  Environment({
    String? id,
    required this.name,
    this.variables = const [],
    DateTime? createdAt,
    DateTime? updatedAt,
  }) : id = id ?? const Uuid().v4(),
       createdAt = createdAt ?? DateTime.now(),
       updatedAt = updatedAt ?? DateTime.now();

  Environment copyWith({
    String? name,
    List<EnvironmentVariable>? variables,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Environment(
      id: id,
      name: name ?? this.name,
      variables: variables ?? this.variables,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'variables': variables.map((e) => e.toJson()).toList(),
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
  };

  factory Environment.fromJson(Map<String, dynamic> json) {
    return Environment(
      id: json['id'] as String?,
      name: json['name'] as String? ?? 'Unnamed Environment',
      variables: (json['variables'] as List<dynamic>?)
              ?.map((e) => EnvironmentVariable.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      createdAt: json['createdAt'] != null ? DateTime.parse(json['createdAt'] as String) : null,
      updatedAt: json['updatedAt'] != null ? DateTime.parse(json['updatedAt'] as String) : null,
    );
  }
}
