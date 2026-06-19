import 'package:flutter/material.dart';
import 'package:pico/pico.dart';

import '../models/environment.dart';
import '../state/app_state.dart';
import 'environment_manager_dialog.dart';

class HitchTopBar extends StatelessWidget implements PreferredSizeWidget {
  const HitchTopBar({super.key});

  @override
  Size get preferredSize => const Size.fromHeight(56.0);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      title: const Text('hitch', style: TextStyle(fontWeight: FontWeight.bold)),
      elevation: 0,
      actions: const [
        Padding(
          padding: EdgeInsets.only(right: 16.0),
          child: Center(child: _EnvironmentSelector()),
        ),
      ],
    );
  }
}

class _EnvironmentSelector extends StatelessWidget {
  const _EnvironmentSelector();

  @override
  Widget build(BuildContext context) {
    return PicoBuilder<AppState, ({List<Environment> envs, String? activeId})>(
      store: appStore,
      selector: (s) => (envs: s.environments, activeId: s.activeEnvironmentId),
      builder: (context, state) {
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(6),
          ),
          child: DropdownButton<String?>(
            value: state.activeId,
            underline: const SizedBox(),
            hint: const Text('No Environment'),
            items: [
              const DropdownMenuItem<String?>(
                value: null,
                child: Text('No Environment'),
              ),
              if (state.envs.isNotEmpty)
                const DropdownMenuItem<String?>(
                  enabled: false,
                  value: 'divider',
                  child: Divider(),
                ),
              ...state.envs.map((e) => DropdownMenuItem<String?>(
                    value: e.id,
                    child: Text(e.name),
                  )),
              const DropdownMenuItem<String?>(
                enabled: false,
                value: 'divider2',
                child: Divider(),
              ),
              const DropdownMenuItem<String?>(
                value: 'manage',
                child: Row(
                  children: [
                    Icon(Icons.settings, size: 16),
                    SizedBox(width: 8),
                    Text('Manage Environments'),
                  ],
                ),
              ),
            ],
            onChanged: (val) {
              if (val == 'manage') {
                showDialog(
                  context: context,
                  builder: (_) => const EnvironmentManagerDialog(),
                );
              } else if (val != 'divider' && val != 'divider2') {
                setActiveEnvironment(val);
              }
            },
          ),
        );
      },
    );
  }
}
