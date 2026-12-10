import 'package:flutter/material.dart';

void main() {
  runApp(const OmsApp());
}

class OmsApp extends StatelessWidget {
  const OmsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'OMS',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
        useMaterial3: true,
      ),
      home: const Scaffold(
        body: Center(
          child: Text('OMS'),
        ),
      ),
    );
  }
}
