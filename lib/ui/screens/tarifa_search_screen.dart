import 'package:flutter/material.dart';
import '../../core/database/database_helper.dart';

class TarifaSearchScreen extends StatefulWidget {
  const TarifaSearchScreen({super.key});

  @override
  State<TarifaSearchScreen> createState() => _TarifaSearchScreenState();
}

class _TarifaSearchScreenState extends State<TarifaSearchScreen> {
  // CONTROLADOR PARA EL BUSCADOR
  final TextEditingController _searchController = TextEditingController();
  List<Map<String, dynamic>> _todosLosDestinos = [];
  List<Map<String, dynamic>> _destinosFiltrados = [];
  
  bool _mostrandoCheck = false;

  @override
  void initState() {
    super.initState();
    _cargarDestinos();
  }

  void _cargarDestinos() async {
    final datos = await DatabaseHelper.instance.obtenerDestinos();
    setState(() {
      _todosLosDestinos = datos;
      _destinosFiltrados = datos;
    });
  }

  void _animarExito() {
    setState(() => _mostrandoCheck = true);
    Future.delayed(const Duration(milliseconds: 1500), () {
      if (mounted) setState(() => _mostrandoCheck = false);
    });
  }

  void _filtrarDestinos(String query) {
    setState(() {
      _destinosFiltrados = _todosLosDestinos
          .where((d) => d['nombre'].toLowerCase().contains(query.toLowerCase()))
          .toList();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Tarifas y Cobros')),
      body: Stack(
        children: [
          Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: TextField(
                  controller: _searchController, // ASIGNAMOS EL CONTROLADOR
                  onChanged: _filtrarDestinos,
                  decoration: InputDecoration(
                    hintText: 'Buscar destino guardado...',
                    prefixIcon: const Icon(Icons.search, color: Color(0xFFFFC107)),
                    // AGREGAMOS EL BOTÓN X (SUFFIX ICON)
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.close, color: Colors.grey),
                            onPressed: () {
                              _searchController.clear();
                              _filtrarDestinos('');
                            },
                          )
                        : null,
                    filled: true,
                    fillColor: const Color(0xFF1E1E1E),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(15),
                      borderSide: BorderSide.none
                    ),
                  ),
                ),
              ),
              Expanded(
                child: _destinosFiltrados.isEmpty 
                  ? const Center(child: Text("Sin resultados"))
                  : ListView.builder(
                      itemCount: _destinosFiltrados.length,
                      padding: const EdgeInsets.only(bottom: 20),
                      itemBuilder: (context, index) {
                        final destino = _destinosFiltrados[index];
                        return ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
                          title: Text(destino['nombre'], style: const TextStyle(fontSize: 22)),
                          trailing: Text('\$${destino['precio']}', 
                            style: const TextStyle(fontSize: 30, color: Color(0xFFFFC107), fontWeight: FontWeight.bold)),
                          onTap: () {
                            // Acción al tocar
                          },
                        );
                      },
                    ),
              ),
            ],
          ),

          if (_mostrandoCheck)
            Container(
              color: Colors.black45,
              child: Center(
                child: AnimatedOpacity(
                  duration: const Duration(milliseconds: 500),
                  opacity: _mostrandoCheck ? 1.0 : 0.0,
                  child: Container(
                    padding: const EdgeInsets.all(30),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(color: Colors.green.withValues(alpha: 0.5), blurRadius: 20, spreadRadius: 5)
                      ],
                    ),
                    child: const Icon(Icons.check_circle, color: Color(0xFF4CAF50), size: 100),
                  ),
                ),
              ),
            ),
        ],
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.all(16),
        decoration: const BoxDecoration(
          color: Color(0xFF1E1E1E),
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.redAccent.withValues(alpha: 0.8),
                  foregroundColor: Colors.white,
                  minimumSize: const Size(0, 64),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
                onPressed: () => _mostrarRegistroFinanciero(context, esGasto: true),
                icon: const Icon(Icons.remove_circle_outline),
                label: const Text("GASTO", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF4CAF50), 
                  foregroundColor: Colors.white,
                  minimumSize: const Size(0, 64),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  elevation: 8,
                ),
                onPressed: () => _mostrarRegistroFinanciero(context, esGasto: false),
                icon: const Icon(Icons.add_card, size: 28),
                label: const Text("COBRO MANUAL", style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _mostrarRegistroFinanciero(BuildContext context, {required bool esGasto}) {
    final montoController = TextEditingController();
    final motivoController = TextEditingController(); 
    
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF121212),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(25))),
      builder: (modalContext) => Padding( // Cambiado a modalContext
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(modalContext).viewInsets.bottom,
          top: 20, left: 20, right: 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(width: 40, height: 4, color: Colors.grey, margin: const EdgeInsets.only(bottom: 20)),
            Text(esGasto ? 'Registrar Gasto' : 'Registrar Monto Cobrado', 
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: esGasto ? Colors.redAccent : Colors.white)),
            const SizedBox(height: 20),
            if (esGasto) ...[
              TextField(
                controller: motivoController,
                autofocus: true,
                decoration: const InputDecoration(
                  hintText: '¿En qué se gastó? (Ej. Gasolina)',
                  prefixIcon: Icon(Icons.edit, color: Colors.grey),
                ),
              ),
              const SizedBox(height: 15),
            ],
            TextField(
              controller: montoController,
              autofocus: !esGasto,
              keyboardType: TextInputType.number,
              textAlign: esGasto ? TextAlign.left : TextAlign.center,
              style: TextStyle(
                fontSize: 40, 
                fontWeight: FontWeight.bold, 
                color: esGasto ? Colors.redAccent : const Color(0xFFFFC107)
              ),
              decoration: InputDecoration(
                hintText: '0.00',
                prefixIcon: Icon(esGasto ? Icons.remove : Icons.attach_money, size: 30),
                border: InputBorder.none,
              ),
            ),
            const SizedBox(height: 25),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(double.infinity, 60),
                backgroundColor: esGasto ? Colors.redAccent : const Color(0xFF4CAF50),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () async {
                double monto = double.tryParse(montoController.text) ?? 0;
                if (monto > 0) {
                  // 1. CAPTURAR REFERENCIA ANTES DEL ASYNC GAP
                  final navigator = Navigator.of(modalContext);

                  if (esGasto) monto = monto * -1;

                  String nombreRegistro = esGasto 
                    ? (motivoController.text.isEmpty ? "Gasto" : "Gasto: ${motivoController.text}")
                    : "Cobro Manual";

                  // 2. OPERACIÓN ASÍNCRONA
                  await DatabaseHelper.instance.registrarViaje({
                    'destino_id': null,
                    'nombre_destino': nombreRegistro,
                    'monto': monto,
                    'fecha': DateTime.now().toString(),
                  });
                  
                  // 3. VERIFICAR SI SIGUE MONTADO
                  if (!mounted) return;

                  // 4. USAR REFERENCIA CAPTURADA
                  navigator.pop();
                  _animarExito();
                }
              },
              child: Text(esGasto ? 'CONFIRMAR GASTO' : 'CONFIRMAR COBRO', 
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
            ),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }
}