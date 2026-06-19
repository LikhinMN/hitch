import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../models/http_request.dart';
import '../models/http_response.dart';

class HttpService {
  Future<HttpResponse> send(HttpRequest request) async {
    final stopwatch = Stopwatch()..start();
    try {
      final uri = Uri.parse(request.url);
      
      final req = http.Request(request.method.name, uri);
      
      for (final header in request.headers) {
        if (header.enabled && header.key.isNotEmpty) {
          req.headers[header.key] = header.value;
        }
      }

      if (request.bodyType != BodyType.none && request.body.isNotEmpty) {
        req.body = request.body;
      }

      final client = http.Client();
      final response = await client.send(req).timeout(const Duration(seconds: 30));
      final responseBody = await response.stream.bytesToString();
      stopwatch.stop();

      int sizeBytes = 0;
      if (responseBody.isNotEmpty) {
        sizeBytes = utf8.encode(responseBody).length;
      }

      return HttpResponse(
        statusCode: response.statusCode,
        statusMessage: response.reasonPhrase ?? '',
        headers: response.headers,
        body: responseBody,
        durationMs: stopwatch.elapsedMilliseconds,
        sizeBytes: sizeBytes,
      );
    } on TimeoutException {
      stopwatch.stop();
      return HttpResponse(
        durationMs: stopwatch.elapsedMilliseconds,
        error: 'Request timed out after 30 seconds',
      );
    } on SocketException catch (e) {
      stopwatch.stop();
      return HttpResponse(
        durationMs: stopwatch.elapsedMilliseconds,
        error: 'Network error: ${e.message}',
      );
    } on FormatException catch (e) {
      stopwatch.stop();
      return HttpResponse(
        durationMs: stopwatch.elapsedMilliseconds,
        error: 'Invalid URL format: ${e.message}',
      );
    } catch (e) {
      stopwatch.stop();
      return HttpResponse(
        durationMs: stopwatch.elapsedMilliseconds,
        error: 'Error: $e',
      );
    }
  }
}
