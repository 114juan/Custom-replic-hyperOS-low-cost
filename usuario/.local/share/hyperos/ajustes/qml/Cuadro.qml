import QtQuick
import "."
Rectangle { id: c; property string glifo; property int lado: 25; width: lado; height: lado; radius: lado * .26; Simbolo { anchors.centerIn: parent; text: c.glifo; tam: Math.round(c.lado * .74); lleno: true; color: "white" } }
