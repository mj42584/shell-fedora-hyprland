# Traduire le shell

Une langue = un fichier dans ce dossier, nommé par son code : `de.json`, `es.json`, `pt_BR.json`.
Le français n'a pas de fichier : ses textes sont dans le code et servent de clés.

## Ajouter une langue

1. Depuis le dossier du shell : `python3 outils/traduire.py de`. Le fichier `traductions/de.json` est créé avec tous les textes, à remplir :

   ```json
   "Fermer": "Schließen",
   "Il reste %1 %. Branche le chargeur.": "Noch %1 %. Schließe das Ladegerät an."
   ```

2. Dans les paramètres du shell, page **Langue**, choisir la langue. À chaque enregistrement du fichier, le shell montre le résultat.
3. Proposer le fichier dans une pull request.

Un texte laissé vide s'affiche en anglais : on peut traduire petit à petit, dans n'importe quel ordre.

## À savoir

- `%1`, `%2`… sont remplacés par une valeur (un nom, un nombre). Il faut les garder, mais leur ordre est libre.
- `d MMMM`, `dddd d MMMM`… sont des formats de date : `d` le jour, `ddd` / `dddd` le nom du jour, `MMM` / `MMMM` le mois, `yyyy` l'année.
  Les noms des jours et des mois sont déjà traduits ; il n'y a que l'ordre et la ponctuation à adapter (`d. MMMM`, `MMMM d`).
- `python3 outils/traduire.py --test` vérifie tous les fichiers.
- Après une mise à jour du shell, relancer `python3 outils/traduire.py de` ajoute les nouveaux textes et garde ce qui est traduit.

## Dans le code

Un texte affiché s'écrit `Langue.tr("Texte en français")`, ou `Langue.tr("Il reste %1 min", n)` avec une valeur. Jamais de morceaux de phrase collés avec `+`.
Puis `python3 outils/traduire.py en` et remplir l'anglais : les tests le réclament.
