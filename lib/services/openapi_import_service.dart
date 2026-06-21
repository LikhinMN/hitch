import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/collection.dart';
import '../models/http_request.dart';

class OpenApiImportService {
  final List<String> _commonPaths = [
    '/openapi.json',
    '/swagger.json',
    '/api-docs',
    '/v3/api-docs'
  ];

  Future<Collection> importFromUrl(String inputUrl) async {
    Uri? resolvedUri;
    Map<String, dynamic>? specJson;
    
    // First, try the URL exactly as provided
    try {
      final uri = Uri.parse(inputUrl);
      final response = await http.get(uri);
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (_isOpenApiSpec(data)) {
          resolvedUri = uri;
          specJson = data;
        }
      }
    } catch (_) {
      // Ignore and proceed to try common paths
    }

    // If exact URL didn't work, treat it as a base URL and try common paths
    if (specJson == null) {
      String baseUrl = inputUrl;
      if (baseUrl.endsWith('/')) {
        baseUrl = baseUrl.substring(0, baseUrl.length - 1);
      }
      
      for (final path in _commonPaths) {
        try {
          final uri = Uri.parse('$baseUrl$path');
          final response = await http.get(uri);
          if (response.statusCode == 200) {
            final data = jsonDecode(response.body);
            if (_isOpenApiSpec(data)) {
              resolvedUri = uri;
              specJson = data;
              break;
            }
          }
        } catch (_) {
          continue;
        }
      }
    }

    if (specJson == null || resolvedUri == null) {
      throw Exception('Could not fetch a valid OpenAPI spec from the provided URL. Ensure the server is running and the URL is correct.');
    }

    return _buildCollectionFromSpec(specJson, resolvedUri);
  }

  bool _isOpenApiSpec(Map<String, dynamic> data) {
    return data.containsKey('openapi') || data.containsKey('swagger');
  }

  Collection _buildCollectionFromSpec(Map<String, dynamic> spec, Uri specUri) {
    final info = spec['info'] as Map<String, dynamic>?;
    final String title = info?['title'] as String? ?? 'Imported API';
    final List<HttpRequest> requests = _parsePaths(spec, specUri);

    return Collection(
      name: title,
      requests: requests,
      sourceSpecUrl: specUri.toString(),
    );
  }

  List<HttpRequest> _parsePaths(Map<String, dynamic> spec, Uri specUri) {
    final requests = <HttpRequest>[];
    final paths = spec['paths'] as Map<String, dynamic>?;
    if (paths == null) return requests;
    
    // Default base server URL from spec if available, otherwise derive from specUri
    String serverBaseUrl = '${specUri.scheme}://${specUri.host}${specUri.port != 80 && specUri.port != 443 ? ':${specUri.port}' : ''}';
    final servers = spec['servers'] as List<dynamic>?;
    if (servers != null && servers.isNotEmpty) {
      final srvUrl = servers[0]['url'] as String?;
      if (srvUrl != null) {
        if (srvUrl.startsWith('http')) {
          serverBaseUrl = srvUrl;
        } else if (srvUrl.startsWith('/')) {
          serverBaseUrl = '$serverBaseUrl$srvUrl';
        }
      }
    }

    paths.forEach((path, pathItem) {
      if (pathItem is! Map<String, dynamic>) return;
      
      pathItem.forEach((methodString, operation) {
        if (operation is! Map<String, dynamic>) return;
        
        // Skip common non-method keys
        if (['parameters', 'summary', 'description', 'servers'].contains(methodString.toLowerCase())) {
          return;
        }
        
        HttpMethod? method;
        try {
          method = HttpMethod.values.firstWhere((e) => e.name.toLowerCase() == methodString.toLowerCase());
        } catch (_) {
          return; // unsupported method
        }

        final operationId = operation['operationId'] as String? ?? '${method.name}-${path}';
        final summary = operation['summary'] as String? ?? operation['description'] as String? ?? operationId;
        
        // Process parameters
        final List<dynamic> parameters = [...(pathItem['parameters'] as List<dynamic>? ?? []), ...(operation['parameters'] as List<dynamic>? ?? [])];
        
        final queryParams = <String>[];
        parameters.forEach((param) {
          if (param is Map<String, dynamic> && param['in'] == 'query') {
            final name = param['name'] as String?;
            if (name != null) {
              queryParams.add('$name=');
            }
          }
        });
        
        String url = serverBaseUrl + path;
        if (queryParams.isNotEmpty) {
          url += '?' + queryParams.join('&');
        }

        // Process request body
        String bodyString = '';
        BodyType bodyType = BodyType.none;
        final requestBody = operation['requestBody'] as Map<String, dynamic>?;
        if (requestBody != null) {
          final content = requestBody['content'] as Map<String, dynamic>?;
          if (content != null && content.containsKey('application/json')) {
            bodyType = BodyType.json;
            final schema = content['application/json']['schema'] as Map<String, dynamic>?;
            if (schema != null) {
              final skeleton = _buildJsonSkeleton(schema, spec);
              bodyString = const JsonEncoder.withIndent('  ').convert(skeleton);
            } else {
              bodyString = '{}';
            }
          }
        }

        requests.add(HttpRequest(
          name: summary,
          method: method,
          url: url,
          body: bodyString,
          bodyType: bodyType,
          sourceOperationId: operationId,
        ));
      });
    });

    return requests;
  }

  dynamic _buildJsonSkeleton(Map<String, dynamic> schema, Map<String, dynamic> spec) {
    if (schema.containsKey('\$ref')) {
      final ref = schema['\$ref'] as String;
      final resolved = _resolveRef(ref, spec);
      if (resolved != null) {
        return _buildJsonSkeleton(resolved, spec);
      }
      return {};
    }

    final type = schema['type'] as String?;
    if (type == 'object' || schema.containsKey('properties')) {
      final Map<String, dynamic> result = {};
      final properties = schema['properties'] as Map<String, dynamic>?;
      if (properties != null) {
        properties.forEach((key, propSchema) {
          if (propSchema is Map<String, dynamic>) {
            result[key] = _buildJsonSkeleton(propSchema, spec);
          }
        });
      }
      return result;
    } else if (type == 'array') {
      final items = schema['items'] as Map<String, dynamic>?;
      if (items != null) {
        return [_buildJsonSkeleton(items, spec)];
      }
      return [];
    } else if (type == 'string') {
      return '';
    } else if (type == 'integer' || type == 'number') {
      return 0;
    } else if (type == 'boolean') {
      return false;
    }
    
    return null;
  }

  Map<String, dynamic>? _resolveRef(String ref, Map<String, dynamic> spec) {
    if (!ref.startsWith('#/')) return null;
    final parts = ref.substring(2).split('/');
    dynamic current = spec;
    for (final part in parts) {
      if (current is Map<String, dynamic> && current.containsKey(part)) {
        current = current[part];
      } else {
        return null;
      }
    }
    return current is Map<String, dynamic> ? current : null;
  }
}
