import 'package:flutter/material.dart';

class SavedPage extends StatelessWidget {
  const SavedPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(Icons.bookmark_outline, size: 64, color: Colors.grey.shade300),
        const SizedBox(height: 12),
        Text('Saved places',
            style: TextStyle(fontSize: 16, color: Colors.grey.shade500)),
      ]),
    );
  }
}