import 'package:flutter/material.dart';

import 'chat_screen.dart';
import 'driver_route_screen.dart';

class DriverHomeScreen extends StatefulWidget {
  const DriverHomeScreen({super.key});

  @override
  State<DriverHomeScreen> createState() => _DriverHomeScreenState();
}

class _DriverHomeScreenState extends State<DriverHomeScreen> {
  int _tab = 0;

  static const _tabs = [
    NavigationDestination(
      icon: Icon(Icons.map_outlined),
      label: 'Recorrido',
    ),
    NavigationDestination(
      icon: Icon(Icons.chat_outlined),
      label: 'Mensajes',
    ),
  ];

  static const _screens = [DriverRouteScreen(), ChatScreen()];

  @override
  Widget build(BuildContext context) => Scaffold(
    body: _screens[_tab],
    bottomNavigationBar: NavigationBar(
      selectedIndex: _tab,
      onDestinationSelected: (i) => setState(() => _tab = i),
      destinations: _tabs,
    ),
  );
}
