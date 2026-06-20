import 'package:flutter/material.dart';

class JsonViewer extends StatefulWidget {
  final dynamic jsonNode;
  final int initilExpandedDepth;
  const JsonViewer({super.key, required this.jsonNode, this.initilExpandedDepth = 2});

  @override
  State<JsonViewer> createState() => _JsonViewerState();
}

class _JsonViewerState extends State<JsonViewer> {
  @override
  Widget build(BuildContext context) {
    return _JsonNode(
      node: widget.jsonNode,
      nodeName: null,
      currentDepth: 0,
      initialExpandedDepth: widget.initilExpandedDepth,
    );
  }
}

class _JsonNode extends StatefulWidget {
  final dynamic node;
  final String? nodeName;
  final int currentDepth;
  final int initialExpandedDepth;

  const _JsonNode({
    required this.node,
    required this.nodeName,
    required this.currentDepth,
    required this.initialExpandedDepth,
  });

  @override
  State<_JsonNode> createState() => _JsonNodeState();
}

class _JsonNodeState extends State<_JsonNode> {
  late bool isExpanded;

  @override
  void initState() {
    super.initState();
    isExpanded = widget.currentDepth < widget.initialExpandedDepth;
  }

  @override
  Widget build(BuildContext context) {
    if (widget.node is Map) {
      return _buildMapNode(widget.node as Map);
    } else if (widget.node is List) {
      return _buildListNode(widget.node as List);
    } else {
      return _buildPrimitiveNode(widget.node);
    }
  }

  Widget _buildMapNode(Map map) {
    if (map.isEmpty) {
      return _buildLine(widget.nodeName, '{}', null);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildExpandableHeader(widget.nodeName, '{', isExpanded, () {
          setState(() {
            isExpanded = !isExpanded;
          });
        }, ' \${map.length} items }'),
        if (isExpanded)
          Padding(
            padding: const EdgeInsets.only(left: 16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: map.entries.map((e) {
                return _JsonNode(
                  node: e.value,
                  nodeName: e.key.toString(),
                  currentDepth: widget.currentDepth + 1,
                  initialExpandedDepth: widget.initialExpandedDepth,
                );
              }).toList(),
            ),
          ),
        if (isExpanded) const Text('}', style: TextStyle(fontFamily: 'monospace')),
      ],
    );
  }

  Widget _buildListNode(List list) {
    if (list.isEmpty) {
      return _buildLine(widget.nodeName, '[]', null);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildExpandableHeader(widget.nodeName, '[', isExpanded, () {
          setState(() {
            isExpanded = !isExpanded;
          });
        }, ' \${list.length} items ]'),
        if (isExpanded)
          Padding(
            padding: const EdgeInsets.only(left: 16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: list.asMap().entries.map((e) {
                return _JsonNode(
                  node: e.value,
                  nodeName: e.key.toString(),
                  currentDepth: widget.currentDepth + 1,
                  initialExpandedDepth: widget.initialExpandedDepth,
                );
              }).toList(),
            ),
          ),
        if (isExpanded) const Text(']', style: TextStyle(fontFamily: 'monospace')),
      ],
    );
  }

  Widget _buildExpandableHeader(String? name, String openChar, bool expanded, VoidCallback onTap, String collapsedText) {
    return InkWell(
      onTap: onTap,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            expanded ? Icons.arrow_drop_down : Icons.arrow_right,
            size: 16,
          ),
          if (name != null)
            Text('"\$name": ', style: const TextStyle(color: Colors.blueAccent, fontFamily: 'monospace')),
          Text(openChar, style: const TextStyle(fontFamily: 'monospace')),
          if (!expanded)
            Text(collapsedText, style: const TextStyle(color: Colors.grey, fontFamily: 'monospace')),
        ],
      ),
    );
  }

  Widget _buildPrimitiveNode(dynamic node) {
    String valueStr;
    Color color;

    if (node == null) {
      valueStr = 'null';
      color = Colors.grey;
    } else if (node is String) {
      valueStr = '"\$node"';
      color = Colors.green;
    } else if (node is num) {
      valueStr = node.toString();
      color = Colors.orange;
    } else if (node is bool) {
      valueStr = node.toString();
      color = Colors.purpleAccent;
    } else {
      valueStr = node.toString();
      color = Colors.white;
    }

    return Padding(
      padding: const EdgeInsets.only(left: 16.0, top: 2, bottom: 2),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (widget.nodeName != null)
            Text('"\${widget.nodeName}": ', style: const TextStyle(color: Colors.blueAccent, fontFamily: 'monospace')),
          Flexible(
            child: SelectableText(
              valueStr,
              style: TextStyle(color: color, fontFamily: 'monospace'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLine(String? name, String value, Color? color) {
    return Padding(
      padding: const EdgeInsets.only(left: 16.0, top: 2, bottom: 2),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (name != null)
            Text('"\$name": ', style: const TextStyle(color: Colors.blueAccent, fontFamily: 'monospace')),
          Text(value, style: TextStyle(color: color, fontFamily: 'monospace')),
        ],
      ),
    );
  }
}
