import 'package:uuid/uuid.dart';
import 'http_request.dart';
import 'http_response.dart';

class HistoryEntry {
  final String id;
  final String? requestId;
  final HttpRequest requestSnapshot;
  final HttpResponse response;
  final DateTime sentAt;

  HistoryEntry({
    String? id,
    this.requestId,
    required this.requestSnapshot,
    required this.response,
    DateTime? sentAt,
  }) : id = id ?? const Uuid().v4(),
       sentAt = sentAt ?? DateTime.now();

  Map<String, dynamic> toJson() => {
    'id': id,
    'requestId': requestId,
    'requestSnapshot': requestSnapshot.toJson(),
    'response': response.toJson(),
    'sentAt': sentAt.toIso8601String(),
  };

  factory HistoryEntry.fromJson(Map<String, dynamic> json) {
    return HistoryEntry(
      id: json['id'] as String?,
      requestId: json['requestId'] as String?,
      requestSnapshot: HttpRequest.fromJson(json['requestSnapshot'] as Map<String, dynamic>),
      response: HttpResponse.fromJson(json['response'] as Map<String, dynamic>),
      sentAt: json['sentAt'] != null ? DateTime.parse(json['sentAt'] as String) : null,
    );
  }
}
