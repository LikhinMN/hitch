import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../../models/collection.dart';
import '../../models/http_request.dart';
import '../../services/openapi_import_service.dart';
import '../../state/app_state.dart';

class OpenApiImportDialog extends StatefulWidget {
  const OpenApiImportDialog({super.key});

  @override
  State<OpenApiImportDialog> createState() => _OpenApiImportDialogState();
}

class _OpenApiImportDialogState extends State<OpenApiImportDialog> {
  final _urlController = TextEditingController();
  final _service = OpenApiImportService();
  
  bool _isLoading = false;
  String? _error;
  Collection? _fetchedCollection;
  final Set<String> _selectedRequestIds = {};

  Future<void> _fetchSpec() async {
    final url = _urlController.text.trim();
    if (url.isEmpty) return;

    setState(() {
      _isLoading = true;
      _error = null;
      _fetchedCollection = null;
      _selectedRequestIds.clear();
    });

    try {
      final collection = await _service.importFromUrl(url);
      setState(() {
        _fetchedCollection = collection;
        for (final req in collection.requests) {
          _selectedRequestIds.add(req.id);
        }
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _importSelected() async {
    final collection = _fetchedCollection;
    if (collection == null) return;

    final selectedRequests = collection.requests
        .where((req) => _selectedRequestIds.contains(req.id))
        .toList();

    if (selectedRequests.isEmpty) return;

    final nameController = TextEditingController(text: collection.name);
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Collection Name'),
        content: TextField(
          controller: nameController,
          autofocus: true,
          decoration: const InputDecoration(border: OutlineInputBorder()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, nameController.text),
            child: const Text('Import'),
          ),
        ],
      ),
    );

    if (name != null && name.isNotEmpty) {
      final newCollection = collection.copyWith(
        name: name,
        requests: selectedRequests,
      );
      
      // Save it using state actions
      await saveImportedCollection(newCollection);
      if (mounted) Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      child: Container(
        width: 600,
        height: 800,
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Import from OpenAPI / Swagger', style: Theme.of(context).textTheme.titleLarge),
                IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(context)),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _urlController,
                    decoration: const InputDecoration(
                      labelText: 'OpenAPI Spec URL or Server Base URL',
                      border: OutlineInputBorder(),
                      hintText: 'http://localhost:8000',
                    ),
                    onSubmitted: (_) => _fetchSpec(),
                  ),
                ),
                const SizedBox(width: 16),
                FilledButton.icon(
                  onPressed: _isLoading ? null : _fetchSpec,
                  icon: const Icon(Icons.download),
                  label: const Text('Fetch'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (_isLoading)
              const Expanded(child: Center(child: CircularProgressIndicator()))
            else if (_error != null)
              Expanded(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Text(_error!, style: const TextStyle(color: Colors.red), textAlign: TextAlign.center),
                  ),
                ),
              )
            else if (_fetchedCollection != null) ...[
              Text('Preview (${_selectedRequestIds.length} selected)', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              Expanded(
                child: Card(
                  clipBehavior: Clip.antiAlias,
                  child: ListView.builder(
                    itemCount: _fetchedCollection!.requests.length,
                    itemBuilder: (context, index) {
                      final req = _fetchedCollection!.requests[index];
                      return CheckboxListTile(
                        value: _selectedRequestIds.contains(req.id),
                        onChanged: (selected) {
                          setState(() {
                            if (selected == true) {
                              _selectedRequestIds.add(req.id);
                            } else {
                              _selectedRequestIds.remove(req.id);
                            }
                          });
                        },
                        title: Text(req.name),
                        subtitle: Text('${req.method.name} ${req.url}'),
                      );
                    },
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cancel'),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: _selectedRequestIds.isEmpty ? null : _importSelected,
                    child: const Text('Import Selected'),
                  ),
                ],
              ),
            ] else
              const Expanded(
                child: Center(
                  child: Text('Enter a URL to fetch the OpenAPI spec.'),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
