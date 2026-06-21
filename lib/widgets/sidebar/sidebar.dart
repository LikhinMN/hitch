import 'package:flutter/material.dart';
import 'package:pico/pico.dart';

import '../../models/collection.dart';
import '../../models/http_request.dart';
import '../../models/history_entry.dart';
import '../../state/app_state.dart';
import 'openapi_import_dialog.dart';

class Sidebar extends StatefulWidget {
  const Sidebar({super.key});

  @override
  State<Sidebar> createState() => _SidebarState();
}

class _SidebarState extends State<Sidebar> with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      width: 280,
      decoration: BoxDecoration(
        border: Border(
          right: BorderSide(
            color: colorScheme.outlineVariant,
            width: 1,
          ),
        ),
      ),
      child: Material(
        color: colorScheme.surfaceContainerLow,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TabBar(
            controller: _tabController,
            tabs: const [
              Tab(text: 'Collections'),
              Tab(text: 'History'),
            ],
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                // Collections Tab
                Column(
                  children: [
                    const _SidebarHeader(),
                    const Divider(height: 1),
                    Expanded(
                      child: PicoBuilder<AppState, List<Collection>>(
                        store: appStore,
                        selector: (s) => s.collections,
                        builder: (context, collections) {
                          if (collections.isEmpty) {
                            return const _EmptyState();
                          }
                          return ListView.builder(
                            itemCount: collections.length,
                            itemBuilder: (context, index) {
                              final collection = collections[index];
                              return _CollectionItem(collection: collection);
                            },
                          );
                        },
                      ),
                    ),
                  ],
                ),
                // History Tab
                PicoBuilder<AppState, List<HistoryEntry>>(
                  store: appStore,
                  selector: (s) => s.history,
                  builder: (context, history) {
                    if (history.isEmpty) {
                      return const Center(child: Text('No history yet'));
                    }
                    return ListView.builder(
                      itemCount: history.length,
                      itemBuilder: (context, index) {
                        final entry = history[index];
                        return ListTile(
                          title: Text(entry.requestSnapshot.url, maxLines: 1, overflow: TextOverflow.ellipsis),
                          subtitle: Text('${entry.response.statusCode} - ${entry.sentAt.toLocal().toString().split('.').first}'),
                          leading: Text(entry.requestSnapshot.method.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                          onTap: () => viewHistoryEntry(entry),
                        );
                      },
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
      ),
    );
  }
}

class _SidebarHeader extends StatelessWidget {
  const _SidebarHeader();

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
      child: Row(
        children: [
          Icon(Icons.folder_outlined, size: 20, color: colorScheme.primary),
          const SizedBox(width: 8),
          Text(
            'Collections',
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: colorScheme.onSurface,
                ),
          ),
          const Spacer(),
          IconButton(
            icon: const Icon(Icons.download, size: 20),
            tooltip: 'Import Collection',
            onPressed: () => importCollection(),
          ),
          IconButton(
            icon: const Icon(Icons.cloud_download_outlined, size: 20),
            tooltip: 'Import from OpenAPI',
            onPressed: () {
              showDialog(
                context: context,
                builder: (context) => const OpenApiImportDialog(),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.add, size: 20),
            tooltip: 'New Collection',
            onPressed: () async {
              final name = await _showPromptDialog(context, 'New Collection', 'My Collection');
              if (name != null && name.isNotEmpty) {
                await createCollection(name);
              }
            },
          ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.inbox_outlined,
              size: 48,
              color: colorScheme.onSurface.withValues(alpha: 0.3),
            ),
            const SizedBox(height: 12),
            Text(
              'No collections yet',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurface.withValues(alpha: 0.5),
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CollectionItem extends StatelessWidget {
  final Collection collection;
  const _CollectionItem({required this.collection});

  @override
  Widget build(BuildContext context) {
    return ExpansionTile(
      title: Text(collection.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
      leading: const Icon(Icons.folder_outlined, size: 20),
      trailing: _CollectionMenu(collection: collection),
      tilePadding: const EdgeInsets.only(left: 16, right: 8),
      childrenPadding: EdgeInsets.zero,
      children: collection.requests.map((req) => _RequestItem(request: req)).toList(),
    );
  }
}

class _CollectionMenu extends StatelessWidget {
  final Collection collection;
  const _CollectionMenu({required this.collection});

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      icon: const Icon(Icons.more_horiz, size: 20),
      itemBuilder: (context) => [
        const PopupMenuItem(value: 'add', child: Text('Add Request')),
        const PopupMenuItem(value: 'rename', child: Text('Rename')),
        const PopupMenuItem(value: 'export', child: Text('Export')),
        if (collection.sourceSpecUrl != null)
          const PopupMenuItem(value: 'refresh', child: Text('Refresh from Spec')),
        const PopupMenuItem(value: 'delete', child: Text('Delete', style: TextStyle(color: Colors.red))),
      ],
      onSelected: (value) async {
        if (value == 'add') {
          final req = HttpRequest(collectionId: collection.id);
          openRequest(req);
          await saveActiveRequest(collectionId: collection.id, name: 'New Request');
        } else if (value == 'rename') {
          final newName = await _showPromptDialog(context, 'Rename Collection', collection.name);
          if (newName != null && newName.isNotEmpty) {
            await renameCollection(collection.id, newName);
          }
        } else if (value == 'export') {
          await exportCollection(collection);
        } else if (value == 'refresh') {
          await refreshOpenApiCollection(collection.id);
        } else if (value == 'delete') {
          final confirm = await _showConfirmDialog(context, 'Delete Collection', 'Are you sure you want to delete ${collection.name}?');
          if (confirm == true) {
            await deleteCollection(collection.id);
          }
        }
      },
    );
  }
}

class _RequestItem extends StatelessWidget {
  final HttpRequest request;
  const _RequestItem({required this.request});

  @override
  Widget build(BuildContext context) {
    return PicoBuilder<AppState, String>(
      store: appStore,
      selector: (s) => s.activeRequest.id,
      builder: (context, activeId) {
        final isSelected = activeId == request.id;
        final theme = Theme.of(context);
        
        return ListTile(
          dense: true,
          selected: isSelected,
          selectedTileColor: theme.colorScheme.primaryContainer.withValues(alpha: 0.3),
          contentPadding: const EdgeInsets.only(left: 40, right: 8),
          title: Text(request.name, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13)),
          leading: SizedBox(
            width: 56,
            child: Text(
              request.method.name,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: _getMethodColor(request.method, context),
              ),
            ),
          ),
          trailing: _RequestMenu(request: request),
          onTap: () => openRequest(request),
        );
      },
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

class _RequestMenu extends StatelessWidget {
  final HttpRequest request;
  const _RequestMenu({required this.request});

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      icon: const Icon(Icons.more_horiz, size: 16),
      itemBuilder: (context) => [
        const PopupMenuItem(value: 'rename', child: Text('Rename')),
        const PopupMenuItem(value: 'duplicate', child: Text('Duplicate')),
        const PopupMenuItem(value: 'move', child: Text('Move to...')),
        const PopupMenuItem(value: 'delete', child: Text('Delete', style: TextStyle(color: Colors.red))),
      ],
      onSelected: (value) async {
        if (value == 'rename') {
          final newName = await _showPromptDialog(context, 'Rename Request', request.name);
          if (newName != null && newName.isNotEmpty) {
            openRequest(request);
            updateActiveRequest(request.copyWith(name: newName), markUnsaved: false);
            await saveActiveRequest();
          }
        } else if (value == 'duplicate') {
          await duplicateRequest(request.collectionId!, request);
        } else if (value == 'delete') {
          final confirm = await _showConfirmDialog(context, 'Delete Request', 'Are you sure you want to delete ${request.name}?');
          if (confirm == true) {
            await deleteRequest(request.collectionId!, request.id);
          }
        } else if (value == 'move') {
          final collections = appStore.state.collections;
          final colId = await showDialog<String>(
            context: context,
            builder: (context) {
              return SimpleDialog(
                title: const Text('Move to Collection'),
                children: collections.map((c) => 
                  SimpleDialogOption(
                    onPressed: () => Navigator.pop(context, c.id),
                    child: Text(c.name),
                  )
                ).toList(),
              );
            }
          );
          if (colId != null) {
            await moveRequest(request.collectionId!, colId, request.id);
          }
        }
      },
    );
  }
}

Future<String?> _showPromptDialog(BuildContext context, String title, [String initialValue = '']) {
  final controller = TextEditingController(text: initialValue);
  return showDialog<String>(
    context: context,
    builder: (context) {
      return AlertDialog(
        title: Text(title),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(border: OutlineInputBorder()),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, controller.text), child: const Text('Save')),
        ],
      );
    }
  );
}

Future<bool?> _showConfirmDialog(BuildContext context, String title, String content) {
  return showDialog<bool>(
    context: context,
    builder: (context) {
      return AlertDialog(
        title: Text(title),
        content: Text(content),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Theme.of(context).colorScheme.error),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      );
    }
  );
}
