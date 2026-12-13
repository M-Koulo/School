import 'package:flutter/material.dart';
import 'coeur/base.dart';
import 'modules/auth.dart';

const marine = Color(0xFF0B1F3A), olive = Color(0xFF708238);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ouvrirBase();
  runApp(MaterialApp(
    title: 'MKOULO SCHOOL',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      colorScheme: ColorScheme.fromSeed(seedColor: marine, primary: marine),
      scaffoldBackgroundColor: const Color(0xFFF2F4F7),
      appBarTheme: const AppBarTheme(backgroundColor: marine, foregroundColor: Colors.white),
      filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(
          backgroundColor: olive, minimumSize: const Size.fromHeight(50))),
      inputDecorationTheme: const InputDecorationTheme(border: OutlineInputBorder()),
    ),
    home: const Connexion(),
  ));
}

void message(BuildContext c, String t) =>
    ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(t)));

Widget champ(TextEditingController c, String label, {bool secret = false, TextInputType? clavier}) =>
    Padding(padding: const EdgeInsets.only(bottom: 12), child: TextField(controller: c,
        obscureText: secret, keyboardType: clavier, decoration: InputDecoration(labelText: label)));
