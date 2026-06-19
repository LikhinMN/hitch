import 'package:flutter/material.dart';
import 'request_editor.dart';
import 'response_viewer.dart';

class RequestPanel extends StatelessWidget {
  const RequestPanel({super.key});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: const [
          Expanded(flex: 1, child: RequestEditor()),
          Divider(height: 1, thickness: 2),
          Expanded(flex: 1, child: ResponseViewer()),
        ],
      ),
    );
  }
}
