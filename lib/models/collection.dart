import 'package:uuid/uuid.dart';
import 'http_request.dart';

class Collection {
  final String id;
  final String name;
  final List<HttpRequest> requests;
  final String? sourceSpecUrl;
  final DateTime createdAt;
  final DateTime updatedAt;

  Collection({
    String? id,
    required this.name,
    this.requests = const [],
    this.sourceSpecUrl,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) : id = id ?? const Uuid().v4(),
       createdAt = createdAt ?? DateTime.now(),
       updatedAt = updatedAt ?? DateTime.now();

  Collection copyWith({
    String? id,
    String? name,
    List<HttpRequest>? requests,
    String? sourceSpecUrl,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Collection(
      id: id ?? this.id,
      name: name ?? this.name,
      requests: requests ?? this.requests,
      sourceSpecUrl: sourceSpecUrl ?? this.sourceSpecUrl,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'requests': requests.map((e) => e.toJson()).toList(),
    'sourceSpecUrl': sourceSpecUrl,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
  };

  factory Collection.fromJson(Map<String, dynamic> json) {
    return Collection(
      id: json['id'] as String?,
      name: json['name'] as String? ?? 'Unnamed Collection',
      requests: (json['requests'] as List<dynamic>?)
              ?.map((e) => HttpRequest.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      sourceSpecUrl: json['sourceSpecUrl'] as String?,
      createdAt: json['createdAt'] != null ? DateTime.parse(json['createdAt'] as String) : null,
      updatedAt: json['updatedAt'] != null ? DateTime.parse(json['updatedAt'] as String) : null,
    );
  }
}
