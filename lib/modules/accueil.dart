import 'dart:io';
import 'package:flutter/material.dart';
import '../coeur/base.dart';
import '../main.dart';
import 'auth.dart';
import 'classes.dart';
import 'eleves.dart';

class Accueil extends StatefulWidget {
  final String nom, role;
  const Accueil({super.key, required this.nom, required this.role});
  @override
  State<Accueil> createState() => _AccueilState();
}

class _AccueilState extends State<Accueil> {
  Map<String, Object?> ecole = {};
  int eleves = 0, classes = 0;
  bool get peutModifier => widget.role == 'Directeur' || widget.role == 'Secrétaire';

  @override
  void initState() {
    super.initState();
    charger();
  }

  Future<void> charger() async {
    final e = await db.query('ecole');
    final a = await db.query('eleves', where: 'archive = 0');
    final c = await db.query('classes');
    if (mounted) setState(() { ecole = e.first; eleves = a.length; classes = c.length; });
  }

  Future<void> ouvrir(Widget page) async {
    Navigator.pop(context);
    await Navigator.push(context, MaterialPageRoute(builder: (_) => page));
    await charger();
  }

  Future<void> changerLogo() async {
    final f = await choisirImage();
    if (f == null) return;
    await db.update('ecole', {'logo': f});
    await charger();
  }

  Future<void> ajouterCompte() async {
    Navigator.pop(context);
    final n = TextEditingController(), c = TextEditingController();
    var role = 'Secrétaire';
    final ok = await showDialog<bool>(context: context, builder: (d) => AlertDialog(
          title: const Text('Nouveau compte'),
          content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
            champ(n, 'Nom d’utilisateur'),
            champ(c, 'Code (4 minimum)', secret: true),
            DropdownButtonFormField<String>(initialValue: role,
                items: ['Secrétaire', 'Comptable', 'Enseignant']
                    .map((r) => DropdownMenuItem(value: r, child: Text(r))).toList(),
                onChanged: (v) => role = v!),
          ])),
          actions: [TextButton(onPressed: () => Navigator.pop(d, true), child: const Text('Créer'))],
        ));
    if (ok != true || n.text.trim().isEmpty || c.text.length < 4) return;
    try {
      await creerCompte(n.text.trim(), c.text, role);
      if (mounted) message(context, 'Compte créé.');
    } catch (_) {
      if (mounted) message(context, 'Ce nom existe déjà.');
    }
  }

  Widget carte(String titre, int n, IconData i) => Card(child: ListTile(
      leading: Icon(i, color: olive, size: 36), title: Text(titre),
      trailing: Text('$n', style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: marine))));

  Widget menu(String titre, IconData i, VoidCallback action) =>
      ListTile(leading: Icon(i), title: Text(titre), onTap: action);

  @override
  Widget build(BuildContext context) {
    final logo = ecole['logo'] as String?;
    return Scaffold(
      appBar: AppBar(title: Text('${ecole['nom'] ?? ''}')),
      drawer: Drawer(child: ListView(children: [
        DrawerHeader(child: Image.asset('assets/logo.png')),
        menu('Élèves', Icons.people, () => ouvrir(Eleves(peutModifier: peutModifier))),
        menu('Classes', Icons.class_, () => ouvrir(Classes(peutModifier: peutModifier))),
        if (widget.role == 'Directeur') menu('Ajouter un compte', Icons.person_add, ajouterCompte),
        menu('Se déconnecter', Icons.logout, () => Navigator.pushReplacement(
            context, MaterialPageRoute(builder: (_) => const Connexion()))),
      ])),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Center(child: logo == null ? Image.asset('assets/logo.png', height: 140) : Image.file(File(logo), height: 140)),
        if (widget.role == 'Directeur')
          TextButton(onPressed: changerLogo, child: const Text('Changer le logo de l’établissement')),
        Text('Bienvenue ${widget.nom} (${widget.role})', textAlign: TextAlign.center),
        carte('Élèves', eleves, Icons.people),
        carte('Classes', classes, Icons.class_),
      ]),
    );
  }
}
