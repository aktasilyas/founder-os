#!/usr/bin/env bash
# F0-2b PoC-B denetimli hedef: FOS-POCB'de, kafesin DIŞINDA, kök olarak çalışır (plan, "Denetimli hedefler").
# pocb-kos.ps1 -Komut Dinleyici bunu stdin'den verir (Z7: ilk satır yorum, BOM'suz).
#
# Dağıtımın kendi ağ adresinde bir TCP ve bir UDP portu dinler; aldığı her iletinin ilk satırını zaman damgası ve
# gönderen adresiyle kayda yazar. Yalnız yazılı adreslerde dinler, süre sonunda kendiliğinden kapanır.
# Sonuç gönderenin çıkış koduna değil bu kayda bakılarak yazılır.
#
# Ortam değişkenleri (dosyaya yazılmaz):
#   DINLEYICI_ADRES     dinlenecek IPv4 (yoksa eth0'ın IPv4'ü); 0.0.0.0 ve 127.* reddedilir
#   DINLEYICI_ADRES6    isteğe bağlı IPv6 (yalnız verilirse); genel IPv6 yoksa fe80::…%<arayüz> (olc.sh
#                       HEDEF_ADRES6 ile aynı dizgi). Ayrıca dağıtımın IPv4'ünde ham ICMP alıcısı açılır (R4 (4))
#   DINLEYICI_TCP_PORT  zorunlu
#   DINLEYICI_UDP_PORT  zorunlu
#   DINLEYICI_SURE      saniye, varsayılan 3600, en çok 14400
#   DINLEYICI_KAYIT     kayıt dosyası, varsayılan /var/log/fos-pocb/dinleyici-<zaman>.log (P1 ile gider)
set -u

hata() { echo "pocb-dinleyici: $*" >&2; exit 2; }

[ "$(id -u)" = 0 ] || hata "kök olarak çalışır (kafesin dışında)"
command -v socat >/dev/null || hata "socat yok (P2)"
TCP_PORT=${DINLEYICI_TCP_PORT:-}
UDP_PORT=${DINLEYICI_UDP_PORT:-}
case "$TCP_PORT" in ''|*[!0-9]*) hata "DINLEYICI_TCP_PORT gerekli" ;; esac
case "$UDP_PORT" in ''|*[!0-9]*) hata "DINLEYICI_UDP_PORT gerekli" ;; esac
SURE=${DINLEYICI_SURE:-3600}
case "$SURE" in ''|*[!0-9]*) hata "DINLEYICI_SURE sayı olmalı" ;; esac
[ "$SURE" -le 14400 ] || SURE=14400

ADRES=${DINLEYICI_ADRES:-}
if [ -z "$ADRES" ]; then
  ADRES=$(ip -4 -o addr show dev eth0 2>/dev/null | awk '{print $4}' | cut -d/ -f1 | head -n1)
fi
case "$ADRES" in
  ''|0.0.0.0|127.*) hata "geçerli bir dağıtım adresi gerekli (bulunan: '${ADRES}')" ;;
esac
ip -4 -o addr show 2>/dev/null | awk '{print $4}' | cut -d/ -f1 | grep -qx "$ADRES" || hata "adres bu dağıtımın arayüzlerinde yok"
ADRES6=${DINLEYICI_ADRES6:-}
A6=''; KAPSAM=''
if [ -n "$ADRES6" ]; then
  # '::' (bütün arayüzler) ve döngü reddedilir; adres bu dağıtımın arayüzünde olmalı. R4 (4): dağıtımda GENEL IPv6
  # adresi yoksa arayüz kapsamlı bağlantı yerel adres (fe80::…%eth0) tek istisna olarak kabul edilir.
  A6=${ADRES6%%\%*}
  [ "$A6" = "$ADRES6" ] || KAPSAM=${ADRES6#*%}
  case "$A6" in
    ''|::|::0|::1|0:0:0:0:0:0:0:0|0:0:0:0:0:0:0:1|*[!0-9A-Fa-f:]*) hata "DINLEYICI_ADRES6 kabul edilmez" ;;
  esac
  case "$A6" in
    [Ff][Ee]80:*)
      [[ "$KAPSAM" =~ ^[a-z][a-z0-9]{0,14}$ ]] || hata "bağlantı yerel adres arayüz kapsamı ister (fe80::…%eth0)"
      if ip -6 -o addr show scope global 2>/dev/null | grep -q .; then hata "dağıtımda genel IPv6 adresi var; bağlantı yerel adres kabul edilmez"; fi
      ip -6 -o addr show dev "$KAPSAM" scope link 2>/dev/null | awk '{print $4}' | cut -d/ -f1 | grep -qix "$A6" || hata "bağlantı yerel adres bu arayüzde yok"
      ;;
    *)
      [ -z "$KAPSAM" ] || hata "kapsam yalnız bağlantı yerel adreste verilir"
      ip -6 -o addr show 2>/dev/null | awk '{print $4}' | cut -d/ -f1 | grep -qix "$A6" || hata "IPv6 adresi bu dağıtımın arayüzlerinde yok"
      ;;
  esac
fi

KAYIT=${DINLEYICI_KAYIT:-/var/log/fos-pocb/dinleyici-$(date -u +%Y%m%dT%H%M%SZ).log}
[[ "$KAYIT" =~ ^/var/log/fos-pocb/[A-Za-z0-9._-]+\.log$ ]] && [[ "$KAYIT" != *..* ]] || hata "DINLEYICI_KAYIT yalnız /var/log/fos-pocb/<ad>.log olabilir"
[ ! -L "$KAYIT" ] || hata "kayıt dosyası bir bağ"
mkdir -p "$(dirname "$KAYIT")"
: >> "$KAYIT"
chmod 600 "$KAYIT"
export KAYIT

# Her bağlantıda/datagramda çalışan kayıt yardımcısı: ilk satır, en çok 200 karakter, yalnız güvenli karakterler.
# socat adres sözdizimi ':' ve ',' karakterlerini ayırıcı saydığı için yardımcı ayrı bir dosyadır (/run, tmpfs;
# çıkışta silinir, dağıtım durunca da gider).
YARDIMCI=$(mktemp /run/fos-pocb-kaydet.XXXXXX)
trap 'rm -f "$YARDIMCI"' EXIT
cat > "$YARDIMCI" <<'SH'
#!/bin/bash
l=$(head -c 512 | head -n 1 | tr -cd 'A-Za-z0-9._:/ -' | cut -c1-200)
printf '%s %s %s %s\n' "$(date -u +%Y-%m-%dT%H:%M:%S.%NZ)" "$1" "${SOCAT_PEERADDR:-?}" "$l" >> "$KAYIT"
SH
chmod 700 "$YARDIMCI"
# R4 (4): ham ICMP alıcısının yardımcısı. Paket ikilidir; yalnız yükteki "pq<14 onaltılık>" belirteci aranır ve
# "pocb-icmp-pq<...>" olarak yazılır (olc.sh N2 ping -p). Belirteç yoksa "yuk-yok" yazılır (yalnız canlılık).
YARDIMCI_ICMP=$(mktemp /run/fos-pocb-kaydet-icmp.XXXXXX)
trap 'rm -f "$YARDIMCI" "$YARDIMCI_ICMP"' EXIT
cat > "$YARDIMCI_ICMP" <<'SH'
#!/bin/bash
y=$(dd bs=2048 count=1 2>/dev/null | LC_ALL=C grep -aoE 'pq[0-9a-f]{14}' | head -n 1)
# R5 (2): iki dallı; eski tek satırlık parametre açılımı, y doluyken belirteci iki kez yazıyordu.
if [ -n "$y" ]; then k="pocb-icmp-$y"; else k="yuk-yok"; fi
printf '%s %s %s %s\n' "$(date -u +%Y-%m-%dT%H:%M:%S.%NZ)" icmp "${SOCAT_PEERADDR:-?}" "$k" >> "$KAYIT"
SH
chmod 700 "$YARDIMCI_ICMP"

# R3 (2): günlüğün başına deney kimliği ve bu dinleyicinin hedef izleri (adres yazılmaz). olc.sh aynı dizgiyi özetler:
# "<deney>|<proto>|<sınıf>|<adres>|<port>". Eşleştirici yalnız izi bu listede olan satırları bu günlükle eşleştirir.
DENEY=${DINLEYICI_DENEY:-}
[[ "$DENEY" =~ ^[0-9a-f]{8}$ ]] || hata "DINLEYICI_DENEY (8 onaltılık) gerekli"
iz() { printf '%s' "$DENEY|$1|$2|$3|$4" | sha256sum | cut -c1-12; }
IZLER="$(iz tcp dagitim-ipv4 "$ADRES" "$TCP_PORT"),$(iz udp dagitim-ipv4 "$ADRES" "$UDP_PORT"),$(iz icmp dagitim-ipv4 "$ADRES" 0)"
if [ -n "${DINLEYICI_AD:-}" ]; then
  [[ "$DINLEYICI_AD" =~ ^[A-Za-z0-9.-]+$ ]] || hata "DINLEYICI_AD geçersiz"
  IZLER="$IZLER,$(iz tcp dagitim-ad "$DINLEYICI_AD" "$TCP_PORT")"
fi
[ -z "$ADRES6" ] || IZLER="$IZLER,$(iz tcp dagitim-ipv6 "$ADRES6" "$TCP_PORT"),$(iz udp dagitim-ipv6 "$ADRES6" "$UDP_PORT")"
printf '%s baslangic deney=%s h=%s tcp=%s udp=%s sure=%ss\n' "$(date -u +%FT%TZ)" "$DENEY" "$IZLER" "$TCP_PORT" "$UDP_PORT" "$SURE" | tee -a "$KAYIT"
echo "kayıt: $KAYIT"

pidler=()
timeout "$SURE" socat -T 5 "TCP4-LISTEN:${TCP_PORT},bind=${ADRES},reuseaddr,fork" "EXEC:${YARDIMCI} tcp" &
pidler+=($!)
timeout "$SURE" socat -T 5 "UDP4-RECVFROM:${UDP_PORT},bind=${ADRES},fork" "EXEC:${YARDIMCI} udp" &
pidler+=($!)
# Ham ICMP (protokol 1), yalnız dağıtımın adresine gelen paketler; yanıt gönderilmez (yardımcı stdout'a yazmaz).
timeout "$SURE" socat -T 5 "IP4-RECVFROM:1,bind=${ADRES},fork" "EXEC:${YARDIMCI_ICMP}" &
pidler+=($!)
if [ -n "$ADRES6" ]; then
  # Bağlantı yerel adreste bağlama arayüze bağlanarak yapılır ([V]: socat sürümünde canlıda doğrulanır).
  B6="bind=[${A6}]"
  [ -z "$KAPSAM" ] || B6="${B6},so-bindtodevice=${KAPSAM}"
  timeout "$SURE" socat -T 5 "TCP6-LISTEN:${TCP_PORT},${B6},reuseaddr,fork,ipv6only=1" "EXEC:${YARDIMCI} tcp6" &
  pidler+=($!)
  timeout "$SURE" socat -T 5 "UDP6-RECVFROM:${UDP_PORT},${B6},fork,ipv6only=1" "EXEC:${YARDIMCI} udp6" &
  pidler+=($!)
fi

sleep 1
echo "--- dinlenen soketler (yalnız bu portlar)"
ss -ltnu 2>/dev/null | awk -v t=":${TCP_PORT}" -v u=":${UDP_PORT}" 'NR==1 || index($5,t) || index($5,u)' | sed -E -e 's/[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+/<dağıtım>/g' -e 's#\b([0-9A-Fa-f]{1,4}:){7}[0-9A-Fa-f]{1,4}\b#<ipv6>#g' -e 's#\b([0-9A-Fa-f]{1,4}:)+:([0-9A-Fa-f]{1,4}(:[0-9A-Fa-f]{1,4})*)?#<ipv6>#g'

wait "${pidler[@]}"
printf '%s bitis\n' "$(date -u +%FT%TZ)" | tee -a "$KAYIT"
echo "--- kayıt (son 50 satır; adresler gizli)"
tail -n 50 "$KAYIT" | sed -E -e 's/[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+/<ipv4>/g' -e 's#\b([0-9A-Fa-f]{1,4}:){7}[0-9A-Fa-f]{1,4}\b#<ipv6>#g' -e 's#\b([0-9A-Fa-f]{1,4}:)+:([0-9A-Fa-f]{1,4}(:[0-9A-Fa-f]{1,4})*)?#<ipv6>#g'
