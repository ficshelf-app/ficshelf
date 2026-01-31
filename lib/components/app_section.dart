import 'package:flutter/material.dart';

class AppSection extends StatelessWidget {
  final Widget header;
  final Widget child;

  const AppSection({super.key, required this.header, required this.child});

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: .start, children: [header, child, const SizedBox(height: 4)]);
  }
}
