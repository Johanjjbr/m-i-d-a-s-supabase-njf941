// Automatic FlutterFlow imports
import '/backend/backend.dart';
import '/backend/schema/structs/index.dart';
import '/backend/schema/enums/enums.dart';
import '/backend/supabase/supabase.dart';
import '/backend/sqlite/sqlite_manager.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import 'index.dart'; // Imports other custom actions
import '/flutter_flow/custom_functions.dart'; // Imports custom functions
import 'package:flutter/material.dart';
// Begin custom action code
// DO NOT REMOVE OR MODIFY THE CODE ABOVE!

Future<String> syncVisitasPorVendedor(int codVendedor) async {
  // 1. Validaciones iniciales
  if (codVendedor <= 0) {
    return 'Error: Código de vendedor no válido.';
  }

  int limit = 1000; // Traeremos de 1000 en 1000 para no saturar
  int offset = 0;
  bool hayMasDatos = true;
  int totalImportados = 0;

  try {
    final supabaseClient = Supabase.instance.client;
    final db = await SQLiteManager.instance.database;

    // 2. Limpieza inicial: Borramos SOLO las visitas locales (Full Refresh)
    // Si quieres borrar solo las de este vendedor usa: WHERE CODVENDEDOR = $codVendedor
    // Pero para una sync limpia, mejor borrar todo si la app es de un solo usuario.
    await db.execute('DELETE FROM mvisitas;');

    // 3. Bucle de descarga (Paginación)
    while (hayMasDatos) {
      final response = await supabaseClient
          .from('mvisitas') // Tabla real de Supabase
          .select('*')
          .eq('codvendedor', codVendedor) // FILTRO POR TU CÓDIGO
          .order('fecha',
              ascending: false) // Traer las más recientes primero por si acaso
          .range(offset, offset + limit - 1);

      // Verificamos si vino vacía la respuesta
      if (response == null || (response as List).isEmpty) {
        hayMasDatos = false;
        break;
      }

      final List<dynamic> data = response;
      final batch = db.batch();

      // 4. Preparar Inserción en Lote (Batch)
      for (var item in data) {
        // Mapeo seguro de datos (Null Safety)
        // Convertimos a String o double según corresponda para evitar errores de tipo

        batch.rawInsert(
          '''
          INSERT INTO mvisitas (
            VISITASID, 
            CODCLI, 
            FECHA, 
            HORA, 
            CODNOCPRA, 
            LATITUD, 
            LONGITUD, 
            OBSERVACIONES, 
            CODVENDEDOR, 
            FECULTACT, 
            ABM
          ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
          ''',
          [
            item['visitasid'].toString(), // VISITASID
            item['codcli'].toString(), // CODCLI
            item['fecha'].toString(), // FECHA (yyyy-mm-dd)
            item['hora'].toString(), // HORA
            (item['codnocpra'] ?? '')
                .toString(), // CODNOCPRA (Puede ser nulo en SB, pero required en SQLite)
            (item['latitud'] ?? 0.0), // LATITUD
            (item['longitud'] ?? 0.0), // LONGITUD
            (item['observaciones'] ?? '').toString(), // OBSERVACIONES
            item['codvendedor'], // CODVENDEDOR (Int)
            item['fecultact'].toString(), // FECULTACT
            (item['abm'] ?? 'S').toString() // ABM
          ],
        );
      }

      // Ejecutar el lote
      await batch.commit(noResult: true);

      totalImportados += data.length;

      // Calcular si necesitamos otra vuelta
      if (data.length < limit) {
        hayMasDatos = false;
      } else {
        offset += limit;
      }
    }

    return 'Sincronización completada: $totalImportados visitas descargadas.';
  } catch (e) {
    return 'Error al sincronizar visitas: $e';
  }
}
// Set your action name, define your arguments and return parameter,
// and then add the boilerplate code using the green button on the right!
