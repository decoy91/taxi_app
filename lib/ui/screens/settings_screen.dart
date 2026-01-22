import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'dart:io';
import '../../core/database/database_helper.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Ajustes y Seguridad')),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text("RESPALDOS Y DATOS", 
              style: TextStyle(color: Color(0xFFFFC107), fontWeight: FontWeight.bold, letterSpacing: 1.2)),
            const SizedBox(height: 20),
            
            _buildSettingCard(
              icon: Icons.cloud_upload_rounded,
              title: "Generar Respaldo (CSV)",
              subtitle: "Exporta tus destinos e historial por correo.",
              color: Colors.blueAccent,
              onTap: () async => await DatabaseHelper.instance.exportarYEnviarRespaldo(),
            ),

            const SizedBox(height: 15),

            _buildSettingCard(
              icon: Icons.settings_backup_restore_rounded,
              title: "Restaurar Datos",
              subtitle: "Recupera información desde un archivo CSV.",
              color: const Color(0xFF4CAF50),
              onTap: () => _seleccionarArchivoYRestaurar(context),
            ),

            const SizedBox(height: 15),

            // NUEVO BOTÓN: BORRAR BASE DE DATOS
            _buildSettingCard(
              icon: Icons.delete_forever_rounded,
              title: "Borrar todos los datos",
              subtitle: "Elimina destinos e historial permanentemente.",
              color: Colors.redAccent,
              onTap: () => _confirmarBorradoTotal(context),
            ),
            
            const Spacer(),
            const Center(
              child: Text("v1.0.0 - Tarifa Taxi", style: TextStyle(color: Colors.white24, fontSize: 12)),
            )
          ],
        ),
      ),
    );
  }

  // LÓGICA DE CONFIRMACIÓN PARA BORRAR ALL
  void _confirmarBorradoTotal(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1E1E1E),
        title: const Text("¿Borrar todo?"),
        content: const Text(
          "Esta acción eliminará permanentemente todos tus destinos guardados y el historial de ganancias. No se puede deshacer.",
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("CANCELAR", style: TextStyle(color: Colors.white54)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () async {
              Navigator.pop(context);
              try {
                await DatabaseHelper.instance.borrarBaseDeDatosCompleta();
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text("Base de datos limpiada correctamente"), backgroundColor: Colors.orange),
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text("Error: $e"), backgroundColor: Colors.red),
                  );
                }
              }
            },
            child: const Text("SÍ, BORRAR TODO", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  // (Las funciones _seleccionarArchivoYRestaurar y _buildSettingCard se mantienen igual que antes...)
  void _seleccionarArchivoYRestaurar(BuildContext context) async {
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['csv'],
    );

    // Verificamos si el contexto sigue siendo válido después del await
    if (!context.mounted) return; 

    if (result != null && result.files.single.path != null) {
      _confirmarRestauracion(context, File(result.files.single.path!));
    }
}

  void _confirmarRestauracion(BuildContext context, File file) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1E1E1E),
        title: const Text("¿Restaurar datos?"),
        content: const Text("Se reemplazarán los datos actuales por los del respaldo."),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("CANCELAR")),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF4CAF50)),
            onPressed: () async {
              Navigator.pop(context);
              try {
                await DatabaseHelper.instance.restaurarDesdeCSV(file);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Restauración exitosa")));
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e")));
                }
              }
            },
            child: const Text("RESTAURAR"),
          ),
        ],
      ),
    );
  }

  Widget _buildSettingCard({
    required IconData icon, 
    required String title, 
    required String subtitle, 
    required Color color,
    required VoidCallback onTap
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(15),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF1E1E1E),
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: Colors.white10),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: color.withValues(alpha: 0.1), shape: BoxShape.circle),
              child: Icon(icon, color: color),
            ),
            const SizedBox(width: 15),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  Text(subtitle, style: const TextStyle(color: Colors.grey, fontSize: 12)),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios, size: 14, color: Colors.grey),
          ],
        ),
      ),
    );
  }
}