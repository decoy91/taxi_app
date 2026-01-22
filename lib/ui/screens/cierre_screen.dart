import 'package:flutter/material.dart';
import '../../core/database/database_helper.dart';

class CierreScreen extends StatefulWidget {
  const CierreScreen({super.key});

  @override
  State<CierreScreen> createState() => _CierreScreenState();
}

class _CierreScreenState extends State<CierreScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Resumen del Día')),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: DatabaseHelper.instance.obtenerPasajesDelDia(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: Color(0xFFFFC107)));
          }
          
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(
              child: Text("No hay viajes registrados hoy.", 
              style: TextStyle(color: Colors.white54))
            );
          }

          final viajesDelDia = snapshot.data!;
          // El cálculo del total suma positivos y resta negativos automáticamente
          double total = viajesDelDia.fold(0, (sum, item) => sum + item['monto']);
          
          String desgloseDetallado = viajesDelDia.map((v) {
            String hora = v['fecha'].toString().substring(11, 16);
            String nombre = v['nombre_destino'] ?? "Cobro Manual";
            return "$hora - $nombre|\$${v['monto']}";
          }).join(',');

          return Column(
            children: [
              // CARD DE TOTAL (Ganancia Neta)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                margin: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: total >= 0 
                      ? const Color(0xFF4CAF50).withValues(alpha: 0.1) 
                      : Colors.redAccent.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: total >= 0 ? const Color(0xFF4CAF50).withValues(alpha: 0.5) : Colors.redAccent.withValues(alpha: 0.5), 
                    width: 2
                  ),
                ),
                child: Column(
                  children: [
                    Text(total >= 0 ? "GANANCIA NETA HOY" : "BALANCE NEGATIVO HOY", 
                      style: TextStyle(
                        fontSize: 14, 
                        letterSpacing: 1.2, 
                        color: total >= 0 ? Colors.greenAccent : Colors.redAccent
                      )),
                    const SizedBox(height: 8),
                    Text("\$${total.toStringAsFixed(2)}", 
                      style: TextStyle(
                        fontSize: 48, 
                        fontWeight: FontWeight.bold, 
                        color: total >= 0 ? const Color(0xFF4CAF50) : Colors.redAccent
                      )),
                    Text("${viajesDelDia.length} movimientos realizados", 
                      style: const TextStyle(color: Colors.white70)),
                  ],
                ),
              ),
              
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                child: Align(alignment: Alignment.centerLeft, 
                  child: Text("DETALLE DE MOVIMIENTOS", 
                    style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey, fontSize: 12))),
              ),

              Expanded(
                child: ListView.builder(
                  itemCount: viajesDelDia.length,
                  itemBuilder: (context, index) {
                    final v = viajesDelDia[index];
                    final bool esGasto = v['monto'] < 0;

                    return ListTile(
                      leading: CircleAvatar(
                        backgroundColor: const Color(0xFF1E1E1E),
                        child: Icon(
                          esGasto ? Icons.money_off : Icons.directions_car, 
                          size: 18, 
                          color: esGasto ? Colors.redAccent : const Color(0xFFFFC107)
                        ),
                      ),
                      title: Text(
                        v['nombre_destino'] ?? "Cobro Manual",
                        style: TextStyle(color: esGasto ? Colors.redAccent.withValues(alpha: 0.9) : Colors.white),
                      ),
                      subtitle: Text(v['fecha'].toString().substring(11, 16)),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            "\$${v['monto']}", 
                            style: TextStyle(
                              fontWeight: FontWeight.bold, 
                              fontSize: 16,
                              color: esGasto ? Colors.redAccent : Colors.white
                            )
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete_sweep, color: Colors.redAccent, size: 20),
                            onPressed: () => _confirmarEliminarRegistro(context, v),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),

              // BOTÓN DE CIERRE
              Padding(
                padding: const EdgeInsets.all(20),
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.redAccent,
                    minimumSize: const Size(double.infinity, 60),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15))
                  ),
                  onPressed: () => _confirmarCierre(context, total, viajesDelDia.length, desgloseDetallado),
                  child: const Text("FINALIZAR Y CERRAR DÍA", 
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                ),
              )
            ],
          );
        },
      ),
    );
  }

  void _confirmarEliminarRegistro(BuildContext context, Map<String, dynamic> viaje) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: const Color(0xFF1E1E1E),
        title: const Text("¿Eliminar registro?"),
        content: Text("¿Deseas quitar el registro de \$${viaje['monto']}?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(), 
            child: const Text("CANCELAR"),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () async {
              // Guardamos el Navigator antes del await para no usar el context después del gap asíncrono
              final navigator = Navigator.of(dialogContext);

              await DatabaseHelper.instance.eliminarPasajeDelDia(viaje['id']);
              
              // Verificamos si el State todavía está montado
              if (!mounted) return;

              // Cerramos el diálogo usando la referencia guardada
              navigator.pop();
              
              // Actualizamos la interfaz
              setState(() {}); 
            }, 
            child: const Text("ELIMINAR", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _confirmarCierre(BuildContext context, double totalFinal, int cantidad, String desglose) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: const Color(0xFF1E1E1E),
        title: const Text("¿Cerrar caja?"),
        content: Text("Se guardará un total neto de \$${totalFinal.toStringAsFixed(2)} en tu historial."),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(), 
            child: const Text("CANCELAR", style: TextStyle(color: Colors.white70))
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () async {
              // 1. Capturamos las referencias antes del 'await'
              final navigator = Navigator.of(dialogContext);
              final scaffoldMessenger = ScaffoldMessenger.of(context);

              // 2. Operación asíncrona
              await DatabaseHelper.instance.cerrarDia(totalFinal, cantidad, desglose); 
              
              // 3. Verificamos si el widget sigue en el árbol
              if (!mounted) return;

              // 4. Usamos las referencias guardadas
              navigator.pop();
              setState(() {});
              
              scaffoldMessenger.showSnackBar(
                const SnackBar(
                  content: Text("Día finalizado exitosamente"),
                  backgroundColor: Colors.green,
                )
              );
            }, 
            child: const Text("SÍ, CERRAR", style: TextStyle(color: Colors.white))
          ),
        ],
      ),
    );
  }
}