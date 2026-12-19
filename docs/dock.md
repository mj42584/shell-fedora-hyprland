# Dock : tour des fonctionnalités (19 déc. 2026)

Sources : Dash to Dock / Ubuntu Dock, dock de GNOME, dock de macOS (Tahoe/27), Plank, Latte Dock, gestionnaire de tâches de KDE Plasma, dock de COSMIC, nwg-dock-hyprland, Dash2Dock Animated.
Légende : ★ = recommandé pour le shell · ◇ = possible plus tard · ✗ = déconseillé (contraire aux principes du shell ou à Niri).
Contrainte Niri **et Hyprland** (vérifié le 19 déc., mj est sous Hyprland en layout `scrolling`) : **pas de vraie fenêtre réduite** (Niri n'a rien ; Hyprland seulement l'astuce d'un espace spécial, que le shell masque). Les fonctions basées sur la réduction s'adaptent en « aller à la fenêtre » ou sautent.
Liste des fenêtres : `ToplevelManager` de Quickshell (wlr-foreign-toplevel) marche sur les deux compositeurs (appli, titre, activer, fermer) ; l'espace de travail vient de `Hyprland.toplevels` ou de Niri.

## 1. Contenu du dock
- ★ Applis épinglées (favoris), dans un ordre choisi ; épingler / désépingler depuis le lanceur (demande de mj), le menu contextuel du dock ou en glissant.
- ★ Applis ouvertes non épinglées, après les épinglées, avec un séparateur (GNOME, macOS).
- ★ Bouton « Afficher les applications » tout au bout (GNOME) → grille d'applis (second temps).
- ◇ Section « applis récentes / suggérées » (macOS) : 3 dernières applis non épinglées.
- ◇ Corbeille (pleine / vide, clic = ouvrir, glisser un fichier dessus = jeter) (Dash to Dock, Plank, macOS).
- ◇ Volumes montés et clés USB, avec bouton Éjecter (Dash to Dock, macOS).
- ◇ Piles de dossiers (Téléchargements, etc.) qui s'ouvrent en éventail ou en grille (macOS « Stacks », Dash2Dock).
- ✗ Docklets / widgets (horloge, CPU, météo) (Plank, Dash2Dock) : déjà dans la barre, et « pas de widgets de bureau ».

## 2. Indicateurs sur les icônes
- ★ Point sous une appli ouverte ; plusieurs points (jusqu'à 3-4) pour plusieurs fenêtres (Dash to Dock) ; appli active mise en valeur (pilule à l'accent, comme les espaces de travail).
- ★ Rebond / pulsation quand une appli demande l'attention (urgence) ; couleur = accent (Urgent = accent).
- ★ Pastille de nombre (messages non lus) et barre de progression sur l'icône (téléchargement, copie) via l'API `com.canonical.Unity.LauncherEntry` (Dash to Dock, Latte, KDE, Firefox, Nautilus, Thunderbird…).
- ◇ Icône de son sur l'appli qui joue de l'audio ; clic = couper, molette = volume de l'appli (KDE, Latte). Pipewire déjà dans le shell.
- ◇ Animation de lancement (icône qui pulse jusqu'à l'ouverture de la fenêtre) (macOS « rebond », GNOME).

## 3. Clics et gestes
- ★ Clic sur une appli fermée : la lancer.
- ★ Clic sur une appli ouverte : aller à sa fenêtre (Niri : `focus-window`, même sur un autre espace) ; un second clic passe à la fenêtre suivante de l'appli (à la place de « minimiser », impossible sous Niri).
- ★ Clic du milieu : nouvelle fenêtre (Dash to Dock, GNOME). Ctrl+clic pareil.
- ★ Molette sur une icône : faire défiler les fenêtres de l'appli (Dash to Dock, Dash2Dock).
- ★ Glisser pour réordonner les épinglées ; glisser hors du dock pour désépingler (macOS « pouf »).
- ◇ Glisser un fichier sur une icône : l'ouvrir avec cette appli (macOS, Plank).
- ◇ Maj+clic du milieu : quitter l'appli (Dash to Dock).
- ✗ Molette sur le dock vide = changer d'espace (Dash to Dock) : doublon de Niri.

## 4. Menu contextuel (clic droit)
- ★ Liste des fenêtres ouvertes (titre), clic = y aller.
- ★ Actions de l'appli du `.desktop` (« Nouvelle fenêtre privée », « Nouveau message »…) (GNOME, KDE « jump lists »).
- ★ Épingler au dock / Retirer du dock.
- ★ Nouvelle fenêtre, Quitter (toutes les fenêtres), Infos de l'appli (paramètres).
- ◇ Documents récents de l'appli (macOS, KDE) via `recently-used.xbel`.
- ◇ Déplacer vers l'espace de travail N / vers l'écran X ; plein écran ; flottante (nwg-dock : flottante, plein écran).
- ◇ Ouvrir au démarrage de la session (macOS « Ouvrir à la connexion »).
- ◇ Si un lecteur MPRIS : précédent / lecture / suivant dans le menu (KDE).

## 5. Aperçus
- ◇ Aperçu des fenêtres au survol ou au clic d'une appli multi-fenêtres (Dash to Dock, KDE, Latte). Le shell est « tout au clic » : plutôt au clic sur une appli à plusieurs fenêtres. Niri ne fournit pas de miniatures : capture via `ScreencopyView` de Quickshell.
- ◇ « Afficher toutes les fenêtres » de l'appli (macOS App Exposé) → la vue d'ensemble de Niri suffit.

## 6. Affichage et masquage
- ★ Masquage intelligent (« intellihide », Dash to Dock, Plank) : visible tant qu'aucune fenêtre ne le recouvre, sinon caché ; revient quand la souris touche le bord bas.
- ★ Caché en plein écran (comme la barre), revient au bord bas.
- ◇ Masquage automatique pur (macOS) avec délai réglable ; raccourci pour l'afficher/cacher (macOS Opt+Cmd+D, nwg-dock signaux).
- ◇ Réservé (zone exclusive, les fenêtres ne passent jamais dessous).
- ★ Un dock par écran, ou seulement sur l'écran principal (macOS, Dash to Dock) ; option « applis de cet écran / de cet espace seulement » (Dash to Dock « isoler »).
- ◇ Position : bas (défaut), gauche, droite (macOS, Dash to Dock).
- ◇ Mode « panneau » étiré bord à bord (Dash to Dock, Dash2Dock) : non, la barre existe.

## 7. Apparence
- ★ Taille des icônes réglable (macOS, Dash to Dock) ; rétrécit automatiquement quand il y a trop d'applis.
- ★ Fond opaque = panneaux (`#18232B` + bordure), arrondi en pilule ou 20, ombre panneau, flottant à 8 px du bord.
- ★ Infobulle avec le nom de l'appli au survol (macOS, GNOME).
- ◇ Grossissement au survol (macOS « Agrandissement », Latte « zoom parabolique », Dash2Dock) : joli mais pas GNOME ; à tester sur la maquette.
- ✗ Transparence / flou dynamique (Dash to Dock, Blur my Shell) : contraire aux panneaux opaques.
- ✗ Thèmes de dock (Plank, Latte) : le shell suit matugen.

## 8. Clavier
- ★ Super+1…9 lance ou va à l'appli épinglée n (Dash to Dock, Windows) — à arbitrer avec les raccourcis d'espaces (Super+1…9 par défaut sous Hyprland comme dans la config type de Niri) : Super+Alt+1…9 ?
- ◇ Navigation au clavier dans le dock (flèches, Entrée, menu), anneau de focus accent.

## 9. Lien avec le lanceur (demande de mj)
- ★ Dans le lanceur : « Épingler au dock » / « Retirer du dock » sur une ligne d'appli (raccourci clavier, ex. Ctrl+D, aide en pied comme Ctrl+W), et une épingle sur les lignes déjà épinglées.
- ★ Épingles enregistrées dans `~/.local/state/shell-fedora-niri/` (comme les épingles du presse-papiers).
- ◇ Applis les plus lancées en tête des résultats (fréquence).
