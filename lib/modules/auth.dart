import 'package:flutter/material.dart';
import '../coeur/base.dart';
import '../main.dart';
import 'accueil.dart';

class Connexion extends StatefulWidget {
  const Connexion({super.key});
  @override
  State<Connexion> createState() => _ConnexionState();
}

class _ConnexionState extends State<Connexion> {
  final ecole = TextEditingController(), nom = TextEditingController(), code = TextEditingController();
  bool? premier;

  @override
  void initState() {
    super.initState();
    db.query('comptes').then((r) => setState(() => premier = r.isEmpty));
  }

  Future<void> valider() async {
    final n = nom.text.trim();
    if (n.isEmpty || code.text.length < 4 || (premier! && ecole.text.trim().isEmpty)) {
      return message(context, 'Remplissez tout. Code : 4 caractères minimum.');
    }
    if (premier!) {
      await db.insert('ecole', {'id': 1, 'nom': ecole.text.trim()});
      await creerCompte(n, code.text, 'Directeur');
    }
    final role = await verifier(n, code.text);
    if (!mounted) return;
    if (role == null) return message(context, 'Nom ou code incorrect.');
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => Accueil(nom: n, role: role)));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: premier == null
            ? const Center(child: CircularProgressIndicator())
            : Center(child: SingleChildScrollView(padding: const EdgeInsets.all(24), child: Column(children: [
                Image.asset('assets/logo.png', height: 180),
                const Text('MKOULO SCHOOL', style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: marine)),
                const SizedBox(height: 20),
                if (premier!) champ(ecole, 'Nom de l’établissement'),
                champ(nom, 'Nom d’utilisateur'),
                champ(code, 'Code secret', secret: true),
                FilledButton(onPressed: valider, child: Text(premier! ? 'Créer l’école' : 'Se connecter')),
              ]))),
      );
}
