import Quickshell
import QtQuick
import QtQuick.Layouts
import qs.components
import qs.modules.settings
import qs.services
import qs.utils

// Riwayat pemakaian aplikasi: total dan grafik harian di kiri, daftar aplikasi atau kategori di kanan.
Item {
    id: root

    property bool shown: false
    property string period: "today"
    property string mode: "apps"
    property int hoveredDay: -1
    readonly property bool monthly: period === "month" || period === "lastMonth"
    readonly property var periodLabels: ({
        today: I18n.tr("Hari ini"),
        week: I18n.tr("Minggu ini"),
        lastWeek: I18n.tr("Minggu lalu"),
        month: I18n.tr("Bulan ini"),
        lastMonth: I18n.tr("Bulan lalu")
    })
    readonly property var report: {
        Usage.revision;
        Usage.today;
        Config.usageAppCategories;
        return Usage.summary(period);
    }
    readonly property var days: Usage.ready ? (report.days || []) : []
    readonly property var apps: Usage.ready ? (report.apps || []).slice().sort((a, b) => b.seconds - a.seconds) : []
    readonly property var categories: Usage.ready ? (report.categories || []).filter(category => category.seconds > 0).sort((a, b) => b.seconds - a.seconds) : []
    readonly property var entries: mode === "categories" ? categories : apps
    readonly property var categoryOptions: ["", ...Usage.categories.map(category => category.id)]
    readonly property real total: Usage.ready ? report.total : 0
    readonly property real peak: Math.max(1, ...days.map(day => day.seconds))
    readonly property string periodLabel: monthly && Usage.ready ? report.monthLabel.replace(/^\S+/, month => I18n.tr(month)) : periodLabels[period]
    readonly property int retentionDays: Math.max(21, Math.min(365, Config.usageRetentionDays))
    readonly property string retentionBoundary: {
        // Parse as a local calendar date, not an ISO timestamp (UTC).
        const parts = Usage.today.split("-").map(Number);
        const cutoff = new Date(parts[0], parts[1] - 1, parts[2]);
        cutoff.setDate(cutoff.getDate() + 1 - retentionDays);
        return `${cutoff.getFullYear()}-${String(cutoff.getMonth() + 1).padStart(2, "0")}-${String(cutoff.getDate()).padStart(2, "0")}`;
    }
    readonly property bool retentionLimited: monthly && Usage.ready
        && (report.start < retentionBoundary || report.comparisonStart < retentionBoundary)
    readonly property string monthlyComparison: {
        if (!monthly || !Usage.ready)
            return I18n.tr("Memuat riwayat penggunaan…");
        const change = report.change;
        const difference = change === 0 ? I18n.tr("Tetap") : I18n.tr(change > 0 ? "Naik %1" : "Turun %1", Usage.formatDuration(Math.abs(change)));
        const percent = report.changePercent === null ? I18n.tr("tanpa acuan persentase") : `${I18n.decimal(Math.abs(report.changePercent).toFixed(1))}%`;
        return I18n.tr("%1 hari pertama tiap bulan: %2 dibanding %3 bulan sebelumnya. %4, %5.", report.comparisonDays, Usage.formatDuration(report.comparisonTotal), Usage.formatDuration(report.previousTotal), difference, percent);
    }

    implicitWidth: 860
    implicitHeight: 480

    onPeriodChanged: {
        hoveredDay = -1;
        list.positionViewAtBeginning();
    }
    onModeChanged: list.positionViewAtBeginning()

    ColumnLayout {
        id: left

        width: 360
        height: parent.height
        spacing: Appearance.spacing.small

        SettingCycle {
            Layout.leftMargin: -Appearance.padding.small
            labelWidth: 110
            options: ["today", "week", "lastWeek", "month", "lastMonth"]
            value: root.period
            format: v => root.periodLabels[v]
            onPicked: v => root.period = v
        }

        StyledText {
            Layout.topMargin: Appearance.spacing.normal
            text: Usage.ready ? Usage.formatDuration(root.total) : I18n.tr("Memuat...")
            font.pixelSize: Appearance.font.size.extraLarge
            font.weight: Font.Medium
        }

        StyledText {
            Layout.fillWidth: true
            visible: Usage.ready
            text: root.monthly ? I18n.tr("Rata-rata %1 sehari. %2", Usage.formatDuration(root.report.average), root.monthlyComparison) : I18n.tr("Periode sebelumnya %1", Usage.formatDuration(root.report.previousTotal ?? 0))
            color: Appearance.colors.textDim
            wrapMode: Text.Wrap
        }

        // Grafik harian: tujuh hari, atau satu bulan
        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.topMargin: Appearance.spacing.large
            spacing: root.monthly ? 3 : Appearance.spacing.normal

            Repeater {
                model: root.days.length

                Item {
                    id: day

                    required property int index
                    readonly property var entry: root.days[index] ?? null
                    readonly property real seconds: entry && !entry.future ? entry.seconds : 0
                    readonly property bool today: entry?.today ?? false
                    readonly property bool future: entry?.future ?? false

                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    Layout.fillHeight: true
                    opacity: future ? 0.4 : 1

                    StyledRect {
                        anchors.bottom: dayLabel.top
                        anchors.bottomMargin: Appearance.spacing.small
                        width: parent.width
                        height: Math.max(3, (parent.height - dayLabel.height - Appearance.spacing.small) * day.seconds / root.peak)
                        radius: Math.min(4, width / 2)
                        color: day.today ? Appearance.colors.primary : root.hoveredDay === day.index ? Appearance.colors.text : day.seconds > 0 ? Appearance.colors.outline : Appearance.colors.track
                    }

                    Caption {
                        id: dayLabel

                        anchors.bottom: parent.bottom
                        anchors.horizontalCenter: parent.horizontalCenter
                        // Sebulan penuh: cukup tiap lima hari supaya tidak berdesakan
                        opacity: !root.monthly || day.index === 0 || (day.index + 1) % 5 === 0 ? 1 : 0
                        text: I18n.tr(day.entry?.label ?? "")
                        color: day.today ? Appearance.colors.primary : Appearance.colors.textDim
                    }

                    HoverHandler {
                        onHoveredChanged: {
                            if (hovered)
                                root.hoveredDay = day.index;
                            else if (root.hoveredDay === day.index)
                                root.hoveredDay = -1;
                        }
                    }
                }
            }
        }

        Caption {
            Layout.fillWidth: true
            text: {
                const d = root.days[root.hoveredDay];
                if (d)
                    return `${d.date}: ${Usage.formatDuration(d.future ? 0 : d.seconds)}`;
                return root.retentionLimited ? I18n.tr("Riwayat disimpan %1 hari, jadi bulan ini belum tentu lengkap", root.retentionDays) : I18n.tr("Arahkan kursor ke batang untuk melihat rinciannya");
            }
            wrapMode: Text.Wrap
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.topMargin: Appearance.spacing.normal

            StyledText {
                Layout.fillWidth: true
                text: Usage.storageError !== "" ? I18n.tr("Penyimpanan bermasalah: %1", I18n.tr(Usage.storageError.replace(/^Error: /, ""))) : Usage.status
                color: Usage.storageError !== "" ? Appearance.colors.error : Appearance.colors.textDim
                elide: Text.ElideRight
            }

            TextButton {
                text: Usage.paused ? I18n.tr("Lanjutkan") : I18n.tr("Jeda")
                disabled: !Config.usageEnabled || !Usage.ready
                onClicked: Usage.paused = !Usage.paused
            }
        }
    }

    ColumnLayout {
        anchors.left: left.right
        anchors.leftMargin: Appearance.spacing.huge
        anchors.right: parent.right
        height: parent.height
        spacing: Appearance.spacing.normal

        Row {
            spacing: Appearance.spacing.small

            TextButton {
                text: I18n.tr("Aplikasi")
                type: root.mode === "apps" ? "tonal" : "quiet"
                onClicked: root.mode = "apps"
            }

            TextButton {
                text: I18n.tr("Kategori")
                type: root.mode === "categories" ? "tonal" : "quiet"
                onClicked: root.mode = "categories"
            }
        }

        ListView {
            id: list

            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            spacing: Appearance.spacing.normal
            boundsBehavior: Flickable.StopAtBounds
            model: root.entries

            delegate: Item {
                id: app

                required property var modelData
                required property int index
                readonly property bool isCategory: root.mode === "categories"
                readonly property var desktopEntry: {
                    DesktopEntries.applications.values;
                    return !isCategory ? DesktopEntries.heuristicLookup(modelData.id) : null;
                }
                readonly property string displayName: desktopEntry?.name || modelData.name || modelData.id || "?"
                readonly property string appIconName: desktopEntry?.icon || modelData.icon || "application-x-executable"
                // Jangan tampilkan ikon generik/mosaik jika identitas ikon aplikasi belum tersedia.
                readonly property string appIconSource: !isCategory && (desktopEntry?.icon || modelData.icon) ? Quickshell.iconPath(appIconName, true) : ""

                width: ListView.view.width
                implicitHeight: 44

                AppIcon {
                    id: appIcon

                    anchors.verticalCenter: parent.verticalCenter
                    visible: !app.isCategory && app.appIconSource !== ""
                    size: 26
                    source: app.appIconSource
                }

                MaterialIcon {
                    anchors.centerIn: appIcon
                    visible: !appIcon.visible
                    text: app.isCategory ? app.modelData.icon || "category" : "apps"
                    font.pixelSize: 24
                    color: Appearance.colors.textDim
                }

                StyledText {
                    id: name

                    anchors.left: appIcon.right
                    anchors.leftMargin: Appearance.spacing.normal
                    anchors.right: category.visible ? category.left : time.left
                    anchors.rightMargin: Appearance.spacing.normal
                    anchors.top: parent.top
                    text: app.isCategory ? I18n.tr(app.modelData.label) : app.displayName
                    elide: Text.ElideRight
                }

                // Kategori aplikasi: klik untuk mengganti
                StyledText {
                    id: category

                    readonly property string override: {
                        Config.usageAppCategories;
                        return app.isCategory ? "" : Usage.categoryOverride(app.modelData.id);
                    }

                    anchors.right: time.left
                    anchors.top: parent.top
                    visible: !app.isCategory
                    text: app.isCategory ? "" : override === "" ? Usage.categoryLabel(app.modelData.category) : Usage.categoryLabel(override)
                    color: picker.containsMouse ? Appearance.colors.primary : override === "" ? Appearance.colors.outline : Appearance.colors.textDim

                    MouseArea {
                        id: picker

                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            const o = root.categoryOptions;
                            Usage.setCategory(app.modelData.id, o[(o.indexOf(category.override) + 1) % o.length]);
                        }
                    }
                }

                StyledText {
                    id: time

                    anchors.right: parent.right
                    anchors.top: parent.top
                    width: 72
                    horizontalAlignment: Text.AlignRight
                    text: Usage.formatDuration(app.modelData.seconds)
                }

                Meter {
                    anchors.left: name.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 8
                    value: root.total > 0 ? app.modelData.seconds / root.total : 0
                }
            }

            Caption {
                visible: root.entries.length === 0
                text: !Usage.ready ? I18n.tr("Memuat riwayat...") : !Config.usageEnabled ? I18n.tr("Pelacakan dimatikan di pengaturan") : I18n.tr("Belum ada pemakaian di periode ini")
            }
        }

        Caption {
            Layout.fillWidth: true
            text: I18n.tr("Yang dicatat hanya nama aplikasi dan durasi, bukan judul jendela atau alamat web")
            wrapMode: Text.Wrap
        }
    }
}
