import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.Polkit
import QtQuick
import QtQuick.Layouts
import qs.components
import qs.services
import qs.utils

// Agen polkit bawaan: saat aplikasi minta izin admin (pkexec, GUI pengaturan sistem), dialog password
// muncul di tengah monitor yang fokus. Kalau agen lain (hyprpolkitagent, polkit-gnome) sudah jalan
// duluan, agen ini tidak terdaftar dan diam saja.
Scope {
    id: root

    readonly property AuthFlow flow: agent.flow

    PolkitAgent {
        id: agent
    }

    Variants {
        model: agent.isActive ? Quickshell.screens.filter(s => s.name === (Hyprland.focusedMonitor?.name ?? s.name)).slice(0, 1) : []

        PanelWindow {
            id: win

            required property ShellScreen modelData
            property real progress: 0

            screen: modelData
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "me-shell-polkit"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }

            Component.onCompleted: progress = 1

            Behavior on progress {
                Anim {
                    duration: Appearance.anim.durations.normal
                    easing.bezierCurve: Appearance.anim.curves.emphasizedDecel
                }
            }

            Rectangle {
                anchors.fill: parent
                color: Appearance.alpha(Appearance.colors.scrim, 0.45)
                opacity: Math.min(1, win.progress)
            }

            StyledRect {
                id: card

                property real shake: 0
                // polkit tidak selalu mengirim pesan saat gagal, jadi dicatat sendiri
                property bool wrong: false
                // Password sudah dikirim, menunggu jawaban polkit
                readonly property bool busy: root.flow !== null && !root.flow.isResponseRequired

                anchors.centerIn: parent
                anchors.horizontalCenterOffset: shake
                implicitWidth: 420
                implicitHeight: col.implicitHeight + Appearance.padding.large * 2
                radius: Appearance.radius.large
                color: Appearance.colors.surface
                opacity: Math.min(1, win.progress)
                scale: 0.97 + win.progress * 0.03

                // Guncang saat password salah
                SequentialAnimation {
                    id: shakeAnim

                    Anim {
                        target: card
                        property: "shake"
                        to: 10
                        duration: 60
                    }
                    Anim {
                        target: card
                        property: "shake"
                        to: -8
                        duration: 60
                    }
                    Anim {
                        target: card
                        property: "shake"
                        to: 6
                        duration: 60
                    }
                    Anim {
                        target: card
                        property: "shake"
                        to: -4
                        duration: 60
                    }
                    Anim {
                        target: card
                        property: "shake"
                        to: 0
                        duration: 60
                    }
                }

                Connections {
                    target: root.flow

                    function onAuthenticationFailed(): void {
                        password.text = "";
                        card.wrong = true;
                        shakeAnim.restart();
                    }
                }

                ColumnLayout {
                    id: col

                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: Appearance.padding.large
                    spacing: Appearance.spacing.normal

                    Heading {
                        text: I18n.tr("Butuh izin admin")
                    }

                    StyledText {
                        Layout.fillWidth: true
                        text: root.flow?.message ?? ""
                        wrapMode: Text.Wrap
                    }

                    StyledText {
                        Layout.fillWidth: true
                        visible: text !== ""
                        text: root.flow?.actionId ?? ""
                        color: Appearance.colors.outline
                        font.pixelSize: Appearance.font.size.small
                        elide: Text.ElideMiddle
                    }

                    // Kolom password
                    StyledRect {
                        Layout.fillWidth: true
                        Layout.topMargin: Appearance.spacing.small
                        implicitHeight: 44
                        radius: Appearance.radius.normal
                        color: card.wrong ? Appearance.alpha(Appearance.colors.error, 0.16) : Appearance.colors.surfaceContainer

                        MaterialIcon {
                            id: keyIcon

                            anchors.left: parent.left
                            anchors.leftMargin: Appearance.padding.normal
                            anchors.verticalCenter: parent.verticalCenter
                            text: "key"
                            color: card.wrong ? Appearance.colors.error : Appearance.colors.textDim
                        }

                        TextInput {
                            id: password

                            anchors.left: keyIcon.right
                            anchors.leftMargin: Appearance.spacing.normal
                            anchors.right: parent.right
                            anchors.rightMargin: Appearance.padding.large
                            anchors.verticalCenter: parent.verticalCenter
                            focus: true
                            echoMode: root.flow?.responseVisible ? TextInput.Normal : TextInput.Password
                            color: Appearance.colors.text
                            font.family: Appearance.font.family.sans
                            font.pixelSize: Appearance.font.size.larger
                            font.letterSpacing: echoMode === TextInput.Password ? 4 : 0
                            passwordCharacter: "●"
                            selectionColor: Appearance.colors.primary
                            selectedTextColor: Appearance.colors.primaryText
                            clip: true
                            enabled: root.flow?.isResponseRequired ?? false
                            Keys.onReturnPressed: root.flow?.submit(text)
                            Keys.onEnterPressed: root.flow?.submit(text)
                            Keys.onEscapePressed: root.flow?.cancelAuthenticationRequest()
                            onTextEdited: card.wrong = false

                            StyledText {
                                anchors.verticalCenter: parent.verticalCenter
                                visible: password.text === ""
                                text: (root.flow?.inputPrompt ?? "").replace(/:\s*$/, "") || "Password"
                                color: Appearance.colors.textDim
                            }
                        }
                    }

                    StyledText {
                        Layout.fillWidth: true
                        visible: text !== ""
                        text: root.flow?.supplementaryMessage || (card.wrong ? I18n.tr("Password salah, coba lagi") : "")
                        color: root.flow?.supplementaryIsError || card.wrong ? Appearance.colors.error : Appearance.colors.textDim
                        font.pixelSize: Appearance.font.size.small
                        wrapMode: Text.Wrap
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        Layout.topMargin: Appearance.spacing.small
                        spacing: Appearance.spacing.small

                        Item {
                            Layout.fillWidth: true
                        }

                        TextButton {
                            type: "text"
                            text: I18n.tr("Batal")
                            onClicked: root.flow?.cancelAuthenticationRequest()
                        }

                        TextButton {
                            type: "filled"
                            text: card.busy ? I18n.tr("Memeriksa...") : I18n.tr("Izinkan")
                            disabled: !(root.flow?.isResponseRequired ?? false)
                            onClicked: root.flow?.submit(password.text)
                        }
                    }
                }
            }
        }
    }
}
