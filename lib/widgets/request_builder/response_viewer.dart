import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:pico/pico.dart';

import '../../models/http_response.dart';
import '../../state/app_state.dart';

class ResponseViewer extends StatelessWidget {
  const ResponseViewer({super.key});

  @override
  Widget build(BuildContext context) {
    return PicoBuilder<AppState, HttpResponse?>(
      store: appStore,
      selector: (s) => s.activeResponse,
      builder: (context, response) {
        if (response == null) {
          return const Center(child: Text('No response yet. Hit Send.'));
        }

        if (response.error != null) {
          return _ErrorBanner(error: response.error!);
        }

        return Column(
          children: [
            _StatusLine(response: response),
            const Divider(height: 1),
            Expanded(
              child: DefaultTabController(
                length: 2,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const TabBar(
                      isScrollable: true,
                      tabAlignment: TabAlignment.start,
                      tabs: [
                        Tab(text: 'Body'),
                        Tab(text: 'Headers'),
                      ],
                    ),
                    const Divider(height: 1),
                    Expanded(
                      child: TabBarView(
                        children: [
                          _ResponseBodyTab(response: response),
                          _ResponseHeadersTab(response: response),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  final String error;
  const _ErrorBanner({required this.error});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        margin: const EdgeInsets.all(16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.errorContainer,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline, color: Theme.of(context).colorScheme.onErrorContainer),
            const SizedBox(width: 12),
            Flexible(
              child: Text(
                error,
                style: TextStyle(color: Theme.of(context).colorScheme.onErrorContainer),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusLine extends StatelessWidget {
  final HttpResponse response;
  const _StatusLine({required this.response});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    Color statusColor;
    if (response.statusCode >= 200 && response.statusCode < 300) {
      statusColor = Colors.green;
    } else if (response.statusCode >= 300 && response.statusCode < 500) {
      statusColor = Colors.orange;
    } else {
      statusColor = Colors.red;
    }

    String sizeStr;
    if (response.sizeBytes < 1024) {
      sizeStr = '${response.sizeBytes} B';
    } else if (response.sizeBytes < 1024 * 1024) {
      sizeStr = '${(response.sizeBytes / 1024).toStringAsFixed(2)} KB';
    } else {
      sizeStr = '${(response.sizeBytes / (1024 * 1024)).toStringAsFixed(2)} MB';
    }

    return Padding(
      padding: const EdgeInsets.all(12.0),
      child: Row(
        children: [
          Expanded(
            child: Text(
              '${response.statusCode} ${response.statusMessage}',
              style: theme.textTheme.titleMedium?.copyWith(
                color: statusColor,
                fontWeight: FontWeight.bold,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 16),
          Text('${response.durationMs} ms', style: theme.textTheme.bodyMedium),
          const SizedBox(width: 16),
          Text(sizeStr, style: theme.textTheme.bodyMedium),
        ],
      ),
    );
  }
}

class _ResponseBodyTab extends StatelessWidget {
  final HttpResponse response;
  const _ResponseBodyTab({required this.response});

  @override
  Widget build(BuildContext context) {
    String displayBody = response.body;
    
    // Attempt cheap JSON format
    final contentType = response.headers['content-type'] ?? '';
    if (contentType.contains('application/json')) {
      try {
        final decoded = jsonDecode(response.body);
        displayBody = const JsonEncoder.withIndent('  ').convert(decoded);
      } catch (_) {
        // Fallback to raw text
      }
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(12.0),
      child: SelectableText(
        displayBody,
        style: const TextStyle(fontFamily: 'monospace'),
      ),
    );
  }
}

class _ResponseHeadersTab extends StatelessWidget {
  final HttpResponse response;
  const _ResponseHeadersTab({required this.response});

  @override
  Widget build(BuildContext context) {
    final entries = response.headers.entries.toList();
    return ListView.separated(
      padding: const EdgeInsets.all(12.0),
      itemCount: entries.length,
      separatorBuilder: (context, index) => const Divider(height: 1),
      itemBuilder: (context, index) {
        final entry = entries[index];
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 4.0),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 1,
                child: SelectableText(
                  entry.key,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              Expanded(
                flex: 2,
                child: SelectableText(entry.value),
              ),
            ],
          ),
        );
      },
    );
  }
}
