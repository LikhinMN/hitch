import 'package:flutter/material.dart';
import 'package:pico/pico.dart';

import '../models/environment.dart';
import '../state/app_state.dart';

class EnvironmentManagerDialog extends StatefulWidget {
  const EnvironmentManagerDialog({super.key});

  @override
  State<EnvironmentManagerDialog> createState() => _EnvironmentManagerDialogState();
}

class _EnvironmentManagerDialogState extends State<EnvironmentManagerDialog> {
  Environment? _selectedEnv;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      child: SizedBox(
        width: 800,
        height: 600,
        child: PicoBuilder<AppState, List<Environment>>(
          store: appStore,
          selector: (s) => s.environments,
          builder: (context, environments) {
            if (_selectedEnv != null) {
              final env = environments.where((e) => e.id == _selectedEnv!.id).firstOrNull;
              _selectedEnv = env;
            }
            if (_selectedEnv == null && environments.isNotEmpty) {
              _selectedEnv = environments.first;
            }

            return Row(
              children: [
                // Left Sidebar
                Container(
                  width: 250,
                  decoration: BoxDecoration(
                    border: Border(right: BorderSide(color: Theme.of(context).dividerColor)),
                  ),
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Row(
                          children: [
                            const Expanded(child: Text('Environments', style: TextStyle(fontWeight: FontWeight.bold))),
                            IconButton(
                              icon: const Icon(Icons.add, size: 20),
                              onPressed: () async {
                                await createEnvironment('New Environment');
                                setState(() {
                                  _selectedEnv = appStore.state.environments.last;
                                });
                              },
                            ),
                          ],
                        ),
                      ),
                      const Divider(height: 1),
                      Expanded(
                        child: ListView.builder(
                          itemCount: environments.length,
                          itemBuilder: (context, index) {
                            final env = environments[index];
                            final isSelected = _selectedEnv?.id == env.id;
                            return ListTile(
                              title: Text(env.name),
                              selected: isSelected,
                              onTap: () {
                                setState(() { _selectedEnv = env; });
                              },
                              trailing: IconButton(
                                icon: const Icon(Icons.delete, size: 16),
                                onPressed: () async {
                                  if (isSelected) {
                                    setState(() { _selectedEnv = null; });
                                  }
                                  await deleteEnvironment(env.id);
                                },
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
                
                // Right panel
                Expanded(
                  child: _selectedEnv == null
                      ? const Center(child: Text('Select or create an environment'))
                      : _EnvironmentEditor(environment: _selectedEnv!),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _EnvironmentEditor extends StatelessWidget {
  final Environment environment;
  const _EnvironmentEditor({required this.environment});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: TextFormField(
            initialValue: environment.name,
            decoration: const InputDecoration(labelText: 'Environment Name', border: OutlineInputBorder()),
            onChanged: (val) {
              updateEnvironment(environment.copyWith(name: val, updatedAt: DateTime.now()));
            },
          ),
        ),
        const Divider(),
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            children: [
              const Text('Variables', style: TextStyle(fontWeight: FontWeight.bold)),
              const Spacer(),
              ElevatedButton.icon(
                icon: const Icon(Icons.add, size: 16),
                label: const Text('Add Variable'),
                onPressed: () {
                  final vars = List<EnvironmentVariable>.from(environment.variables)..add(EnvironmentVariable());
                  updateEnvironment(environment.copyWith(variables: vars, updatedAt: DateTime.now()));
                },
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            itemCount: environment.variables.length,
            itemBuilder: (context, index) {
              final v = environment.variables[index];
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                child: Row(
                  children: [
                    Checkbox(
                      value: v.enabled,
                      onChanged: (val) {
                        final vars = List<EnvironmentVariable>.from(environment.variables);
                        vars[index] = v.copyWith(enabled: val);
                        updateEnvironment(environment.copyWith(variables: vars, updatedAt: DateTime.now()));
                      },
                    ),
                    Expanded(
                      flex: 1,
                      child: TextFormField(
                        initialValue: v.key,
                        decoration: const InputDecoration(hintText: 'Key', isDense: true),
                        onChanged: (val) {
                          final vars = List<EnvironmentVariable>.from(environment.variables);
                          vars[index] = v.copyWith(key: val);
                          updateEnvironment(environment.copyWith(variables: vars, updatedAt: DateTime.now()));
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 2,
                      child: TextFormField(
                        initialValue: v.value,
                        decoration: const InputDecoration(hintText: 'Value', isDense: true),
                        onChanged: (val) {
                          final vars = List<EnvironmentVariable>.from(environment.variables);
                          vars[index] = v.copyWith(value: val);
                          updateEnvironment(environment.copyWith(variables: vars, updatedAt: DateTime.now()));
                        },
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, size: 16),
                      onPressed: () {
                        final vars = List<EnvironmentVariable>.from(environment.variables)..removeAt(index);
                        updateEnvironment(environment.copyWith(variables: vars, updatedAt: DateTime.now()));
                      },
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
