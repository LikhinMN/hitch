import 'package:flutter/material.dart';
import 'package:pico/pico.dart';
import '../../models/history_entry.dart';
import '../../state/app_state.dart';
import 'request_editor.dart';
import 'response_viewer.dart';

class RequestPanel extends StatelessWidget {
  const RequestPanel({super.key});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          PicoBuilder<AppState, HistoryEntry?>(
            store: appStore,
            selector: (s) => s.activeHistoryEntry,
            builder: (context, activeHistoryEntry) {
              if (activeHistoryEntry != null) {
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  color: Theme.of(context).colorScheme.tertiaryContainer,
                  child: Row(
                    children: [
                      Icon(Icons.history, color: Theme.of(context).colorScheme.onTertiaryContainer),
                      const SizedBox(width: 8),
                      Text(
                        'Viewing History (Read-Only)',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).colorScheme.onTertiaryContainer,
                        ),
                      ),
                      const Spacer(),
                      ElevatedButton.icon(
                        icon: const Icon(Icons.restore),
                        label: const Text('Restore to Request Builder'),
                        style: ElevatedButton.styleFrom(
                          foregroundColor: Theme.of(context).colorScheme.onTertiaryContainer,
                          backgroundColor: Theme.of(context).colorScheme.tertiaryContainer,
                        ),
                        onPressed: () {
                          restoreHistoryEntry(activeHistoryEntry);
                        },
                      ),
                    ],
                  ),
                );
              }
              return const SizedBox.shrink();
            },
          ),
          const Expanded(flex: 1, child: RequestEditor()),
          const Divider(height: 1, thickness: 2),
          const Expanded(flex: 1, child: ResponseViewer()),
        ],
      ),
    );
  }
}
