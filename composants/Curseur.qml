import QtQuick
import QtQuick.Effects
import QtQuick.Templates as T
import qs

// Curseur fin des réglages rapides : piste 4 px remplie en accent, poignée ronde 20 px.
T.Slider {
    id: root

    // Molette : ±5 %
    property bool molette: true
    from: 0
    to: 1
    stepSize: 0.01
    focusPolicy: Qt.TabFocus
    hoverEnabled: true
    implicitHeight: 24
    implicitWidth: 200
    leftPadding: 10
    rightPadding: 10

    WheelHandler {
        enabled: root.molette
        onWheel: e => {
            root.value = Math.max(root.from, Math.min(root.to, root.value + (e.angleDelta.y > 0 ? 0.05 : -0.05)));
            root.moved();
        }
    }

    background: Item {
        x: root.leftPadding
        width: root.availableWidth
        height: root.height
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width
            height: Theme.centre.piste
            radius: height / 2
            color: Theme.piste
            Rectangle {
                width: root.visualPosition * parent.width
                height: parent.height
                radius: height / 2
                color: Theme.accent
            }
        }
    }

    handle: Rectangle {
        x: root.leftPadding + root.visualPosition * root.availableWidth - width / 2
        y: (root.height - height) / 2
        width: Theme.centre.poignee
        height: Theme.centre.poignee
        radius: width / 2
        color: "#FFFFFF"
        layer.enabled: true
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowVerticalOffset: 1
            shadowBlur: 0.2
            shadowColor: Qt.rgba(0, 0, 0, 0.35)
        }
        AnneauFocus {
            cible: root
        }
    }
}
