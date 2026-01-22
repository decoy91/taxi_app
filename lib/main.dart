import 'package:flutter/material.dart';
import 'package:tarifa_taxi/ui/main_navigation.dart';

// 1. Cambiamos el main a un bloque async
void main() async {
  // 2. Esta línea es OBLIGATORIA para usar SQLite antes del runApp
  WidgetsFlutterBinding.ensureInitialized();
  
  runApp(const TaxiTarifaApp());
}

class TaxiTarifaApp extends StatelessWidget {
  const TaxiTarifaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Taxi Tarifas Pro',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        primaryColor: const Color(0xFFFFC107), 
        // 3. Corregido el color de fondo (Gris casi negro sólido)
        scaffoldBackgroundColor: const Color(0xFF121212), 
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFFFFC107),
          secondary: Color(0xFF4CAF50),
          surface: Color(0xFF1E1E1E),
        ),
        textTheme: const TextTheme(
          displayLarge: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Colors.white),
          bodyLarge: TextStyle(fontSize: 18, color: Colors.white70),
        ),
      ),
      home: const MainNavigation(),
    );
  }
}