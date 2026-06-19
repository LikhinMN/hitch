import 'package:flutter/material.dart';

import 'state/app_state.dart';
import 'widgets/top_bar.dart';
import 'widgets/sidebar/sidebar.dart';
import 'widgets/request_builder/request_panel.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeApp();
  runApp(const HitchApp());
}

class HitchApp extends StatelessWidget {
  const HitchApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'hitch',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF6C5CE7),
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      home: const HitchShell(),
    );
  }
}

class HitchShell extends StatelessWidget {
  const HitchShell({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const HitchTopBar(),
      body: const Row(
        children: [
          Sidebar(),
          RequestPanel(),
        ],
      ),
    );
  }
}
