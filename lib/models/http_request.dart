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
}

class HttpRequest {
  final String id;
  final String name;
  final HttpMethod method;
  final String url;
  final List<HttpHeader> headers;
  final String body;
  final BodyType bodyType;

  HttpRequest({
    String? id,
    this.name = 'Untitled Request',
    this.method = HttpMethod.GET,
    this.url = '',
    this.headers = const [],
    this.body = '',
    this.bodyType = BodyType.none,
  }) : id = id ?? const Uuid().v4();

  HttpRequest copyWith({
    String? name,
    HttpMethod? method,
    String? url,
    List<HttpHeader>? headers,
    String? body,
    BodyType? bodyType,
  }) {
    return HttpRequest(
      id: id,
      name: name ?? this.name,
      method: method ?? this.method,
      url: url ?? this.url,
      headers: headers ?? this.headers,
      body: body ?? this.body,
      bodyType: bodyType ?? this.bodyType,
    );
  }
}
