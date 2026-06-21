import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../models/http_request.dart';
import '../models/http_response.dart';
import '../models/environment.dart';
import 'variable_resolver.dart';

class HttpService {
  Future<HttpResponse> send(HttpRequest request, {Environment? environment}) async {
    final stopwatch = Stopwatch()..start();
    try {
      final resolvedUrl = VariableResolver.resolve(request.url, environment);
      final uri = Uri.parse(resolvedUrl);
      
      final req = http.Request(request.method.name, uri);
      
      for (final header in request.headers) {
        if (header.enabled && header.key.isNotEmpty) {
          final resolvedKey = VariableResolver.resolve(header.key, environment);
          final resolvedVal = VariableResolver.resolve(header.value, environment);
          req.headers[resolvedKey] = resolvedVal;
        }
      }

      if (request.bodyType != BodyType.none && request.body.isNotEmpty) {
        req.body = VariableResolver.resolve(request.body, environment);
        
        bool hasContentType = req.headers.keys.any((k) => k.toLowerCase() == 'content-type');
        if (!hasContentType) {
          if (request.bodyType == BodyType.json) {
            req.headers['content-type'] = 'application/json';
          } else if (request.bodyType == BodyType.formUrlEncoded) {
            req.headers['content-type'] = 'application/x-www-form-urlencoded';
          } else if (request.bodyType == BodyType.text) {
            req.headers['content-type'] = 'text/plain';
          }
        }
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
