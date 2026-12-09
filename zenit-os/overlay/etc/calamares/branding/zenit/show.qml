import QtQuick 2.0;
import calamares.slideshow 1.0;

Presentation {
    id: presentation

    // ciemne tło całego obszaru pokazu (bez białej ramki wokół slajdów)
    Rectangle { anchors.fill: parent; color: "#0b0a24"; z: -1 }

    function nextSlide() { presentation.goToNextSlide(); }

    Timer {
        id: advanceTimer
        interval: 7000
        running: presentation.activatedInCalamares
        repeat: true
        onTriggered: nextSlide()
    }

    Slide {
        Image { source: "slide.png"; anchors.fill: parent; fillMode: Image.PreserveAspectCrop }
        Text {
            anchors.centerIn: parent; width: parent.width * 0.8
            horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
            color: "white"; font.pixelSize: 26
            text: "Witaj w Zenit OS!<br><br><small>Szybki, bezpieczny i darmowy system dla Twojego komputera.</small>"
        }
    }
    Slide {
        Image { source: "slide.png"; anchors.fill: parent; fillMode: Image.PreserveAspectCrop }
        Text {
            anchors.centerIn: parent; width: parent.width * 0.8
            horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
            color: "white"; font.pixelSize: 26
            text: "Wszystko gotowe od razu<br><br><small>Przeglądarka, pakiet biurowy LibreOffice, odtwarzacz VLC, zdjęcia, PDF i sklep z tysiącami aplikacji.</small>"
        }
    }
    Slide {
        Image { source: "slide.png"; anchors.fill: parent; fillMode: Image.PreserveAspectCrop }
        Text {
            anchors.centerIn: parent; width: parent.width * 0.8
            horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
            color: "white"; font.pixelSize: 26
            text: "Bez wirusów i reklam<br><br><small>Automatyczne aktualizacje bezpieczeństwa, brak śledzenia i brak zbędnych dodatków.</small>"
        }
    }

    function onActivate() { presentation.currentSlide = 0; }
    function onLeave() { }
}
