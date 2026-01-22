import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../core/database/database_helper.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  List<Map<String, dynamic>> _datosHistorial = [];
  String _rangoTexto = "Todos los registros";

  @override
  void initState() {
    super.initState();
    _cargarHistorial();
  }

  List<Map<String, dynamic>> _unificarPorFecha(
    List<Map<String, dynamic>> data,
  ) {
    Map<String, Map<String, dynamic>> agrupados = {};

    for (var registro in data) {
      String fecha = registro['fecha'];
      if (!agrupados.containsKey(fecha)) {
        agrupados[fecha] = Map<String, dynamic>.from(registro);
      } else {
        agrupados[fecha]!['total_dia'] += registro['total_dia'];
        agrupados[fecha]!['cantidad_viajes'] += registro['cantidad_viajes'];
        String desgloseExistente = agrupados[fecha]!['desglose'] ?? "";
        String nuevoDesglose = registro['desglose'] ?? "";
        if (desgloseExistente.isNotEmpty && nuevoDesglose.isNotEmpty) {
          agrupados[fecha]!['desglose'] = "$desgloseExistente,$nuevoDesglose";
        }
      }
    }
    return agrupados.values.toList();
  }

  void _cargarHistorial({String? desde, String? hasta}) async {
    final rawData = await DatabaseHelper.instance.obtenerHistorial(
      desde: desde,
      hasta: hasta,
    );
    setState(() {
      _datosHistorial = _unificarPorFecha(rawData);
    });
  }

  void _seleccionarFechas(BuildContext context) async {
    final DateTimeRange? picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2023),
      lastDate: DateTime.now(),
      helpText: 'SELECCIONA UN RANGO',
      saveText: 'FILTRAR',
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.dark(
              primary: Color(0xFFFFC107), // Color de los días seleccionados
              onPrimary: Colors.black,
              surface: Color(0xFF1E1E1E),
              onSurface: Colors.white,
            ),
            textButtonTheme: TextButtonThemeData(
              style: TextButton.styleFrom(
                backgroundColor: Colors.red,
                textStyle: const TextStyle(
                  fontSize: 25,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      String desde = picked.start.toIso8601String().split('T')[0];
      String hasta = picked.end.toIso8601String().split('T')[0];
      setState(() => _rangoTexto = "$desde al $hasta");
      _cargarHistorial(desde: desde, hasta: hasta);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Historial de Ganancias'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(
              Icons.filter_alt_rounded,
              color: Color(0xFFFFC107),
            ),
            onPressed: () => _seleccionarFechas(context),
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              setState(() => _rangoTexto = "Todos los registros");
              _cargarHistorial();
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8.0),
            child: Text(
              _rangoTexto,
              style: const TextStyle(color: Colors.white54, fontSize: 14),
            ),
          ),
          if (_datosHistorial.isNotEmpty)
            Container(
              height: 220,
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 10),
              child: BarChart(
                BarChartData(
                  alignment: BarChartAlignment.spaceAround,
                  maxY: _obtenerMaxY() * 1.2,
                  barTouchData: BarTouchData(
                    touchTooltipData: BarTouchTooltipData(
                      getTooltipColor: (_) => const Color(0xFF1E1E1E),
                      getTooltipItem: (group, groupIndex, rod, rodIndex) {
                        String fecha =
                            _datosHistorial[group.x.toInt()]['fecha'];
                        return BarTooltipItem(
                          '$fecha\n', // Mostramos la fecha arriba
                          const TextStyle(color: Colors.white, fontSize: 12),
                          children: [
                            TextSpan(
                              text:
                                  '\$${rod.toY.toStringAsFixed(2)}', // El monto abajo
                              style: TextStyle(
                                color: rod.toY >= 0
                                    ? const Color(0xFFFFC107)
                                    : Colors.redAccent,
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                  titlesData: FlTitlesData(
                    show: true,
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (value, meta) {
                          int index = value.toInt();
                          if (index >= 0 && index < _datosHistorial.length) {
                            String fecha = _datosHistorial[index]['fecha'];
                            return Text(
                              fecha.substring(5),
                              style: const TextStyle(
                                fontSize: 10,
                                color: Colors.grey,
                              ),
                            );
                          }
                          return const Text('');
                        },
                      ),
                    ),
                    leftTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                  ),
                  gridData: const FlGridData(show: false),
                  borderData: FlBorderData(show: false),
                  barGroups: _datosHistorial
                      .asMap()
                      .entries
                      .map((e) {
                        final double totalDia = e.value['total_dia'];
                        return BarChartGroupData(
                          x: e.key,
                          barRods: [
                            BarChartRodData(
                              toY: totalDia,
                              color: totalDia >= 0
                                  ? const Color(0xFFFFC107)
                                  : Colors.redAccent,
                              width: 18,
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(6),
                              ),
                            ),
                          ],
                        );
                      })
                      .toList()
                      .reversed
                      .toList(),
                ),
              ),
            ),
          const Divider(height: 1, color: Colors.white12),
          Expanded(
            child: ListView.builder(
              itemCount: _datosHistorial.length,
              itemBuilder: (context, index) {
                final item = _datosHistorial[index];
                final bool esBalanceNegativo = item['total_dia'] < 0;
                List<String> registros = item['desglose']?.split(',') ?? [];

                return Container(
                  margin: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E1E1E),
                    borderRadius: BorderRadius.circular(12),
                    border: esBalanceNegativo
                        ? Border.all(color: Colors.redAccent.withValues(alpha: 0.3))
                        : null,
                  ),
                  child: Theme(
                    data: Theme.of(
                      context,
                    ).copyWith(dividerColor: Colors.transparent),
                    child: ExpansionTile(
                      leading: CircleAvatar(
                        backgroundColor: Colors.black26,
                        child: Icon(
                          esBalanceNegativo
                              ? Icons.trending_down
                              : Icons.calendar_month,
                          size: 18,
                          color: esBalanceNegativo
                              ? Colors.redAccent
                              : const Color(0xFFFFC107),
                        ),
                      ),
                      title: Text(
                        item['fecha'],
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text(
                        "${item['cantidad_viajes']} movimientos hoy",
                        style: const TextStyle(color: Colors.grey),
                      ),
                      trailing: Text(
                        "\$${item['total_dia'].toStringAsFixed(2)}",
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: esBalanceNegativo
                              ? Colors.redAccent
                              : const Color(0xFF4CAF50),
                        ),
                      ),
                      children: [
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: const BoxDecoration(
                            color: Colors.black12,
                            borderRadius: BorderRadius.vertical(
                              bottom: Radius.circular(12),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                "DETALLE DE MOVIMIENTOS:",
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.grey,
                                  letterSpacing: 1.1,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: registros.map((reg) {
                                  List<String> partes = reg.split('|');
                                  String info = partes[0];
                                  String montoStr = partes.length > 1
                                      ? partes[1]
                                      : reg;

                                  // Identificamos si este registro específico es un gasto
                                  final bool esGasto = montoStr.contains('-');

                                  return Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF2C2C2C),
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                        color: esGasto
                                            ? Colors.redAccent.withValues(alpha: 0.3)
                                            : Colors.white10,
                                      ),
                                    ),
                                    child: Column(
                                      children: [
                                        Text(
                                          info,
                                          style: TextStyle(
                                            fontSize: 20,
                                            color: esGasto
                                                ? Colors.redAccent.withValues(alpha: 
                                                    0.7,
                                                  )
                                                : Colors.white70,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          montoStr,
                                          style: TextStyle(
                                            fontSize: 25,
                                            fontWeight: FontWeight.bold,
                                            color: esGasto
                                                ? Colors.redAccent
                                                : const Color(0xFFFFC107),
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                }).toList(),
                              ),
                            ],
                          ),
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

  double _obtenerMaxY() {
    if (_datosHistorial.isEmpty) return 100;
    // Usamos el valor absoluto para que los gastos también definan la altura de la gráfica si son muy grandes
    return _datosHistorial
        .map((e) => (e['total_dia'] as double).abs())
        .reduce((a, b) => a > b ? a : b);
  }
}
