import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pico/pico.dart';

import '../../models/http_request.dart';
import '../../state/app_state.dart';

import '../../models/environment.dart';
import '../../services/variable_resolver.dart';

class RequestEditor extends StatelessWidget {
  const RequestEditor({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const _AddressBar(),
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
                    Tab(text: 'Headers'),
                    Tab(text: 'Body'),
                  ],
                ),
                const Divider(height: 1),
                Expanded(
                  child: TabBarView(
                    children: [
                      const _HeadersEditor(),
                      const _BodyEditor(),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _AddressBar extends StatelessWidget {
  const _AddressBar();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(12.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Method Dropdown
          PicoBuilder<AppState, HttpMethod>(
            store: appStore,
            selector: (s) => s.activeRequest.method,
            builder: (context, method) {
              return Container(
                decoration: BoxDecoration(
                  border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
                  borderRadius: BorderRadius.circular(4),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: DropdownButton<HttpMethod>(
                  value: method,
                  underline: const SizedBox(),
                  items: HttpMethod.values.map((m) {
                    return DropdownMenuItem(
                      value: m,
                      child: Text(m.name, style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: _getMethodColor(m, context),
                      )),
                    );
                  }).toList(),
                  onChanged: (val) {
                    if (val != null) {
                      final req = appStore.state.activeRequest;
                      updateActiveRequest(req.copyWith(method: val));
                    }
                  },
                ),
              );
            },
          ),
          const SizedBox(width: 8),
          
          // URL Field
          Expanded(
            child: PicoBuilder<AppState, ({String id, String url, Environment? env})>(
              store: appStore,
              selector: (s) => (
                id: s.activeRequest.id,
                url: s.activeRequest.url,
                env: s.environments.where((e) => e.id == s.activeEnvironmentId).firstOrNull,
              ),
              builder: (context, state) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextFormField(
                      key: ValueKey(state.id),
                      initialValue: state.url,
                      decoration: const InputDecoration(
                        hintText: 'Enter request URL',
                        border: OutlineInputBorder(),
                        contentPadding: EdgeInsets.symmetric(horizontal: 12),
                      ),
                      onChanged: (val) {
                        final req = appStore.state.activeRequest;
                        updateActiveRequest(req.copyWith(url: val));
                      },
                      onFieldSubmitted: (_) => sendActiveRequest(),
                    ),
                    if (state.url.contains('{{')) ...[
                      const SizedBox(height: 4),
                      Text(
                        'Preview: ${VariableResolver.resolve(state.url, state.env)}',
                        style: TextStyle(
                          fontSize: 12,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                );
              },
            ),
          ),
          const SizedBox(width: 8),

          // Copy as cURL
          PicoBuilder<AppState, ({HttpRequest req, Environment? env})>(
            store: appStore,
            selector: (s) => (
              req: s.activeRequest,
              env: s.environments.where((e) => e.id == s.activeEnvironmentId).firstOrNull,
            ),
            builder: (context, state) {
              return IconButton(
                tooltip: 'Copy as cURL',
                icon: const Icon(Icons.code),
                onPressed: () {
                  final req = state.req;
                  final resolvedUrl = VariableResolver.resolve(req.url, state.env);
                  if (resolvedUrl.isEmpty) return;
                  final method = req.method.name;
                  
                  final buffer = StringBuffer("curl -X $method '$resolvedUrl'");
                  for (final header in req.headers) {
                    if (header.enabled && header.key.isNotEmpty) {
                      final k = VariableResolver.resolve(header.key, state.env);
                      final v = VariableResolver.resolve(header.value, state.env);
                      buffer.write(" -H '$k: $v'");
                    }
                  }
                  if (req.bodyType != BodyType.none && req.body.isNotEmpty) {
                    final body = VariableResolver.resolve(req.body, state.env).replaceAll("'", "'\\''");
                    buffer.write(" -d '$body'");
                  }
                  Clipboard.setData(ClipboardData(text: buffer.toString()));
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Copied cURL to clipboard')));
                },
              );
            },
          ),
          const SizedBox(width: 8),

          // Save Button
          PicoBuilder<AppState, ({bool hasUnsaved, String? colId})>(
            store: appStore,
            selector: (s) => (hasUnsaved: s.hasUnsavedChanges, colId: s.activeRequest.collectionId),
            builder: (context, state) {
              return TextButton.icon(
                onPressed: () async {
                  if (state.colId == null) {
                    final collections = appStore.state.collections;
                    if (collections.isEmpty) {
                      await createCollection('My Collection');
                    }
                    await _showSaveRequestDialog(context);
                  } else {
                    await saveActiveRequest();
                  }
                },
                icon: Icon(Icons.save, color: state.hasUnsaved ? Colors.orange : null),
                label: const Text('Save'),
              );
            },
          ),
          const SizedBox(width: 8),
          
          // Send Button
          PicoBuilder<AppState, bool>(
            store: appStore,
            selector: (s) => s.isSending,
            builder: (context, isSending) {
              return FilledButton(
                onPressed: isSending ? null : sendActiveRequest,
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                ),
                child: isSending
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Send'),
              );
            },
          ),
        ],
      ),
    );
  }

  Color _getMethodColor(HttpMethod method, BuildContext context) {
    switch (method) {
      case HttpMethod.GET: return Colors.green;
      case HttpMethod.POST: return Colors.orange;
      case HttpMethod.PUT: return Colors.blue;
      case HttpMethod.DELETE: return Colors.red;
      default: return Theme.of(context).colorScheme.onSurface;
    }
  }
}

Future<void> _showSaveRequestDialog(BuildContext context) async {
  final collections = appStore.state.collections;
  String? selectedCollectionId = collections.isNotEmpty ? collections.first.id : null;
  final nameController = TextEditingController(text: appStore.state.activeRequest.name);
  
  await showDialog(
    context: context,
    builder: (context) {
      return StatefulBuilder(
        builder: (context, setState) {
          return AlertDialog(
            title: const Text('Save Request'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(labelText: 'Request Name', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  value: selectedCollectionId,
                  decoration: const InputDecoration(labelText: 'Collection', border: OutlineInputBorder()),
                  items: collections.map((c) => DropdownMenuItem(value: c.id, child: Text(c.name))).toList(),
                  onChanged: (val) {
                    setState(() { selectedCollectionId = val; });
                  },
                ),
              ],
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
              FilledButton(
                onPressed: selectedCollectionId == null ? null : () {
                  Navigator.pop(context);
                },
                child: const Text('Save'),
              ),
            ],
          );
        }
      );
    }
  );
  
  if (selectedCollectionId != null && nameController.text.isNotEmpty) {
    await saveActiveRequest(collectionId: selectedCollectionId, name: nameController.text);
  }
}

class _HeadersEditor extends StatelessWidget {
  const _HeadersEditor();

  @override
  Widget build(BuildContext context) {
    return PicoBuilder<AppState, List<HttpHeader>>(
      store: appStore,
      selector: (s) => s.activeRequest.headers,
      builder: (context, headers) {
        return ListView(
          padding: const EdgeInsets.all(12),
          children: [
            for (int i = 0; i < headers.length; i++)
              _HeaderRow(key: ValueKey(headers[i].id), index: i, header: headers[i]),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () {
                  final req = appStore.state.activeRequest;
                  final newHeaders = List<HttpHeader>.from(req.headers)..add(HttpHeader());
                  updateActiveRequest(req.copyWith(headers: newHeaders));
                },
                icon: const Icon(Icons.add),
                label: const Text('Add Header'),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _HeaderRow extends StatelessWidget {
  final int index;
  final HttpHeader header;

  const _HeaderRow({super.key, required this.index, required this.header});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Row(
        children: [
          Checkbox(
            value: header.enabled,
            onChanged: (val) {
              _updateHeader(header.copyWith(enabled: val));
            },
          ),
          Expanded(
            child: TextFormField(
              initialValue: header.key,
              decoration: const InputDecoration(
                hintText: 'Key',
                isDense: true,
                border: OutlineInputBorder(),
              ),
              onChanged: (val) => _updateHeader(header.copyWith(key: val)),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: TextFormField(
              initialValue: header.value,
              decoration: const InputDecoration(
                hintText: 'Value',
                isDense: true,
                border: OutlineInputBorder(),
              ),
              onChanged: (val) => _updateHeader(header.copyWith(value: val)),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.close),
            onPressed: () {
              final req = appStore.state.activeRequest;
              final newHeaders = List<HttpHeader>.from(req.headers)..removeAt(index);
              updateActiveRequest(req.copyWith(headers: newHeaders));
            },
          ),
        ],
      ),
    );
  }

  void _updateHeader(HttpHeader newHeader) {
    final req = appStore.state.activeRequest;
    final newHeaders = List<HttpHeader>.from(req.headers);
    newHeaders[index] = newHeader;
    updateActiveRequest(req.copyWith(headers: newHeaders));
  }
}

class _BodyEditor extends StatelessWidget {
  const _BodyEditor();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.all(12.0),
          child: PicoBuilder<AppState, BodyType>(
            store: appStore,
            selector: (s) => s.activeRequest.bodyType,
            builder: (context, bodyType) {
              return SegmentedButton<BodyType>(
                segments: const [
                  ButtonSegment(value: BodyType.none, label: Text('None')),
                  ButtonSegment(value: BodyType.json, label: Text('JSON')),
                  ButtonSegment(value: BodyType.text, label: Text('Text')),
                ],
                selected: {bodyType},
                onSelectionChanged: (set) {
                  final req = appStore.state.activeRequest;
                  updateActiveRequest(req.copyWith(bodyType: set.first));
                },
              );
            },
          ),
        ),
        Expanded(
          child: PicoBuilder<AppState, HttpRequest>(
            store: appStore,
            selector: (s) => s.activeRequest,
            builder: (context, req) {
              if (req.bodyType == BodyType.none) {
                return const Center(child: Text('This request does not have a body'));
              }
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12.0),
                child: TextFormField(
                  key: ValueKey(req.id),
                  initialValue: req.body,
                  maxLines: null,
                  expands: true,
                  textAlignVertical: TextAlignVertical.top,
                  style: const TextStyle(fontFamily: 'monospace'),
                  decoration: const InputDecoration(
                    hintText: 'Enter body here...',
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (val) {
                    final req = appStore.state.activeRequest;
                    updateActiveRequest(req.copyWith(body: val));
                  },
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 12),
      ],
    );
  }
}
