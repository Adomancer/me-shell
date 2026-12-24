import QtQuick
import qs.utils

Text {
    color: Appearance.colors.text
    font.family: Appearance.font.family.sans
    font.pixelSize: Appearance.font.size.normal
    // Angka selebar sama, jadi nilai yang berubah tidak menggeser teks di sebelahnya
    font.features: ({
            tnum: 1
        })

    Behavior on color {
        CAnim {}
    }
}
