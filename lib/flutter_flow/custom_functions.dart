import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:timeago/timeago.dart' as timeago;
import 'lat_lng.dart';
import 'place.dart';
import 'uploaded_file.dart';
import '/backend/backend.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '/backend/schema/structs/index.dart';
import '/backend/schema/enums/enums.dart';
import '/backend/supabase/supabase.dart';
import '/backend/sqlite/sqlite_manager.dart';
import '/auth/supabase_auth/auth_util.dart';

List<CartItemStruct>? actualizarListaItems(
  List<CartItemStruct>? listaActual,
  CartItemStruct? itemModificado,
  double? nuevaCantidad,
) {
// 1. Manejo de seguridad: Si la lista es nula, iniciamos una vacía.
  List<CartItemStruct> listaNueva = listaActual?.toList() ?? [];

  if (itemModificado == null) {
    return listaNueva;
  }

  double cantidadFinal = math.max(0, nuevaCantidad ?? 0);

  // 2. Buscamos por ID (que ahora debería ser un String o Integer de Supabase/SQLite)
  int index = listaNueva.indexWhere((item) => item.id == itemModificado.id);

  if (cantidadFinal <= 0) {
    if (index != -1) {
      listaNueva.removeAt(index);
    }
  } else {
    // Calculamos el nuevo subtotal
    double nuevoSubtotal = cantidadFinal * (itemModificado.precioUnitario);

    // 3. Creamos el objeto actualizado.
    // He quitado o comentado 'productoRef' para que coincida con tu nuevo Struct.
    // Si lo cambiaste a 'productoId', asegúrate de usar ese nombre aquí.
    CartItemStruct itemActualizado = CartItemStruct(
      id: itemModificado.id,
      nombre: itemModificado.nombre,
      precioUnitario: itemModificado.precioUnitario,
      cantidad: cantidadFinal,
      subtotal: nuevoSubtotal,
      // Si cambiaste el nombre en el Data Type, úsalo aquí:
      // productoId: itemModificado.productoId,
    );

    if (index != -1) {
      listaNueva[index] = itemActualizado;
    } else {
      listaNueva.add(itemActualizado);
    }
  }

  return listaNueva;
}

List<CartItemStruct>? agregarItemsAlCarritoGlobal(
  List<CartItemStruct> listaGlobalActual,
  List<CartItemStruct> listaNuevosItems,
) {
  // 1. Preparamos la lista base (manejo de nulos por seguridad)
  // Nota: Eliminamos el '?' innecesario si la firma asegura que no es nula
  List<CartItemStruct> listaFinal = List.from(listaGlobalActual);

  // 2. Si no hay nuevos items, devolvemos la lista actual
  if (listaNuevosItems.isEmpty) {
    return listaFinal;
  }

  // 3. Recorremos los nuevos items
  for (var nuevoItem in listaNuevosItems) {
    int index = listaFinal.indexWhere((item) => item.id == nuevoItem.id);

    if (index != -1) {
      // --- CASO A: EL ITEM YA EXISTE (SUMAR CANTIDADES) ---
      final itemExistente = listaFinal[index];

      double cantidadSumada = math.max(
        0,
        itemExistente.cantidad + nuevoItem.cantidad,
      );

      double nuevoSubtotal = cantidadSumada * itemExistente.precioUnitario;

      listaFinal[index] = CartItemStruct(
        id: itemExistente.id,
        nombre: itemExistente.nombre,
        precioUnitario: itemExistente.precioUnitario,
        cantidad: cantidadSumada, // 👈 double
        subtotal: nuevoSubtotal,
      );
    } else {
      // --- CASO B: ITEM NUEVO ---
      listaFinal.add(nuevoItem);
    }
  }

  return listaFinal;
}

/// Esta calcula solo lo que está en AppState (Tu "Total").
double calcularTotalSoloGlobal(List<CartItemStruct>? listaGlobal) {
  if (listaGlobal == null || listaGlobal.isEmpty) {
    return 0.0;
  }

  // 1. Sumamos los subtotales
  double total = listaGlobal.fold(0.0, (sum, item) => sum + item.subtotal);

  // 2. Redondeamos a 2 decimales para evitar el error de precisión
  // Usamos double.parse y toStringAsFixed para asegurar que el resultado sea un double limpio
  return double.parse(total.toStringAsFixed(2));
}

/// Esta calcula la suma de AppState + PageState (Tu "Subtotal").
double calcularSumaCombinada(
  List<CartItemStruct>? listaGlobal,
  List<CartItemStruct>? listaTemporal,
) {
  double sumaGlobal = 0.0;
  double sumaTemporal = 0.0;

  // 1. Sumar lo que ya tenías guardado (App State)
  if (listaGlobal != null) {
    for (var item in listaGlobal) {
      sumaGlobal += item.subtotal;
    }
  }

  // 2. Sumar lo que estás eligiendo ahora (Page State)
  if (listaTemporal != null) {
    for (var item in listaTemporal) {
      // Calculamos dinámicamente por seguridad (Cantidad * Precio)
      sumaTemporal += (item.cantidad * item.precioUnitario);
    }
  }

  // Retornar la suma de ambos mundos
  return sumaGlobal + sumaTemporal;
}

String? getOrderId() {
  DateTime now = DateTime.now();
  // Formato: AAAA MM DD HH MM SS
  // Ejemplo resultado: 20240520143055 (Pedido del 20/05/2024 a las 14:30:55)
  String id =
      "${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}${now.hour.toString().padLeft(2, '0')}${now.minute.toString().padLeft(2, '0')}${now.second.toString().padLeft(2, '0')}";
  return id;
}

List<String> getUniquePriceLists(List<MclientesRow>? clientes) {
// 1. Si la lista es nula o vacía, devolvemos lista vacía para evitar errores
  if (clientes == null || clientes.isEmpty) {
    return [];
  }

  // 2. Mapeamos, filtramos nulos y convertimos a Set para eliminar duplicados
  final uniqueLists = clientes
      .map((e) => e.listaprec) // Extraemos el campo
      .where(
          (e) => e != null && e.trim().isNotEmpty) // Filtramos nulos o vacíos
      .map((e) => e!) // Aseguramos que es String no nulo
      .toSet() // El Set elimina automáticamente los duplicados
      .toList(); // Convertimos de nuevo a lista

  return uniqueLists;
}

double getCoordinate(
  LatLng? location,
  bool isLatitude,
) {
  // Verificamos si la ubicación es nula para evitar errores
  if (location == null) {
    return 0.0;
  }
  // Retornamos latitud o longitud según el booleano
  return isLatitude ? location.latitude : location.longitude;
}
