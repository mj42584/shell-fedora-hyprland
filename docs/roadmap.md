# Vers la version 1.0

La 1.0 : on utilise le shell tous les jours sans ouvrir les paramètres de GNOME ni un terminal, et il ne lâche pas.
Le shell reste « omakase » : on ne cherche pas à égaler Noctalia ou DMS fonction par fonction.
Point de départ : comparaison du 27 déc. 2026 avec Noctalia 5.8.0, DMS 2.3 bêta et les grands systèmes.

## 0.2 : solide
- [x] Relance automatique du shell après un plantage (`outils/gardien.sh`, et non un service systemd : les applis ouvertes par le shell gardent leur environnement et lui survivent)
- [x] Verrouillage de secours quand le shell est mort (`swaylock`, lancé par `outils/gardien.sh`)
- [x] Alerte de batterie à 20 %
- [x] Shell en anglais (PR 77)

## 0.3 : les vrais trous
- [ ] Bluetooth complet : recherche, appairage, oubli
- [ ] Zone de notification (tray), dans la pastille ouverte, jamais à côté de l'heure
- [ ] Son : choix du micro, volume par appli

## 0.4 : le quotidien
- [ ] Notifications : historique, regroupement par appli
- [ ] Éclairage nocturne : horaire et température
- [ ] VPN dans le panneau
- [ ] OSD manquants : micro, Verr. Maj, disposition du clavier, profil d'énergie

## 0.5 : l'harmonie
- [ ] Couleurs du shell dans les applis GTK et Qt
- [ ] Thème clair ou sombre selon l'heure
- [ ] Événements de l'agenda dans le calendrier

## 1.0
Aucune nouveauté : des corrections, `docs/tests.md` passé en entier, l'installation essayée sur une Fedora neuve.

## À trier
Proposés, pas encore retenus.

Avant la 1.0 ?
- Clé USB branchée : notification avec Ouvrir et Éjecter
- Ne pas déranger programmé (1 h, jusqu'à demain, la nuit) et automatique pendant un partage d'écran
- Accessibilité : réduire les animations, agrandir le texte, loupe
- Premier lancement : langue, thème, fond, gestes de la pastille
- Pages Bluetooth, Son et Énergie du shell, à la place de celles de GNOME
- Script de désinstallation

Après ?
- Activités en direct dans la pastille : minuteur, téléchargement, enregistrement
- Minuteur depuis le lanceur
- Progression et nombre de non lus sur les icônes du dock
- Téléphone par KDE Connect
- Aperçu rapide d'un fichier du lanceur (Espace)
- Fuseaux horaires sous le calendrier
- Réglage des écrans, empreinte digitale, annotation des captures, météo, moniteur système

## Non
Pare-feu, imprimantes, comptes, mises à jour du système, temps d'écran, bloc-notes, paroles, fond vidéo : d'autres applis le font déjà.
Et, déjà décidé : barre complète, widgets de bureau, extensions externes, autres compositeurs.
