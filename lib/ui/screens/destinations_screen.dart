import 'package:flutter/material.dart';
import '../../core/database/database_helper.dart';

class DestinationsScreen extends StatefulWidget {
  const DestinationsScreen({super.key});

  @override
  State<DestinationsScreen> createState() => _DestinationsScreenState();
}

class _DestinationsScreenState extends State<DestinationsScreen> {
  final TextEditingController _nombreController = TextEditingController();
  final TextEditingController _precioController = TextEditingController();
  final TextEditingController _searchController = TextEditingController();

  List<Map<String, dynamic>> _todosLosDestinos = [];
  List<Map<String, dynamic>> _destinosFiltrados = [];

  @override
  void initState() {
    super.initState();
    _cargarDestinos();
  }

  void _cargarDestinos() async {
    final data = await DatabaseHelper.instance.obtenerDestinos();
    setState(() {
      _todosLosDestinos = data;
      _destinosFiltrados = data;
    });
  }

  void _filtrarDestinos(String query) {
    setState(() {
      _destinosFiltrados = _todosLosDestinos
          .where((d) => d['nombre'].toLowerCase().contains(query.toLowerCase()))
          .toList();
    });
  }

  // NUEVA FUNCIÓN: Diálogo para borrar toda la lista
  void _confirmarBorrarTodo(BuildContext context) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog( // Renombrado a dialogContext
        backgroundColor: const Color(0xFF1E1E1E),
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Colors.redAccent),
            SizedBox(width: 10),
            Text("¿Borrar todo?"),
          ],
        ),
        content: const Text(
          "Esta acción eliminará TODOS tus destinos guardados de forma permanente. ¿Estás seguro?",
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text("CANCELAR", style: TextStyle(color: Colors.white54)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () async {
              // 1. Capturamos las referencias necesarias ANTES del await
              final navigator = Navigator.of(dialogContext);
              final scaffoldMessenger = ScaffoldMessenger.of(context);

              // 2. Ejecutamos la lógica asíncrona (el ciclo de borrado)
              for (var d in _todosLosDestinos) {
                await DatabaseHelper.instance.eliminarDestino(d['id']);
              }
              
              // 3. Verificamos si el State todavía existe (está montado)
              if (!mounted) return;

              // 4. Usamos las referencias guardadas, no el context original
              navigator.pop();
              _cargarDestinos(); // Refrescar lista vacía
              
              scaffoldMessenger.showSnackBar(
                const SnackBar(
                  content: Text("Se han eliminado todos los destinos"),
                  backgroundColor: Colors.redAccent,
                ),
              );
            },
            child: const Text("BORRAR TODO", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _nombreController.dispose();
    _precioController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Administrar Tarifas'),
        actions: [
          if (_todosLosDestinos.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete_sweep, color: Colors.redAccent),
              tooltip: 'Borrar toda la lista',
              onPressed: () => _confirmarBorrarTodo(context),
            ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12.0),
            child: Row(
              children: [
                // BUSCADOR
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    onChanged: _filtrarDestinos,
                    decoration: InputDecoration(
                      hintText: 'Buscar destino...',
                      prefixIcon: const Icon(Icons.search, color: Color(0xFFFFC107)),
                      filled: true,
                      fillColor: const Color(0xFF1E1E1E),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(15),
                        borderSide: BorderSide.none,
                      ),
                      suffixIcon: _searchController.text.isNotEmpty 
                        ? IconButton(
                            icon: const Icon(Icons.clear), 
                            onPressed: () {
                              _searchController.clear();
                              _filtrarDestinos('');
                            }) 
                        : null,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                // BOTÓN AGREGAR DESTINO AL COSTADO DEL BUSCADOR
                Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFF4CAF50),
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: IconButton(
                    icon: const Icon(Icons.add_location_alt, color: Colors.white),
                    onPressed: () => _mostrarFormulario(context),
                  ),
                ),
              ],
            ),
          ),

          Expanded(
            child: _destinosFiltrados.isEmpty
                ? const Center(child: Text("No se encontraron destinos."))
                : ListView.builder(
                    itemCount: _destinosFiltrados.length,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    itemBuilder: (context, index) {
                      final destino = _destinosFiltrados[index];
                      return Card(
                        color: const Color(0xFF1E1E1E),
                        margin: const EdgeInsets.symmetric(vertical: 4),
                        child: ListTile(
                          leading: const Icon(Icons.location_on, color: Color(0xFFFFC107)),
                          title: Text(destino['nombre'], style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                          subtitle: Text('Tarifa: \$${destino['precio']}', style: const TextStyle(fontSize: 18),),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.edit_note, color: Colors.blue, size: 30,),
                                onPressed: () => _mostrarFormulario(context, destino: destino),
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 30,),
                                onPressed: () => _confirmarBorrado(context, destino),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  void _mostrarFormulario(BuildContext context, {Map<String, dynamic>? destino}) {
    final bool esEdicion = destino != null;
    if (esEdicion) {
      _nombreController.text = destino['nombre'];
      _precioController.text = destino['precio'].toString();
    } else {
      _nombreController.clear();
      _precioController.clear();
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF121212),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (modalContext) => Padding( // Cambiamos a modalContext para evitar confusión
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(modalContext).viewInsets.bottom,
          top: 25, left: 20, right: 20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(esEdicion ? 'Actualizar Tarifa' : 'Nueva Tarifa', 
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFFFFC107))),
            const SizedBox(height: 20),
            TextField(
              controller: _nombreController,
              textCapitalization: TextCapitalization.characters,
              decoration: const InputDecoration(labelText: 'Nombre del lugar', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 15),
            TextField(
              controller: _precioController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Precio (\$)', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(double.infinity, 56),
                backgroundColor: esEdicion ? Colors.blue : const Color(0xFFFFC107),
              ),
              onPressed: () async {
                final nombre = _nombreController.text.trim();
                final precio = _precioController.text.trim();

                if (nombre.isNotEmpty && precio.isNotEmpty) {
                  // 1. CAPTURAR REFERENCIAS ANTES DEL ASYNC GAP
                  final navigator = Navigator.of(modalContext);
                  final scaffoldMessenger = ScaffoldMessenger.of(context);

                  if (esEdicion) {
                    await DatabaseHelper.instance.actualizarDestino({
                      'id': destino['id'],
                      'nombre': nombre.toUpperCase(),
                      'precio': double.parse(precio),
                    });
                  } else {
                    try {
                      await DatabaseHelper.instance.insertarDestino({
                        'nombre': nombre.toUpperCase(),
                        'precio': double.parse(precio),
                      });
                    } catch (e) {
                      // Usamos la referencia capturada
                      scaffoldMessenger.showSnackBar(
                        const SnackBar(content: Text('Ya existe este destino'))
                      );
                      return;
                    }
                  }

                  // 2. VERIFICAR SI EL WIDGET SIGUE MONTADO
                  if (!mounted) return;

                  // 3. USAR LA REFERENCIA CAPTURADA
                  navigator.pop();
                  _cargarDestinos();
                }
              },
              child: Text(esEdicion ? 'ACTUALIZAR' : 'GUARDAR', 
                  style: TextStyle(color: esEdicion ? Colors.white : Colors.black, fontWeight: FontWeight.bold)),
            ),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  void _confirmarBorrado(BuildContext context, Map<String, dynamic> destino) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog( // Renombramos para claridad
        backgroundColor: const Color(0xFF1E1E1E),
        title: const Text("Confirmar"),
        content: Text("¿Eliminar '${destino['nombre']}'?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(), 
            child: const Text("CANCELAR")
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () async {
              // 1. Capturamos el Navigator antes de la operación asíncrona
              final navigator = Navigator.of(dialogContext);

              // 2. Operación asíncrona en la base de datos
              await DatabaseHelper.instance.eliminarDestino(destino['id']);
              
              // 3. Verificamos que el widget siga montado antes de actualizar la UI
              if (!mounted) return;

              // 4. Usamos la referencia capturada
              navigator.pop();
              _cargarDestinos();
            },
            child: const Text("ELIMINAR", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}