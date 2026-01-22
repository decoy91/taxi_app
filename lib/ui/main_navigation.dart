import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:curved_navigation_bar/curved_navigation_bar.dart';
import 'package:tarifa_taxi/ui/screens/cierre_screen.dart';
import 'package:tarifa_taxi/ui/screens/destinations_screen.dart';
import 'package:tarifa_taxi/ui/screens/history_screen.dart';
import 'package:tarifa_taxi/ui/screens/settings_screen.dart';
import 'package:tarifa_taxi/ui/screens/tarifa_search_screen.dart';

class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  int _selectedIndex = 0;

  // Lista de pantallas principales
  final List<Widget> _screens = [
    const TarifaSearchScreen(),
    const DestinationsScreen(),
    const CierreScreen(), 
    const HistoryScreen(), 
    const SettingsScreen()
  ];

  Future<bool> _confirmarSalida(BuildContext context) async {
    return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            backgroundColor: const Color(0xFF1E1E1E),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
            title: const Row(
              children: [
                Icon(Icons.exit_to_app, color: Color(0xFFFFC107)),
                SizedBox(width: 10),
                Text("¿Salir de la App?"),
              ],
            ),
            content: const Text(
              "¿Estás seguro de que quieres cerrar la aplicación?",
              style: TextStyle(color: Colors.white70),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text("CANCELAR", style: TextStyle(color: Colors.white54)),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.redAccent,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                onPressed: () => Navigator.pop(context, true),
                child: const Text("SALIR",
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        ) ??
        false;
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false, 
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        final bool salir = await _confirmarSalida(context);
        if (salir) {
          SystemNavigator.pop(); 
        }
      },
      child: Scaffold(
        // Cambiamos el fondo del Scaffold para que coincida con la barra si es necesario
        backgroundColor: const Color(0xFF121212),
        body: _screens[_selectedIndex],
        bottomNavigationBar: CurvedNavigationBar(
          index: _selectedIndex,
          height: 60.0,
          items: const <Widget>[
            Icon(Icons.local_taxi, size: 30, color: Colors.black),
            Icon(Icons.map, size: 30, color: Colors.black),
            Icon(Icons.analytics, size: 30, color: Colors.black),
            Icon(Icons.bar_chart, size: 30, color: Colors.black),
            Icon(Icons.settings, size: 30, color: Colors.black),
          ],
          color: const Color(0xFF4CAF50), // Color de la barra (Amarillo)
          buttonBackgroundColor: const Color(0xFFFFC107), // Color del círculo flotante
          backgroundColor: Colors.transparent, // Color de fondo detrás de la curva
          animationCurve: Curves.easeInOut,
          animationDuration: const Duration(milliseconds: 500),
          onTap: (index) {
            setState(() {
              _selectedIndex = index;
            });
          },
          letIndexChange: (index) => true,
        ),
      ),
    );
  }
}