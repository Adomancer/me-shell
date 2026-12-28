#!/usr/bin/env bash
# Posisi lagu yang teliti dari sebuah pemutar MPRIS. Pakai: playhead.sh <nama bus>
#
# Firefox membulatkan posisi ke detik penuh, jadi sekali baca bisa meleset hampir satu detik. Skrip ini menunggu
# tepat saat angkanya berganti, lalu mencetak "exact <mikrodetik>". Setelah itu cukup dicek dua kali per detik, dan
# diukur ulang kalau tidak cocok lagi (lagunya digeser). "coarse" = perkiraan awal sebelum yang teliti didapat.
# Pemutar yang tidak melaporkan posisi (selalu 0) tidak mencetak apa pun, dan makin jarang ditanya: paling lama tiap 4
# detik, sampai angkanya bergerak lagi.

bus=$1
exec {idle}<> <(:)
nap() { read -rt "$1" -u "$idle"; }
now() { printf -v "$1" %s "${EPOCHREALTIME//[!0-9]/}"; }
get() {
    local r
    r=$(busctl --user get-property "$bus" /org/mpris/MediaPlayer2 org.mpris.MediaPlayer2.Player Position 2>/dev/null) || exit 0
    pos=${r#x }
}

measure() {
    local first i
    get
    first=$pos
    if ((pos % 1000000)); then
        now at
        echo "exact $pos"
        return
    fi
    ((pos > 0)) && echo "coarse $((pos + 500000))"
    for ((i = 0; i < 40; i++)); do
        nap 0.03
        get
        if ((pos != first)); then
            now at
            echo "exact $pos"
            return
        fi
    done
    # Tidak bergerak: belum mulai atau tidak didukung
    at=0
}

at=0
wait=500
measure
while :; do
    if ((at == 0)); then
        printf -v pause '%d.%03d' $((wait / 1000)) $((wait % 1000))
        nap "$pause"
        base=$pos
        get
        if ((pos != base)); then
            wait=500
            measure
        else
            wait=$((wait < 2000 ? wait * 2 : 4000))
        fi
        continue
    fi
    wait=500
    nap 0.5
    base=$pos
    get
    now t
    # Selisih dengan jam sendiri; pembulatan ke bawah membuatnya antara -1 dan 0 detik
    off=$((pos - base - (t - at)))
    if ((off > 150000 || off < -1150000)); then
        measure
    else
        pos=$base
    fi
done
