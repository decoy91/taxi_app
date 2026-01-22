import 'dart:convert';
import 'dart:io';

import 'package:csv/csv.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('taxi_app.db');
    return _database!;
  }

Future<Database> _initDB(String filePath) async {
  final dbPath = await getDatabasesPath();
  final path = join(dbPath, filePath);

  // Asegúrate de usar 'await' aquí
  return await openDatabase(
  path,
  version: 2, // <--- Sube la versión a 2
  onCreate: _createDB,
  onUpgrade: _onUpgrade, // <--- Agrega esta línea
);
}

  Future _createDB(Database db, int version) async {
    // Tabla de Destinos (con UNIQUE para evitar duplicidad de nombres)
    await db.execute('''
      CREATE TABLE destinos (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nombre TEXT NOT NULL UNIQUE,
        precio REAL NOT NULL
      )
    ''');

    // Tabla de Pasajes del día
    await db.execute('''
      CREATE TABLE pasajes_dia (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        destino_id INTEGER,
        nombre_destino TEXT,
        monto REAL,
        fecha TEXT,
        FOREIGN KEY (destino_id) REFERENCES destinos (id)
      )
    ''');

    await db.execute('''
  CREATE TABLE historial (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    fecha TEXT,
    total_dia REAL,
    cantidad_viajes INTEGER,
    desglose TEXT
  )
''');
  }

  // LÓGICA PARA DESTINOS
  Future<int> insertarDestino(Map<String, dynamic> row) async {
    Database db = await instance.database;
    // Usamos 'conflictAlgorithm' para manejar duplicados automáticamente o lanzar error
    return await db.insert('destinos', row, conflictAlgorithm: ConflictAlgorithm.abort);
  }

  Future<List<Map<String, dynamic>>> obtenerDestinos() async {
    Database db = await instance.database;
    return await db.query('destinos', orderBy: 'nombre ASC');
  }

  Future<int> eliminarDestino(int id) async {
    Database db = await instance.database;
    return await db.delete('destinos', where: 'id = ?', whereArgs: [id]);
  }

  // Registrar un viaje en el contador del día
Future<int> registrarViaje(Map<String, dynamic> viaje) async {
  Database db = await instance.database;
  return await db.insert('pasajes_dia', viaje);
}

// Obtener la suma total del día actual
Future<double> obtenerTotalDia() async {
  Database db = await instance.database;
  var res = await db.rawQuery("SELECT SUM(monto) as total FROM pasajes_dia");
  return (res.first['total'] as num?)?.toDouble() ?? 0.0;
}
Future<List<Map<String, dynamic>>> obtenerPasajesDelDia() async {
  Database db = await instance.database;
  return await db.query('pasajes_dia', orderBy: 'id DESC');
}

Future<void> cerrarDia(double totalFinal, int numViajes, String desglose) async {
  Database db = await instance.database;
  
  await db.insert('historial', {
    // Asegúrate de que estos nombres a la izquierda 
    // sean IGUALES a como los pusiste en el CREATE TABLE
    'fecha': DateTime.now().toIso8601String().split('T')[0],
    'total_dia': totalFinal,       // Cambié 'total' por 'total_dia'
    'cantidad_viajes': numViajes, // Cambié 'servicios' por 'cantidad_viajes'
    'desglose': desglose,
  });

  // Limpiar la tabla del día
  await db.delete('pasajes_dia');
}

Future<List<Map<String, dynamic>>> obtenerHistorial({String? desde, String? hasta}) async {
  Database db = await instance.database;
  String where = "";
  if (desde != null && hasta != null) {
    where = "WHERE fecha BETWEEN '$desde' AND '$hasta'";
  }
  return await db.rawQuery("SELECT * FROM historial $where ORDER BY fecha DESC");
}

Future _onUpgrade(Database db, int oldVersion, int newVersion) async {
  if (oldVersion < 2) {
    await db.execute('''
      CREATE TABLE historial (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        total_dia REAL,
        fecha TEXT,
        cantidad_viajes INTEGER
      )
    ''');
  }
}

// En lib/core/database/database_helper.dart
Future<int> actualizarDestino(Map<String, dynamic> row) async {
  Database db = await instance.database;
  return await db.update('destinos', row, where: 'id = ?', whereArgs: [row['id']]);
}

Future<int> eliminarPasajeDelDia(int id) async {
  Database db = await instance.database;
  return await db.delete('pasajes_dia', where: 'id = ?', whereArgs: [id]);
}
Future<void> exportarYEnviarRespaldo() async {
  try {
    // 1. Obtener la base de datos primero para asegurar que el motor de SQL está vivo
    Database db = await instance.database;

    String fechaHoy = DateTime.now().toIso8601String().split('T')[0];
    
    // 2. Extraer datos (Hacemos esto antes de pedir la ruta para evitar esperas en el canal)
    List<Map<String, dynamic>> destinos = await db.query('destinos');
    List<Map<String, dynamic>> historial = await db.query('historial');

    List<List<dynamic>> rows = [];
    rows.add(["---TABLA_DESTINOS---"]);
    rows.add(["id", "nombre", "precio"]);
    for (var r in destinos) {
      rows.add([r['id'], r['nombre'], r['precio']]);
    }

    rows.add(["---TABLA_HISTORIAL---"]);
    rows.add(["id", "fecha", "total_dia", "cantidad_viajes", "desglose"]);
    for (var r in historial) {
      rows.add([r['id'], r['fecha'], r['total_dia'], r['cantidad_viajes'], r['desglose']]);
    }

    String csvData = const ListToCsvConverter().convert(rows);

    // 3. Obtener el directorio (Aquí es donde daba el error del canal)
    final Directory directory = await getTemporaryDirectory();
    final File file = File('${directory.path}/respaldo_taxi_$fechaHoy.csv');
    await file.writeAsString(csvData);

    // 4. Enviar
    await SharePlus.instance.share(
      ShareParams(
      files: [XFile(file.path)],
      subject: 'RESPALDO BASE DE DATOS - TARIFA TAXI',
      text: 'Respaldo generado el ${DateTime.now().toString()}',
      )
    );
  } catch (e) {
    debugPrint("Error al respaldar: $e");
  }
}
Future<void> restaurarDesdeCSV(File file) async {
  try {
    final input = file.openRead();
    final fields = await input
        .transform(utf8.decoder)
        .transform(const CsvToListConverter())
        .toList();

    Database db = await instance.database;
    bool enDestinos = false;
    bool enHistorial = false;

    // Usamos una transacción para que, si algo falla, no se borre nada
    await db.transaction((txn) async {
      for (var row in fields) {
        if (row.isEmpty) continue;

        // Detectar en qué sección del archivo estamos
        if (row[0].toString().contains("---TABLA_DESTINOS---")) {
          enDestinos = true;
          enHistorial = false;
          await txn.delete('destinos'); // Limpia para restaurar fresco
          continue;
        }
        if (row[0].toString().contains("---TABLA_HISTORIAL---")) {
          enDestinos = false;
          enHistorial = true;
          await txn.delete('historial'); // Limpia para restaurar fresco
          continue;
        }

        // Saltar cabeceras o filas inválidas
        if (row[0] == "id" || row[0].toString().startsWith("---")) continue;

        if (enDestinos && row.length >= 3) {
          await txn.insert('destinos', {
            'id': row[0],
            'nombre': row[1],
            'precio': row[2],
          });
        } else if (enHistorial && row.length >= 5) {
          await txn.insert('historial', {
            'id': row[0],
            'fecha': row[1],
            'total_dia': row[2],
            'cantidad_viajes': row[3],
            'desglose': row[4],
          });
        }
      }
    });
  } catch (e) {
    throw Exception("Error al procesar el archivo: $e");
  }
}
Future<void> borrarBaseDeDatosCompleta() async {
  try {
    Database db = await instance.database;
    await db.transaction((txn) async {
      await txn.delete('destinos');
      await txn.delete('historial');
      await txn.delete('pasajes_dia'); // También limpiamos los viajes actuales si existen
    });
  } catch (e) {
    throw Exception("Error al borrar la base de datos: $e");
  }
}
}