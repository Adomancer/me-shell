pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick
import qs.services
import qs.utils

// Status jaringan lewat nmcli (NetworkManager), termasuk koneksi VPN/WireGuard (ide dari VPN.qml Caelestia).
Singleton {
    id: root

    property bool wifiEnabled: false
    property bool ethernet: false
    property string ssid: ""
    property int signal: 0
    readonly property bool connected: ssid !== ""
    // [{ ssid, signal, secure, active, known }], diisi scan()
    property var networks: []
    property bool scanning: false
    // SSID yang sedang disambungkan, "" kalau tidak ada
    property string connecting: ""
    // SSID yang gagal karena password salah/kosong; UI menampilkan kolom password
    property string needsPassword: ""
    // [{ name, type, active }] profil VPN dan WireGuard yang tersimpan di NetworkManager
    property var vpns: []
    readonly property bool vpnActive: vpns.some(v => v.active)
    readonly property string vpnName: vpns.find(v => v.active)?.name ?? ""

    function refresh(): void {
        radioProc.running = true;
        wifiProc.running = true;
        devProc.running = true;
        vpnProc.running = true;
    }

    function setVpn(name: string, on: bool): void {
        vpnToggle.vpn = name;
        vpnToggle.on = on;
        vpnToggle.command = ["nmcli", "con", on ? "up" : "down", "id", name];
        vpnToggle.running = true;
    }

    // Tile utilitas: matikan yang aktif, atau nyalakan profil pertama
    function toggleVpn(): void {
        if (vpnActive)
            setVpn(vpnName, false);
        else if (vpns.length > 0)
            setVpn(vpns[0].name, true);
    }

    function setWifi(on: bool): void {
        wifiEnabled = on;
        Quickshell.execDetached(["nmcli", "radio", "wifi", on ? "on" : "off"]);
    }

    function scan(): void {
        if (!wifiEnabled || listProc.running)
            return;
        scanning = true;
        listProc.running = true;
    }

    // password kosong = pakai profil tersimpan (atau jaringan terbuka)
    function connect(ssid: string, password: string): void {
        const net = networks.find(n => n.ssid === ssid);
        connecting = ssid;
        needsPassword = "";
        if (password)
            connectProc.command = ["nmcli", "dev", "wifi", "connect", ssid, "password", password];
        else if (net?.known)
            connectProc.command = ["nmcli", "con", "up", "id", ssid];
        else
            connectProc.command = ["nmcli", "dev", "wifi", "connect", ssid];
        connectProc.running = true;
    }

    function disconnect(ssid: string): void {
        Quickshell.execDetached(["nmcli", "con", "down", "id", ssid]);
    }

    Process {
        id: radioProc

        command: ["nmcli", "radio", "wifi"]
        stdout: StdioCollector {
            onStreamFinished: root.wifiEnabled = text.trim() === "enabled"
        }
    }

    Process {
        id: wifiProc

        command: ["nmcli", "-t", "-f", "ACTIVE,SSID,SIGNAL", "device", "wifi", "list", "--rescan", "no"]
        stdout: StdioCollector {
            onStreamFinished: {
                const line = text.split("\n").find(l => l.startsWith("yes:"));
                if (line) {
                    const p = line.split(":");
                    root.ssid = p.slice(1, -1).join(":").replace(/\\:/g, ":");
                    root.signal = parseInt(p[p.length - 1]) || 0;
                } else {
                    root.ssid = "";
                    root.signal = 0;
                }
            }
        }
    }

    Process {
        id: devProc

        command: ["nmcli", "-t", "-f", "TYPE,STATE", "device"]
        stdout: StdioCollector {
            onStreamFinished: root.ethernet = text.split("\n").some(l => l === "ethernet:connected")
        }
    }

    // SSID di kolom terakhir karena boleh berisi ":" (di-escape "\:" oleh nmcli)
    Process {
        id: listProc

        command: ["sh", "-c", "nmcli -t -f NAME,TYPE connection show | grep ':802-11-wireless$' | sed 's/:802-11-wireless$//'; echo ---; nmcli -t -f IN-USE,SIGNAL,SECURITY,SSID device wifi list --rescan auto"]
        stdout: StdioCollector {
            onStreamFinished: {
                const [knownPart, listPart] = text.split("---\n");
                const known = (knownPart ?? "").split("\n").filter(l => l);
                const seen = {};
                const out = [];
                for (const line of (listPart ?? "").split("\n")) {
                    const p = line.split(":");
                    if (p.length < 4)
                        continue;
                    const ssid = p.slice(3).join(":").replace(/\\:/g, ":");
                    if (!ssid || seen[ssid])
                        continue;
                    seen[ssid] = true;
                    out.push({
                        ssid,
                        active: p[0] === "*",
                        signal: parseInt(p[1]) || 0,
                        secure: p[2] !== "" && p[2] !== "--",
                        known: known.includes(ssid)
                    });
                }
                root.networks = out.sort((a, b) => (b.active - a.active) || (b.signal - a.signal));
                root.scanning = false;
            }
        }
    }

    Process {
        id: connectProc

        stderr: StdioCollector {
            id: connectErr
        }
        onExited: code => {
            const ssid = root.connecting;
            root.connecting = "";
            if (code === 0) {
                Toaster.show("wifi", I18n.tr("Wi-Fi tersambung"), ssid, "");
            } else if (/secret|password|802-1x|psk/i.test(connectErr.text)) {
                root.needsPassword = ssid;
            } else {
                Toaster.show("wifi_off", I18n.tr("Gagal menyambung"), ssid, "");
            }
            root.scan();
        }
    }

    Process {
        id: vpnProc

        // NAME bisa berisi ":" (di-escape nmcli jadi "\:"), TYPE dan ACTIVE tidak; jadi potong dari kanan
        command: ["nmcli", "-t", "-f", "NAME,TYPE,ACTIVE", "connection", "show"]
        stdout: StdioCollector {
            onStreamFinished: {
                const out = [];
                for (const line of text.split("\n")) {
                    const a = line.lastIndexOf(":");
                    const b = line.lastIndexOf(":", a - 1);
                    const type = line.slice(b + 1, a);
                    if (b < 0 || !["vpn", "wireguard"].includes(type))
                        continue;
                    out.push({
                        name: line.slice(0, b).replace(/\\:/g, ":"),
                        type,
                        active: line.slice(a + 1) === "yes"
                    });
                }
                root.vpns = out;
            }
        }
    }

    Process {
        id: vpnToggle

        property string vpn
        property bool on

        stderr: StdioCollector {
            id: vpnErr
        }
        onExited: code => {
            if (code === 0)
                Toaster.show(on ? "vpn_lock" : "vpn_lock_off", on ? I18n.tr("VPN tersambung") : I18n.tr("VPN diputus"), vpn, "");
            else
                Toaster.show("error", I18n.tr("VPN gagal"), vpnErr.text.trim().split("\n").pop() || vpn, "");
            root.refresh();
        }
    }

    // Refresh setiap kali NetworkManager melaporkan perubahan.
    // Tanpa pdeathsig, nmcli tetap hidup kalau shell dihentikan paksa
    Process {
        command: ["setpriv", "--pdeathsig", "TERM", "nmcli", "monitor"]
        running: true
        stdout: SplitParser {
            onRead: debounce.restart()
        }
    }

    Timer {
        id: debounce

        interval: 500
        onTriggered: root.refresh()
    }

    Component.onCompleted: refresh()
}
