import QtQuick

// Mot de passe refusé : 400 ms, amplitude décroissante (cible : un Translate)
SequentialAnimation {
    id: root
    required property var cible
    component Pas: NumberAnimation {
        target: root.cible
        property: "x"
        duration: 57
    }
    Pas { to: -10 }
    Pas { to: 9 }
    Pas { to: -7 }
    Pas { to: 5 }
    Pas { to: -3 }
    Pas { to: 1 }
    Pas { to: 0 }
}
