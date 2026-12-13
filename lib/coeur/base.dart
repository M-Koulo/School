import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:crypto/crypto.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

late Database db;

Future<void> ouvrirBase() async {
  db = await openDatabase(p.join(await getDatabasesPath(), 'mkoulo.db'), version: 1,
      onConfigure: (d) => d.execute('PRAGMA foreign_keys = ON'),
      onCreate: (d, v) async {
        await d.execute('CREATE TABLE ecole(id INTEGER PRIMARY KEY, nom TEXT, logo TEXT)');
        await d.execute('CREATE TABLE comptes(id INTEGER PRIMARY KEY, nom TEXT UNIQUE, role TEXT, sel TEXT, code TEXT)');
        await d.execute('CREATE TABLE classes(id INTEGER PRIMARY KEY, nom TEXT UNIQUE, niveau TEXT)');
        await d.execute('CREATE TABLE eleves(id INTEGER PRIMARY KEY AUTOINCREMENT, matricule TEXT UNIQUE, '
            'nom TEXT, prenom TEXT, naissance TEXT, lieu TEXT, parent TEXT, telephone TEXT, adresse TEXT, '
            'photo TEXT, classe_id INTEGER REFERENCES classes(id), archive INTEGER DEFAULT 0)');
      });
}

String _hacher(String sel, String code) => sha256.convert(utf8.encode('$sel:$code')).toString();

Future<void> creerCompte(String nom, String code, String role) async {
  final sel = List.generate(16, (_) => Random.secure().nextInt(256)).join('-');
  await db.insert('comptes', {'nom': nom, 'role': role, 'sel': sel, 'code': _hacher(sel, code)});
}

Future<String?> verifier(String nom, String code) async {
  final r = await db.query('comptes', where: 'nom = ?', whereArgs: [nom]);
  if (r.isEmpty || _hacher(r.first['sel'] as String, code) != r.first['code']) return null;
  return r.first['role'] as String;
}

/// Copie l'image choisie dans le dossier privé de l'application.
Future<String?> choisirImage() async {
  final x = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 800);
  if (x == null) return null;
  final dossier = await getApplicationDocumentsDirectory();
  final cible = p.join(dossier.path, '${DateTime.now().microsecondsSinceEpoch}${p.extension(x.path)}');
  await File(x.path).copy(cible);
  return cible;
}
