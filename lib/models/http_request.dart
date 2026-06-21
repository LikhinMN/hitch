import 'package:uuid/uuid.dart';

enum HttpMethod { GET, POST, PUT, PATCH, DELETE, HEAD, OPTIONS }
enum BodyType { none, json, text, formUrlEncoded }

class HttpHeader {
  final String id;
  final bool enabled;
  final String key;
  final String value;

  HttpHeader({
    String? id,
    this.enabled = true,
    this.key = '',
    this.value = '',
  }) : id = id ?? const Uuid().v4();

  HttpHeader copyWith({
    bool? enabled,
    String? key,
    String? value,
  }) {
    return HttpHeader(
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

  factory HttpHeader.fromJson(Map<String, dynamic> json) => HttpHeader(
    id: json['id'] as String?,
    enabled: json['enabled'] as bool? ?? true,
    key: json['key'] as String? ?? '',
    value: json['value'] as String? ?? '',
  );
}

class HttpRequest {
  final String id;
  final String name;
  final HttpMethod method;
  final String url;
  final List<HttpHeader> headers;
  final String body;
  final BodyType bodyType;
  final String? collectionId;
  final String? sourceOperationId;
  final DateTime createdAt;
  final DateTime updatedAt;

  HttpRequest({
    String? id,
    this.name = 'Untitled Request',
    this.method = HttpMethod.GET,
    this.url = '',
    this.headers = const [],
    this.body = '',
    this.bodyType = BodyType.none,
    this.collectionId,
    this.sourceOperationId,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) : id = id ?? const Uuid().v4(),
       createdAt = createdAt ?? DateTime.now(),
       updatedAt = updatedAt ?? DateTime.now();

  HttpRequest copyWith({
    String? id,
    String? name,
    HttpMethod? method,
    String? url,
    List<HttpHeader>? headers,
    String? body,
    BodyType? bodyType,
    String? collectionId,
    String? sourceOperationId,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return HttpRequest(
      id: id ?? this.id,
      name: name ?? this.name,
      method: method ?? this.method,
      url: url ?? this.url,
      headers: headers ?? this.headers,
      body: body ?? this.body,
      bodyType: bodyType ?? this.bodyType,
      collectionId: collectionId ?? this.collectionId,
      sourceOperationId: sourceOperationId ?? this.sourceOperationId,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'method': method.name,
    'url': url,
    'headers': headers.map((e) => e.toJson()).toList(),
    'body': body,
    'bodyType': bodyType.name,
    'collectionId': collectionId,
    'sourceOperationId': sourceOperationId,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
  };

  factory HttpRequest.fromJson(Map<String, dynamic> json) {
    return HttpRequest(
      id: json['id'] as String?,
      name: json['name'] as String? ?? 'Untitled Request',
      method: HttpMethod.values.firstWhere(
        (e) => e.name == json['method'],
        orElse: () => HttpMethod.GET,
      ),
      url: json['url'] as String? ?? '',
      headers: (json['headers'] as List<dynamic>?)
              ?.map((e) => HttpHeader.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      body: json['body'] as String? ?? '',
      bodyType: BodyType.values.firstWhere(
        (e) => e.name == json['bodyType'],
        orElse: () => BodyType.none,
      ),
      collectionId: json['collectionId'] as String?,
      sourceOperationId: json['sourceOperationId'] as String?,
      createdAt: json['createdAt'] != null ? DateTime.parse(json['createdAt'] as String) : null,
      updatedAt: json['updatedAt'] != null ? DateTime.parse(json['updatedAt'] as String) : null,
    );
  }
}
