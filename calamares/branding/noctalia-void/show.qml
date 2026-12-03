import QtQuick 2.15
import calamares.slideshow 1.0

Presentation {
    id: presentation

    Slide {
        Image {
            anchors.fill: parent
            source: "wallpaper.png"
            fillMode: Image.PreserveAspectCrop
        }

        Rectangle {
            anchors.fill: parent
            color: "#40000000"
        }

        Column {
            anchors.centerIn: parent
            spacing: 16

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "Noctalia Void"
                color: "#f0eaff"
                font.pointSize: 42
                font.bold: true
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "Void Linux · musl · runit · Umbriel"
                color: "#c7b8ee"
                font.pointSize: 18
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "Installing the desktop, the Noctalia stack and Limine"
                color: "#9d8bc4"
                font.pointSize: 14
            }
        }
    }
}
