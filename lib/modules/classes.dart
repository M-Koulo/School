import 'package:flutter/material.dart';
import '../coeur/base.dart';
import '../main.dart';

const niveaux = {
  'CI': 'Primaire', 'CP': 'Primaire', 'CE1': 'Primaire', 'CE2': 'Primaire', 'CM1': 'Primaire', 'CM2': 'Primaire',
  '6e': 'Collège', '5e': 'Collège', '4e': 'Collège', '3e': 'Collège',
  '2nde': 'Lycée', '1ère': 'Lycée', 'Terminale': 'Lycée',
};

class Classes extends StatefulWidget {
  final bool peutModifier;
  const Classes({super.key, required this.peutModifier});
  @override
  State<Classes> createState() => _ClassesState();
}

class _ClassesState extends State<Classes> {
  List<Map<String, Object?>> liste = [];

  @override
  void initState() {
    super.initState();
    charger();
  }

  Future<void> charger() async {
    final r = await db.query('classes', orderBy: 'id');
    if (mounted) setState(() => liste = r);
  }

  Future<void> editer([Map<String, Object?>? x]) async {
    final nom = TextEditingController(text: x?['nom'] as String?);
    var niveau = (x?['niveau'] as String?) ?? 'CI';
    final ok = await showDialog<bool>(context: context, builder: (d) => AlertDialog(
          title: const Text('Classe'),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            champ(nom, 'Nom (ex. CM2 A)'),
            DropdownButtonFormField<String>(initialValue: niveau,
                items: niveaux.entries.map((e) =>
                    DropdownMenuItem(value: e.key, child: Text('${e.key} (${e.value})'))).toList(),
                onChanged: (v) => niveau = v!),
          ]),
          actions: [TextButton(onPressed: () => Navigator.pop(d, true), child: const Text('Enregistrer'))],
        ));
    if (ok != true || nom.text.trim().isEmpty) return;
    final v = {'nom': nom.text.trim(), 'niveau': niveau};
    try {
      x == null ? await db.insert('classes', v) : await db.update('classes', v, where: 'id = ?', whereArgs: [x['id']]);
    } catch (_) {
      if (mounted) message(context, 'Cette classe existe déjà.');
    }
    await charger();
  }

  Future<void> supprimer(Object? id) async {
    try {
      await db.delete('classes', where: 'id = ?', whereArgs: [id]);
    } catch (_) {
      if (mounted) message(context, 'Impossible : des élèves sont liés à cette classe.');
    }
    await charger();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Classes')),
        floatingActionButton: widget.peutModifier
            ? FloatingActionButton(onPressed: editer, child: const Icon(Icons.add)) : null,
        body: ListView(children: [
          for (final x in liste)
            ListTile(title: Text('${x['nom']}'), subtitle: Text('${x['niveau']}'),
                onTap: widget.peutModifier ? () => editer(x) : null,
                trailing: widget.peutModifier
                    ? IconButton(icon: const Icon(Icons.delete), onPressed: () => supprimer(x['id'])) : null),
        ]),
      );
}
