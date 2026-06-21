import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:pico/pico.dart';

import '../../models/http_response.dart';
import 'json_viewer.dart';
import 'package:flutter/services.dart';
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

class _ResponseBodyTab extends StatefulWidget {
  final HttpResponse response;
  const _ResponseBodyTab({required this.response});

  @override
  State<_ResponseBodyTab> createState() => _ResponseBodyTabState();
}

class _ResponseBodyTabState extends State<_ResponseBodyTab> {
  bool _showRaw = false;

  @override
  Widget build(BuildContext context) {
    String displayBody = widget.response.body;
    dynamic jsonNode;
    
    try {
      jsonNode = jsonDecode(widget.response.body);
      displayBody = const JsonEncoder.withIndent('  ').convert(jsonNode);
    } catch (_) {
      jsonNode = null;
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
          child: Row(
            children: [
              if (jsonNode != null)
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(value: false, label: Text('Tree', style: TextStyle(fontSize: 12))),
                    ButtonSegment(value: true, label: Text('Raw', style: TextStyle(fontSize: 12))),
                  ],
                  selected: {_showRaw},
                  onSelectionChanged: (set) {
                    setState(() => _showRaw = set.first);
                  },
                ),
              const Spacer(),
              IconButton(
                icon: const Icon(Icons.copy, size: 20),
                tooltip: 'Copy Response Body',
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: widget.response.body));
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Copied response body')),
                  );
                },
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(12.0),
            child: _buildBodyContent(jsonNode, displayBody),
          ),
        ),
      ],
    );
  }

  Widget _buildBodyContent(dynamic jsonNode, String displayBody) {
    if (widget.response.statusCode == 422 && jsonNode is Map && jsonNode.containsKey('detail') && jsonNode['detail'] is List) {
      final details = jsonNode['detail'] as List;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(bottom: 12.0),
            child: Text('Validation Errors:', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.redAccent, fontSize: 16)),
          ),
          ...details.map((error) {
            if (error is Map) {
              final loc = (error['loc'] as List?)?.join(' -> ') ?? 'unknown';
              final msg = error['msg'] ?? 'Unknown error';
              return Padding(
                padding: const EdgeInsets.only(bottom: 8.0),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.error, color: Colors.red, size: 16),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(text: '$loc: ', style: const TextStyle(fontWeight: FontWeight.bold)),
                            TextSpan(text: '$msg'),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }
            return const SizedBox();
          }),
          const Divider(height: 32),
          const Text('Raw JSON:', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          JsonViewer(jsonNode: jsonNode),
        ],
      );
    }

    if (jsonNode != null && !_showRaw) {
      return JsonViewer(jsonNode: jsonNode);
    } else if (displayBody.isEmpty) {
      return const Center(child: Text('No response body', style: TextStyle(color: Colors.grey)));
    } else {
      return SelectableText(
        displayBody,
        style: const TextStyle(fontFamily: 'monospace'),
      );
    }
  }
}

class _ResponseHeadersTab extends StatelessWidget {
  final HttpResponse response;
  const _ResponseHeadersTab({required this.response});

  @override
  Widget build(BuildContext context) {
    final entries = response.headers.entries.toList();
    if (entries.isEmpty) {
      return const Center(child: Text('No response headers', style: TextStyle(color: Colors.grey)));
    }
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
