import 'package:flutter/material.dart';

import 'screens/home_screen.dart';

void main() => runApp(const TruckPrototypeApp());

class TruckPrototypeApp extends StatelessWidget {
  const TruckPrototypeApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Truck on Route',
    theme: ThemeData(colorSchemeSeed: Colors.green, useMaterial3: true),
    home: const HomeScreen(),
    debugShowCheckedModeBanner: false,
  );
}
