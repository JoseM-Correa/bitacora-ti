import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'firebase_options.dart'; // lo genera "flutterfire configure"

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const BitacoraApp());
}

class BitacoraApp extends StatelessWidget {
  const BitacoraApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Bitácora de Soporte TI',
        theme: ThemeData(
            colorSchemeSeed: const Color(0xFF1F4E79), useMaterial3: true),
        home: const ListaActividades(),
      );
}

// Colección de Firestore donde se guardan las actividades
final actividades = FirebaseFirestore.instance.collection('actividades');

const estados = ['Pendiente', 'En proceso', 'Resuelta', 'Escalada'];

class ListaActividades extends StatelessWidget {
  const ListaActividades({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Bitácora de Soporte TI')),
      // READ: lee las actividades y se actualiza en tiempo real
      body: StreamBuilder<QuerySnapshot>(
        stream: actividades.orderBy('fecha', descending: true).snapshots(),
        builder: (context, snap) {
          if (snap.hasError) {
            return const Center(child: Text('Error al cargar los datos'));
          }
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final docs = snap.data!.docs;
          if (docs.isEmpty) {
            return const Center(child: Text('Aún no hay actividades'));
          }
          return ListView(
            children: docs.map((d) {
              final a = d.data() as Map<String, dynamic>;
              return ListTile(
                title: Text(a['descripcion'] ?? ''),
                subtitle: Text('${a['solicitante']} · ${a['estado']}'),
                onTap: () => formulario(context, doc: d), // UPDATE
                trailing: IconButton(
                  icon: const Icon(Icons.delete),
                  tooltip: 'Eliminar',
                  onPressed: () => d.reference.delete(), // DELETE
                ),
              );
            }).toList(),
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => formulario(context), // CREATE
        tooltip: 'Nueva actividad',
        child: const Icon(Icons.add),
      ),
    );
  }
}

// Formulario para crear (doc == null) o editar una actividad
void formulario(BuildContext context, {QueryDocumentSnapshot? doc}) {
  final datos = doc?.data() as Map<String, dynamic>?;
  final desc = TextEditingController(text: datos?['descripcion']);
  final solic = TextEditingController(text: datos?['solicitante']);
  String estado = datos?['estado'] ?? estados.first;

  showDialog(
    context: context,
    builder: (_) => StatefulBuilder(
      builder: (context, setState) => AlertDialog(
        title: Text(doc == null ? 'Nueva actividad' : 'Editar actividad'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
                controller: solic,
                decoration: const InputDecoration(labelText: 'Solicitante')),
            TextField(
                controller: desc,
                decoration: const InputDecoration(labelText: 'Descripción')),
            DropdownButton<String>(
              value: estado,
              isExpanded: true,
              items: estados
                  .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                  .toList(),
              onChanged: (v) => setState(() => estado = v!),
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancelar')),
          FilledButton(
            onPressed: () {
              // Validación básica: no guardar campos vacíos
              if (desc.text.trim().isEmpty || solic.text.trim().isEmpty) return;
              final nuevo = {
                'descripcion': desc.text.trim(),
                'solicitante': solic.text.trim(),
                'estado': estado,
              };
              if (doc == null) {
                actividades
                    .add({...nuevo, 'fecha': FieldValue.serverTimestamp()});
              } else {
                doc.reference.update(nuevo);
              }
              Navigator.pop(context);
            },
            child: const Text('Guardar'),
          ),
        ],
      ),
    ),
  );
}