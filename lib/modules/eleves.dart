import 'dart:io';
import 'package:flutter/material.dart';
import '../coeur/base.dart';
import '../main.dart';

const champsEleve = {'nom': 'Nom', 'prenom': 'Prénom', 'naissance': 'Date de naissance (JJ/MM/AAAA)',
  'lieu': 'Lieu de naissance', 'parent': 'Nom du parent', 'telephone': 'Téléphone du parent', 'adresse': 'Adresse'};

class Eleves extends StatefulWidget {
  final bool peutModifier;
  const Eleves({super.key, required this.peutModifier});
  @override
  State<Eleves> createState() => _ElevesState();
}

class _ElevesState extends State<Eleves> {
  List<Map<String, Object?>> liste = [];
  String filtre = '';
  bool archives = false;

  @override
  void initState() {
    super.initState();
    charger();
  }

  Future<void> charger() async {
    final r = await db.rawQuery('SELECT e.*, c.nom AS classe FROM eleves e '
        'LEFT JOIN classes c ON c.id = e.classe_id WHERE archive = ? ORDER BY e.nom, e.prenom', [archives ? 1 : 0]);
    if (mounted) setState(() => liste = r);
  }

  Future<void> ouvrir([Map<String, Object?>? x]) async {
    final classes = await db.query('classes', orderBy: 'id');
    if (!mounted) return;
    if (classes.isEmpty) return message(context, 'Créez d’abord une classe.');
    await Navigator.push(context, MaterialPageRoute(
        builder: (_) => Fiche(eleve: x, classes: classes, peutModifier: widget.peutModifier)));
    await charger();
  }

  @override
  Widget build(BuildContext context) {
    final vus = liste.where((x) => '${x['nom']} ${x['prenom']} ${x['matricule']} ${x['classe']}'
        .toLowerCase().contains(filtre.toLowerCase())).toList();
    return Scaffold(
      appBar: AppBar(title: Text(archives ? 'Élèves archivés' : 'Élèves'), actions: [
        IconButton(icon: const Icon(Icons.archive), onPressed: () { archives = !archives; charger(); }),
      ]),
      floatingActionButton: widget.peutModifier
          ? FloatingActionButton(onPressed: ouvrir, child: const Icon(Icons.person_add)) : null,
      body: Column(children: [
        Padding(padding: const EdgeInsets.all(12), child: TextField(
            decoration: const InputDecoration(labelText: 'Rechercher', prefixIcon: Icon(Icons.search)),
            onChanged: (v) => setState(() => filtre = v))),
        Expanded(child: ListView.builder(itemCount: vus.length, itemBuilder: (_, i) {
          final x = vus[i];
          final photo = x['photo'] as String?;
          return ListTile(
              leading: CircleAvatar(backgroundImage: photo == null ? null : FileImage(File(photo)),
                  child: photo == null ? const Icon(Icons.person) : null),
              title: Text('${x['nom']} ${x['prenom']}'),
              subtitle: Text('${x['matricule']} • ${x['classe']}'),
              onTap: () => ouvrir(x));
        })),
      ]),
    );
  }
}

class Fiche extends StatefulWidget {
  final Map<String, Object?>? eleve;
  final List<Map<String, Object?>> classes;
  final bool peutModifier;
  const Fiche({super.key, this.eleve, required this.classes, required this.peutModifier});
  @override
  State<Fiche> createState() => _FicheState();
}

class _FicheState extends State<Fiche> {
  late final saisies = {for (final k in champsEleve.keys)
    k: TextEditingController(text: widget.eleve?[k] as String?)};
  late String? photo = widget.eleve?['photo'] as String?;
  late int classe = (widget.eleve?['classe_id'] ?? widget.classes.first['id']) as int;

  Future<void> enregistrer() async {
    if (saisies['nom']!.text.trim().isEmpty || saisies['prenom']!.text.trim().isEmpty) {
      return message(context, 'Le nom et le prénom sont obligatoires.');
    }
    final v = <String, Object?>{for (final e in saisies.entries) e.key: e.value.text.trim(),
      'photo': photo, 'classe_id': classe};
    if (widget.eleve == null) {
      await db.transaction((t) async {
        final id = await t.insert('eleves', v);
        await t.update('eleves', {'matricule': 'MS-${DateTime.now().year}-${'$id'.padLeft(4, '0')}'},
            where: 'id = ?', whereArgs: [id]);
      });
    } else {
      await db.update('eleves', v, where: 'id = ?', whereArgs: [widget.eleve!['id']]);
    }
    if (mounted) Navigator.pop(context);
  }

  Future<void> archiver() async {
    await db.update('eleves', {'archive': widget.eleve!['archive'] == 1 ? 0 : 1},
        where: 'id = ?', whereArgs: [widget.eleve!['id']]);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text('${widget.eleve?['matricule'] ?? 'Nouvel élève'}')),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          Center(child: GestureDetector(
              onTap: !widget.peutModifier ? null : () async {
                final f = await choisirImage();
                if (f != null && mounted) setState(() => photo = f);
              },
              child: CircleAvatar(radius: 55, backgroundImage: photo == null ? null : FileImage(File(photo!)),
                  child: photo == null ? const Icon(Icons.add_a_photo) : null))),
          const SizedBox(height: 16),
          for (final e in champsEleve.entries) champ(saisies[e.key]!, e.value),
          DropdownButtonFormField<int>(initialValue: classe,
              decoration: const InputDecoration(labelText: 'Classe'),
              items: widget.classes.map((c) =>
                  DropdownMenuItem(value: c['id'] as int, child: Text('${c['nom']}'))).toList(),
              onChanged: (v) => classe = v!),
          const SizedBox(height: 16),
          if (widget.peutModifier) FilledButton(onPressed: enregistrer, child: const Text('Enregistrer')),
          if (widget.peutModifier && widget.eleve != null)
            TextButton(onPressed: archiver,
                child: Text(widget.eleve!['archive'] == 1 ? 'Restaurer le dossier' : 'Archiver le dossier')),
        ]),
      );
}
