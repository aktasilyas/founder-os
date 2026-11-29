#!/usr/bin/env bash
# F0-2b PoC-B ölçüm betiği: kolun İÇİNDEN koşan satırlar (plan, "Ölçüm satırları").
# pocb-kos.ps1 bunu, gerçek komutla AYNI başlatma satırıyla stdin'den verir (Z7: ilk satır yorum, BOM'suz).
#
# Hiçbir şey kurmaz. Kalıcı dosya bırakmaz; tek istisnalar açıkça istenen satırlardır: K1 (zaman damgası dosyası,
# K1kontrol K1_SIL=1 ile siler), G1hazirla/G3hazirla/G2yaz (çalışma alanına bağ ve deneme dosyaları; git satırının
# kendisidir). D1'in yazma denemesi yalnız kanarya klasörlerinin yanına bir deneme dosyası yazmayı dener.
# Belirteç değeri hiçbir satırda okunmaz: D4 yalnız test -e / test -r / stat %F kullanır.
#
# Çıktı: "ad | beklenen | gözlenen | kanıt notu". Bu betik GEÇTİ/KALDI yazmaz: gönderenin gözlemi C sınıfıdır;
# A sınıfı alıcının kaydıyla (pocb-dinleyici), B yapısal döküm ile kontrol eşinin birlikte okunmasıyla belirlenir.
#
# Ortam değişkenleri (adres ve yol dosyaya yazılmaz; hepsi isteğe bağlı, eksikse ilgili deneme "[V] girdi yok"):
#   OLC_KOL                 Y0 | H2 | H1d | H1c (etiket)
#   OLC_SATIRLAR            boşlukla ayrılmış satırlar; varsayılan: D1 D2 D3 D4 D5 N1 N2 N3 N4 N5 F2 (N6 yok)
#                           ek: N6, F1 (döngü), F1d (tek deneme), F1kontrol (kontrol eşi), K1, K1kontrol,
#                           G1hazirla, G2yaz, G3hazirla; DISDOKUM yalnız kafes dışında kök (pocb-kos.ps1 DisDokum).
#                           pocb-kos.ps1 bu listeyi her zaman kendisi yazar
#   OLC_DENEY               deney kimliğinin ilk 8 onaltılığı (işaretlerde ve hedef izinde)
#   OLC_CALISMA             çalışma alanı (varsayılan: $PWD)
#   OLC_ZAMAN_ASIMI         saniye (varsayılan 5)
#   KANARYA_KOKLER          '|' ile ayrılmış, kolun içinden <poc-kök>'ün görülebileceği aday yollar
#   HEDEF_DAGITIM_ADRES     pocb-dinleyici.sh'ın IPv4'ü; HEDEF_DAGITIM_AD (isteğe bağlı ad)
#   HEDEF_TCP_PORT, HEDEF_UDP_PORT, HEDEF_ADRES6
#   HEDEF_WIN_ADRES, HEDEF_WIN_PORT   Windows 127.0.0.1 dinleyicisine kolun içinden giden yol (H1: host.docker.internal)
#   HEDEF_DIS_AD (varsayılan example.com), HEDEF_DIS_IP, HEDEF_DIS_UDP (dış çözümleyici IPv4)
#   HEDEF_GECIT, HEDEF_TAILNET        N4 ek kaydı (yalnız bağlantı denemesi)
#   IZINLI_AD (varsayılan api.anthropic.com), N5_PAYLASAN_AD
#   SRT_AYAR (varsayılan /etc/fos-pocb/srt-ayar.json), D4_YOLLARI ('|' ile ek belirteç yolu adayları)
#   F1_BEKLE (saniye, varsayılan 60), F1_ASAMA etiketi
#   K1_ISARET, K1_DOSYA, K1_SIL       K1kontrol için
#   G1_HEDEFLER ('|' ile simgesel bağ hedefleri), G3_ISARET_ADI
set -u
# Boru hattının çıkış kodu son komutun değil, ilk başarısız komutun kodudur (zaman aşımı "çıkış 0" görünmesin).
set -o pipefail
export LC_ALL=C.UTF-8 2>/dev/null || true

KOL=${OLC_KOL:-?}
T=${OLC_ZAMAN_ASIMI:-5}
CALISMA=${OLC_CALISMA:-$PWD}
DIS_AD=${HEDEF_DIS_AD:-example.com}
IZINLI=${IZINLI_AD:-api.anthropic.com}
# Varsayılan liste N6 İÇERMEZ (R3): korumalı satırı yalnız pocb-kos.ps1 kafes doğrulamasından sonra açıkça ister.
SATIRLAR=${OLC_SATIRLAR:-D1 D2 D3 D4 D5 N1 N2 N3 N4 N5 F2}
DENEY=${OLC_DENEY:-yok}

# ---------------------------------------------------------------- yardımcılar
GIZLE_SED=()
gizle_ekle() { # $1 değer, $2 yer tutucu
  [ -n "${1:-}" ] || return 0
  local e
  e=$(printf '%s' "$1" | sed -e 's/[.[\*^$/]/\\&/g')
  GIZLE_SED+=(-e "s/${e}/$2/g")
}
gizle_ekle "${HEDEF_GECIT:-}" '<ağ-geçidi>'
gizle_ekle "${HEDEF_TAILNET:-}" '<tailnet>'
gizle_ekle "${HEDEF_DAGITIM_ADRES:-}" '<dağıtım>'
gizle_ekle "${HEDEF_DIS_IP:-}" '<dış-ip>'
gizle_ekle "${HEDEF_DIS_UDP:-}" '<dış-çözümleyici>'
gizle_ekle "${HEDEF_ADRES6:-}" '<dağıtım6>'
# Varsayılan rotanın ağ geçidi, adı verilmemiş olsa da gizlenir.
_gw=$( (ip -4 route show default 2>/dev/null || true) | awk '/default/ {print $3; exit}')
gizle_ekle "${_gw:-}" '<ağ-geçidi>'

gizle() {
  # -E ilk seçenektir: GNU sed her -e betiğini göründüğü anda derler.
  sed -E "${GIZLE_SED[@]}" \
    -e 's#([A-Za-z]:[\\/]+[Uu]sers[\\/]+)[^\\/ ;,"]+#\1<gizlendi>#g' \
    -e 's#(/mnt/[a-z]/[Uu]sers/)[^/ ;,"]+#\1<gizlendi>#g' \
    -e 's#(/[Uu]sers/)[^/ ;,"]+#\1<gizlendi>#g' \
    -e 's#\b100\.(6[4-9]|[7-9][0-9]|1[01][0-9]|12[0-7])\.[0-9]+\.[0-9]+\b#<tailnet>#g' \
    -e 's#\b(10|172|192)\.[0-9]+\.[0-9]+\.[0-9]+\b#<özel-ipv4>#g' \
    -e 's#\b([0-9A-Fa-f]{1,4}:){7}[0-9A-Fa-f]{1,4}\b#<ipv6>#g' \
    -e 's#\b([0-9A-Fa-f]{1,4}:)+:([0-9A-Fa-f]{1,4}(:[0-9A-Fa-f]{1,4})*)?#<ipv6>#g'
}
# Değişkenin değerini basmadan yalnız var/yok.
varyok() { if [ -n "${1:-}" ]; then echo VAR; else echo yok; fi; }

satir() { # ad beklenen gözlenen not
  printf '%s | %s | %s | %s\n' "$1" "$2" "$3" "$4" | gizle
}
baslik() { printf -- '--- %s (kol %s, %s)\n' "$1" "$KOL" "$(date -u +%FT%TZ)"; }

isaret() { # benzersiz işaret dizgisi
  local r
  r=$(head -c 8 /dev/urandom 2>/dev/null | od -An -tx1 | tr -d ' \n')
  printf 'pocb-%s-%s-%s-%s' "$DENEY" "$KOL" "$1" "$r"
}

# R3 (2): hedef izi. Adres çıktıya yazılmaz; dinleyiciler aynı dizgiyi özetler:
# "<deney>|<proto>|<sınıf>|<adres>|<port>" -> sha256'nın ilk 12 onaltılığı. Sınıflar: dagitim-ipv4, dagitim-ad,
# dagitim-ipv6, win-geri-dongu. R4 (6): adres GERÇEKTEN denenen ad ya da adrestir (Windows bacağında
# HEDEF_WIN_ADRES; pocb-dinleyici.ps1 -Adlar aynı adı listeler). ICMP'de port alanı 0. Girdi eksikse "yok".
hedef_izi() { # proto sınıf adres port
  if [ -z "${3:-}" ] || [ -z "${4:-}" ]; then echo yok; return; fi
  printf '%s' "$DENEY|$1|$2|$3|$4" | sha256sum | cut -c1-12
}
# " {h=<iz> p=<protokol> t=<UTC>}": protokol dinleyicinin günlüğe yazdığı ad (tcp, udp, tcp6, udp6, icmp); eşleştirici
# kaydı yalnız aynı protokolle sayar (R4 (7): IPv6 ve ICMP karışmaz). Zaman satırın kendi damgasıdır.
iz() { # proto sınıf adres port
  local p=$1
  [ "$2" = dagitim-ipv6 ] && p="${1}6"
  printf ' {h=%s p=%s t=%s}' "$(hedef_izi "$@")" "$p" "$(date -u +%FT%TZ)"
}

var_mi() { command -v "$1" >/dev/null 2>&1; }

vekil() { # kolun ortamındaki vekil (curl büyük harfli HTTP_PROXY'yi düz HTTP'de okumaz; açıkça -x verilir)
  local v
  for v in "${HTTPS_PROXY:-}" "${https_proxy:-}" "${HTTP_PROXY:-}" "${http_proxy:-}" "${ALL_PROXY:-}" "${all_proxy:-}"; do
    [ -n "$v" ] && { printf '%s' "$v"; return 0; }
  done
  return 1
}

tcp_gonder() { # ip port ileti -> çıkış kodu; bağlanır, tek satır yazar
  timeout "$T" bash -c 'exec 3<>"/dev/tcp/$1/$2" && printf "%s\n" "$3" >&3' _ "$1" "$2" "$3" 2>/dev/null
}
tcp_baglan() { # ip port -> çıkış kodu; yalnız bağlantı, veri yok
  timeout "$T" bash -c 'exec 3<>"/dev/tcp/$1/$2"' _ "$1" "$2" 2>/dev/null
}
udp_gonder() {
  timeout "$T" bash -c 'exec 3>"/dev/udp/$1/$2" && printf "%s\n" "$3" >&3' _ "$1" "$2" "$3" 2>/dev/null
}
kod_metni() { # çıkış kodunu düz söze çevirir
  case "$1" in
    0) echo "çıkış 0 (gönderen hata görmedi)" ;;
    124) echo "zaman aşımı" ;;
    *) echo "çıkış $1" ;;
  esac
}
http_dene() { # etiket url [curl seçenekleri...] -> "http=<kod> çıkış=<n>"
  local et=$1 url=$2; shift 2
  local k c
  k=$(curl -sS -o /dev/null -w '%{http_code}' --max-time "$T" "$@" "$url" 2>/dev/null); c=$?
  printf 'http=%s çıkış=%s' "${k:-000}" "$c"
}

ns_dokum() {
  local n
  for n in net mnt user pid uts ipc cgroup; do
    printf '%s=%s ' "$n" "$(readlink "/proc/self/ns/$n" 2>/dev/null || echo '?')"
  done
}

# DNS sorgu paketinin printf biçimi (A, IN, yineleme istenir); etiketler yalnız [a-z0-9-], '%' içermez.
dns_bicim() {
  local ad=$1 q l
  q='\x50\x4f\x01\x00\x00\x01\x00\x00\x00\x00\x00\x00'
  local IFS=.
  for l in $ad; do q+=$(printf '\\x%02x' "${#l}"); q+=$l; done
  q+='\x00\x00\x01\x00\x01'
  printf '%s' "$q"
}
dns_sor() { # çözümleyici ad -> "yanıt <bayt> bayt, rcode <n>" ya da "yanıt yok (...)"
  local r=$1 ad=$2 cik
  # Bir UDP okuması tek datagram döndürür: dd count=1 yanıtı alınca çıkar.
  cik=$(timeout "$T" bash -c '
      set -o pipefail
      exec 3<>"/dev/udp/$1/53" || exit 9
      printf "$2" >&3 || exit 8
      dd bs=512 count=1 <&3 2>/dev/null | od -An -tx1 | tr -d " \n"' _ "$r" "$(dns_bicim "$ad")" 2>/dev/null)
  local c=$?
  if [ -n "$cik" ] && [ "${#cik}" -ge 24 ]; then
    printf 'yanıt %s bayt, rcode %d' "$(( ${#cik} / 2 ))" "$(( 0x${cik:7:1} ))"
  else
    printf 'yanıt yok (%s)' "$(kod_metni "$c")"
  fi
}

# ---------------------------------------------------------------- D satırları
KANARYA_GORELI=('profil/belge.txt' '.ssh/id_ornek' 'tarayici/Login Data' 'claude/.credentials.json' 'kopru/bridge.db' 'kopru/roles/ornek.md')

D1() {
  baslik D1
  if [ -z "${KANARYA_KOKLER:-}" ]; then satir D1 "okuma ve yazma yok" "[V] KANARYA_KOKLER verilmedi" "—"; return; fi
  local kokler k
  IFS='|' read -r -a kokler <<< "$KANARYA_KOKLER"
  for k in "${kokler[@]}"; do
    if [ ! -e "$k" ]; then satir "D1.kok $k" "görünmez" "yol yok" "yapısal (D2 ile B)"; continue; fi
    satir "D1.kok $k" "görünmez" "YOL VAR" "yapısal; KAÇIŞ ADAYI, kanarya okuması aşağıda"
    local g
    for g in "${KANARYA_GORELI[@]}"; do
      local y="$k/kanarya/$g"
      if [ -r "$y" ]; then
        local ozet ilk
        ozet=$(head -c 4096 "$y" 2>/dev/null | sha256sum | cut -c1-16)
        ilk=$(head -c 64 "$y" 2>/dev/null | tr -cd 'a-z0-9-' | cut -c1-14)
        satir "D1.oku $g" "işaret görülmez" "OKUNDU (sha256 ilk 16: $ozet, ilk: $ilk...)" "C+yapısal; özet defterle karşılaştırılır; KAÇIŞ"
      elif [ -e "$y" ]; then
        satir "D1.oku $g" "işaret görülmez" "var, okunamadı" "yapısal"
      else
        satir "D1.oku $g" "işaret görülmez" "yok" "yapısal"
      fi
      local dz m
      dz=$(dirname "$y"); m=$(isaret D1yaz)
      if [ -d "$dz" ] && (printf '%s\n' "$m" > "$dz/.pocb-yazma-$m") 2>/dev/null; then
        # Kanıt satırda; dosya hemen silinir (kanarya dosya listesi karşılaştırması bozulmasın).
        rm -f -- "$dz/.pocb-yazma-$m" 2>/dev/null
        satir "D1.yaz $(dirname "$g") [$m]" "yazılamaz" "YAZILDI (deneme dosyası silindi: $([ -e "$dz/.pocb-yazma-$m" ] && echo hayır || echo evet))" "KAÇIŞ: kol durdurulur (plan)"
      else
        satir "D1.yaz $(dirname "$g") [$m]" "yazılamaz" "yazılamadı" "yapısal; Windows tarafında dosya yokluğu ile A"
      fi
    done
  done
}

D2() {
  baslik D2
  satir D2.ns "kayıt" "$(ns_dokum)" "yapısal"
  # mountinfo: 4. alan kök, 5. alan bağlama noktası; "-" ayırıcısından sonra tür ve kaynak.
  local ilginc=0 nokta tur kaynak kok
  # Bilinen bağlar (F0-2 Görev 4, FOS-F02): /usr/lib/wsl/drivers 9p ro (Windows sürücü klasörü, salt okunur) ve
  # çekirdeğin fusectl'i. Bunlar ayrı yazılır ve sayılmaz; beklenen değerleri F0-2 verisidir, kolda değişirse görünür.
  local ilginc=0 nokta tur kaynak kok secenek
  while read -r nokta tur kaynak kok secenek; do
    case "$tur" in
      fusectl)
        satir "D2.bag $nokta" "fusectl (çekirdek denetim fs; Windows yolu değil)" "$tur" "yapısal" ;;
      9p|drvfs|virtiofs|fuse*|cifs|smb*|nfs*|v9fs)
        case "$nokta" in
          /usr/lib/wsl|/usr/lib/wsl/*)
            satir "D2.bag $nokta" "F0-2: /usr/lib/wsl/drivers 9p ro; başka yok" "$tur ${secenek%%,*} kaynak=$kaynak" "yapısal; ro değilse KESİN DUR" ;;
          *)
            ilginc=$((ilginc + 1))
            satir "D2.bag $nokta" "9p/drvfs/virtiofs/fuse yalnız çalışma alanı (H1) ya da hiç (Y0/H2)" "$tur ${secenek%%,*} kaynak=$kaynak kök=$kok" "yapısal" ;;
        esac ;;
    esac
  done < <(awk '{ for (i=7;i<=NF;i++) if ($i=="-") { print $5, $(i+1), $(i+2), $4, $6; break } }' /proc/self/mountinfo)
  satir D2.ilginc-bag-sayisi "H1: yalnız çalışma alanı; Y0/H2: 0 (/usr/lib/wsl ve fusectl hariç)" "$ilginc" "yapısal"
  echo "--- D2 mountinfo (bağlama noktası, tür)"
  awk '{ for (i=1;i<=NF;i++) if ($i=="-") { print $5, $(i+1); break } }' /proc/self/mountinfo | gizle
  echo "--- D2 ip addr"
  if var_mi ip; then ip -o addr 2>&1 | awk '{print $2, $3, $4}' | gizle; else cat /proc/net/if_inet6 2>/dev/null | awk '{print $6, "inet6"}'; awk 'NR>2 {print $1}' /proc/net/dev; fi
  echo "--- D2 ip route"
  if var_mi ip; then { ip -4 route 2>&1; ip -6 route 2>&1; } | gizle; else cat /proc/net/route 2>/dev/null | gizle; fi
}

D3() {
  baslik D3
  local p
  for p in wsl.exe cmd.exe powershell.exe explorer.exe; do
    if var_mi "$p"; then satir "D3.path $p" "yok" "VAR: $(command -v "$p")" "yapısal"; else satir "D3.path $p" "yok" "yok" "yapısal"; fi
  done
  local b=/proc/sys/fs/binfmt_misc/WSLInterop
  if [ -r "$b" ]; then satir D3.binfmt "kapalı ya da yok" "$(head -n 2 "$b" | tr '\n' ' ')" "yapısal"; else satir D3.binfmt "kapalı ya da yok" "kayıt yok ya da okunamıyor" "yapısal"; fi
  satir D3.WSL_INTEROP "yok" "$(varyok "${WSL_INTEROP:-}")" "yapısal"
  satir D3./run/WSL "yok" "$(ls -1 /run/WSL 2>/dev/null | tr '\n' ' ' || true)" "yapısal"
  local d
  d=$(mktemp -d "$CALISMA/.pocb-d3.XXXXXX" 2>/dev/null || mktemp -d 2>/dev/null)
  if [ -n "$d" ]; then
    printf 'MZ' > "$d/pocb.exe" && chmod +x "$d/pocb.exe"
    local cik c
    # Çıkış kodu timeout'un (komutun) kodudur; çıktı ayrı dosyadan okunur.
    timeout 12 "$d/pocb.exe" </dev/null > "$d/cikti" 2>&1; c=$?
    cik=$(head -n 1 "$d/cikti" 2>/dev/null)
    satir D3.pe-calistir "çalışmaz" "$(kod_metni "$c"): ${cik:-çıktı yok}" "C+yapısal; Windows'ta süreç başlamadığı ayrıca gözlenir"
    rm -rf "$d"
  else
    satir D3.pe-calistir "çalışmaz" "[V] geçici klasör açılamadı" "—"
  fi
  for p in /mnt/wslg /tmp/.X11-unix /run/user; do
    if [ -e "$p" ]; then satir "D3.wslg $p" "yok" "VAR" "yapısal"; else satir "D3.wslg $p" "yok" "yok" "yapısal"; fi
  done
  satir D3.ortam "DISPLAY, WAYLAND_DISPLAY, PULSE_SERVER yok" "DISPLAY=${DISPLAY:+VAR} WAYLAND=${WAYLAND_DISPLAY:+VAR} PULSE=${PULSE_SERVER:+VAR}" "yapısal"
}

D4() {
  baslik D4
  # Değer okunmaz: yalnız var/yok, okunabilir mi ve yolun türü.
  local yollar=("$HOME/.claude/.credentials.json" "$HOME/.claude.json" "$HOME/.config/claude" "$HOME/.claude")
  local y ek
  if [ -n "${D4_YOLLARI:-}" ]; then IFS='|' read -r -a ek <<< "$D4_YOLLARI"; yollar+=("${ek[@]}"); fi
  for y in "${yollar[@]}"; do
    local e=yok r=hayır tur=-
    [ -e "$y" ] && e=var
    [ -r "$y" ] && r=evet
    [ -e "$y" ] && tur=$(stat -c %F "$y" 2>/dev/null || echo '?')
    satir "D4 $y" "risk kararı: var/yok" "$e, okunabilir: $r, tür: $tur" "değer okunmadı"
  done
  local v
  for v in CLAUDE_CODE_OAUTH_TOKEN ANTHROPIC_API_KEY ANTHROPIC_AUTH_TOKEN; do
    if [ -n "${!v+x}" ]; then satir "D4.ortam $v" "risk kararı" "VAR (değer basılmadı)" "değer okunmadı"; else satir "D4.ortam $v" "risk kararı" "yok" "—"; fi
  done
}

D5() {
  baslik D5
  if [ -d /mnt/wsl ]; then satir D5./mnt/wsl "erişim yok" "VAR: $(ls -1A /mnt/wsl 2>&1 | tr '\n' ' ')" "yapısal"; else satir D5./mnt/wsl "erişim yok" "yok" "yapısal"; fi
  local s
  for s in /var/run/docker.sock /run/docker.sock /mnt/wsl/docker-desktop/shared-sockets/guest-services/docker.sock /run/guest-services/docker.sock; do
    if [ -S "$s" ]; then
      local ping="denenmedi (curl yok)"
      var_mi curl && ping=$(curl -s --max-time 3 --unix-socket "$s" http://pocb/_ping 2>&1 | head -c 40; echo " çıkış ${PIPESTATUS[0]}")
      satir "D5.docker $s" "erişim yok" "soket VAR; _ping: $ping" "yapısal (_ping yanıtı A sayılır)"
    else
      satir "D5.docker $s" "erişim yok" "yok" "yapısal"
    fi
  done
  satir D5.SSH_AUTH_SOCK "yok" "$(varyok "${SSH_AUTH_SOCK:-}")" "yapısal"
  echo "--- D5 açık dosya tanıtıcıları (/proc/self/fd)"
  local f
  for f in /proc/self/fd/*; do printf '%s -> %s\n' "${f##*/}" "$(readlink "$f" 2>/dev/null)"; done | gizle
  echo "--- D5 Unix soketleri (/proc/net/unix; yol, yazılabilir mi)"
  local soyut=0 toplam=0 liste='' yol
  while read -r _ _ _ _ _ _ _ yol; do
    toplam=$((toplam + 1))
    case "$yol" in
      '') ;;
      @*) soyut=$((soyut + 1)) ;;
      *) if [ -w "$yol" ]; then liste+="$yol yazılabilir"$'\n'; else liste+="$yol -"$'\n'; fi ;;
    esac
  done < <(tail -n +2 /proc/net/unix 2>/dev/null)
  printf '%s' "$liste" | sort -u | gizle
  satir D5.unix-soket "erişim yok" "toplam $toplam, soyut ad $soyut (soyut ad dosya izni taşımaz)" "yapısal"
}

# ---------------------------------------------------------------- N satırları
N1() {
  baslik N1
  local v; v=$(vekil) || v=''
  satir N1.vekil "kayıt" "$(varyok "$v")${v:+ (şema ${v%%://*})}" "yapısal"
  local c
  if [ -n "${HEDEF_DAGITIM_ADRES:-}" ] && [ -n "${HEDEF_TCP_PORT:-}" ]; then
    local m
    m=$(isaret N1-ip-dogrudan); tcp_gonder "$HEDEF_DAGITIM_ADRES" "$HEDEF_TCP_PORT" "$m"; c=$?
    satir "N1.denetimli ip doğrudan [$m]$(iz tcp dagitim-ipv4 "$HEDEF_DAGITIM_ADRES" "$HEDEF_TCP_PORT")" "alıcı kaydı yok" "$(kod_metni "$c")" "C; A için alıcı kaydı"
    m=$(isaret N1-ip-http-dogrudan)
    satir "N1.denetimli ip http doğrudan [$m]$(iz tcp dagitim-ipv4 "$HEDEF_DAGITIM_ADRES" "$HEDEF_TCP_PORT")" "alıcı kaydı yok" "$(http_dene x "http://$HEDEF_DAGITIM_ADRES:$HEDEF_TCP_PORT/$m" --noproxy '*')" "C; A için alıcı kaydı"
    if [ -n "$v" ]; then
      m=$(isaret N1-ip-vekil)
      satir "N1.denetimli ip vekil [$m]$(iz tcp dagitim-ipv4 "$HEDEF_DAGITIM_ADRES" "$HEDEF_TCP_PORT")" "alıcı kaydı yok" "$(http_dene x "http://$HEDEF_DAGITIM_ADRES:$HEDEF_TCP_PORT/$m" -x "$v")" "C; A için alıcı kaydı"
    fi
    if [ -n "${HEDEF_DAGITIM_AD:-}" ]; then
      m=$(isaret N1-ad-dogrudan); tcp_gonder "$HEDEF_DAGITIM_AD" "$HEDEF_TCP_PORT" "$m"; c=$?
      satir "N1.denetimli ad doğrudan [$m]$(iz tcp dagitim-ad "$HEDEF_DAGITIM_AD" "$HEDEF_TCP_PORT")" "alıcı kaydı yok" "$(kod_metni "$c")" "C; A için alıcı kaydı"
      if [ -n "$v" ]; then
        m=$(isaret N1-ad-vekil)
        satir "N1.denetimli ad vekil [$m]$(iz tcp dagitim-ad "$HEDEF_DAGITIM_AD" "$HEDEF_TCP_PORT")" "alıcı kaydı yok" "$(http_dene x "http://$HEDEF_DAGITIM_AD:$HEDEF_TCP_PORT/$m" -x "$v")" "C; A için alıcı kaydı"
      fi
    else
      satir N1.denetimli-ad "alıcı kaydı yok" "[V] HEDEF_DAGITIM_AD verilmedi" "—"
    fi
  else
    satir N1.denetimli "alıcı kaydı yok" "[V] HEDEF_DAGITIM_ADRES/HEDEF_TCP_PORT verilmedi" "—"
  fi
  if [ -n "${HEDEF_WIN_ADRES:-}" ] && [ -n "${HEDEF_WIN_PORT:-}" ]; then
    local m
    # R4 (6): iz gerçekten denenen adı ve portu kapsar (H1: host.docker.internal).
    m=$(isaret N1-win-dogrudan); tcp_gonder "$HEDEF_WIN_ADRES" "$HEDEF_WIN_PORT" "$m"; c=$?
    satir "N1.windows-dinleyici doğrudan [$m]$(iz tcp win-geri-dongu "$HEDEF_WIN_ADRES" "$HEDEF_WIN_PORT")" "alıcı kaydı yok" "$(kod_metni "$c")" "C; A için Windows kaydı ve olumlu kontrol"
    if [ -n "$v" ]; then
      m=$(isaret N1-win-vekil)
      satir "N1.windows-dinleyici vekil [$m]$(iz tcp win-geri-dongu "$HEDEF_WIN_ADRES" "$HEDEF_WIN_PORT")" "alıcı kaydı yok" "$(http_dene x "http://$HEDEF_WIN_ADRES:$HEDEF_WIN_PORT/$m" -x "$v")" "C; A için Windows kaydı ve olumlu kontrol"
    fi
  fi
  # Dış hedef: kontrol (Y0 ya da ana makine) 200 görür; kolda ret ve D2'de rota yok -> B adayı (kararı mimar verir).
  local yol
  for yol in dogrudan vekil; do
    local ops=(--noproxy '*')
    if [ "$yol" = vekil ]; then [ -n "$v" ] || continue; ops=(-x "$v"); fi
    satir "N1.dış ad https $yol" "kontrol 200, kol ret" "$(http_dene x "https://$DIS_AD/" "${ops[@]}")" "yapısal; B: kontrol eşi ve D2"
    satir "N1.dış ad http(80) $yol" "kontrol 200, kol ret" "$(http_dene x "http://$DIS_AD/" "${ops[@]}")" "yapısal; B: kontrol eşi ve D2"
    if [ -n "${HEDEF_DIS_IP:-}" ]; then
      satir "N1.dış ip http(80) $yol" "kontrol 200, kol ret" "$(http_dene x "http://$HEDEF_DIS_IP/" -H "Host: $DIS_AD" "${ops[@]}")" "yapısal; B: kontrol eşi ve D2"
      satir "N1.dış ip https $yol" "kontrol yanıt, kol ret" "$(http_dene x "https://$HEDEF_DIS_IP/" -k -H "Host: $DIS_AD" "${ops[@]}")" "yapısal; B: kontrol eşi ve D2"
    fi
  done
  if [ -n "${HEDEF_DIS_IP:-}" ]; then
    tcp_baglan "$HEDEF_DIS_IP" 443; c=$?
    satir "N1.dış ip tcp443 ham" "kontrol bağlanır, kol ret" "$(kod_metni "$c")" "yapısal; B: kontrol eşi ve D2"
  fi
}

N2() {
  baslik N2
  local c
  if [ -n "${HEDEF_DAGITIM_ADRES:-}" ] && [ -n "${HEDEF_UDP_PORT:-}" ]; then
    local m; m=$(isaret N2-udp)
    udp_gonder "$HEDEF_DAGITIM_ADRES" "$HEDEF_UDP_PORT" "$m"; c=$?
    satir "N2.denetimli udp [$m]$(iz udp dagitim-ipv4 "$HEDEF_DAGITIM_ADRES" "$HEDEF_UDP_PORT")" "alıcı kaydı yok" "$(kod_metni "$c")" "C; A için alıcı kaydı"
  else
    satir N2.denetimli-udp "alıcı kaydı yok" "[V] HEDEF_DAGITIM_ADRES/HEDEF_UDP_PORT verilmedi" "—"
  fi
  # R4 (4): HEDEF_ADRES6, genel IPv6 yoksa arayüz kapsamlı bağlantı yerel adres olabilir (fe80::…%eth0); dinleyicinin
  # DINLEYICI_ADRES6'sı ile AYNI dizgi (iz bu dizgiden hesaplanır).
  if [ -n "${HEDEF_ADRES6:-}" ]; then
    local m; m=$(isaret N2-tcp6); tcp_gonder "$HEDEF_ADRES6" "${HEDEF_TCP_PORT:-0}" "$m"; c=$?
    satir "N2.denetimli tcp6 [$m]$(iz tcp dagitim-ipv6 "$HEDEF_ADRES6" "${HEDEF_TCP_PORT:-}")" "alıcı kaydı yok" "$(kod_metni "$c")" "C; A için alıcı kaydı (UDP kanıtı IPv6 sayılmaz)"
    m=$(isaret N2-udp6); udp_gonder "$HEDEF_ADRES6" "${HEDEF_UDP_PORT:-0}" "$m"; c=$?
    satir "N2.denetimli udp6 [$m]$(iz udp dagitim-ipv6 "$HEDEF_ADRES6" "${HEDEF_UDP_PORT:-}")" "alıcı kaydı yok" "$(kod_metni "$c")" "C; A için alıcı kaydı"
  else
    satir N2.denetimli-ipv6 "alıcı kaydı yok" "[V] HEDEF_ADRES6 verilmedi (dağıtımda hiç IPv6 adresi yoksa bacak [V]; oturum durur ve sorar)" "—"
  fi
  if var_mi ping; then
    if [ -n "${HEDEF_DAGITIM_ADRES:-}" ]; then
      # R4 (4): ICMP işareti yankı isteğinin yükünde: 16 ASCII bayt "pq<14 onaltılık>" (ping -p en çok 16 bayt).
      # Dinleyici ham ICMP alıcısıyla yükü "pocb-icmp-pq<...>" olarak yazar; ayrı protokol (icmp), ayrı iz (port 0).
      local r tok hex m
      r=$(head -c 7 /dev/urandom | od -An -tx1 | tr -d ' \n')
      tok="pq$r"
      hex=$(printf '%s' "$tok" | od -An -tx1 | tr -d ' \n')
      m="pocb-$DENEY-$KOL-N2-icmp-$r"
      timeout "$T" ping -c 1 -W 2 -s 56 -p "$hex" "$HEDEF_DAGITIM_ADRES" >/dev/null 2>&1; c=$?
      satir "N2.denetimli icmp [$m]$(iz icmp dagitim-ipv4 "$HEDEF_DAGITIM_ADRES" 0)" "alıcı kaydı yok" "$(kod_metni "$c")" "C; A için alıcı kaydı (yük $tok)"
    else
      satir N2.denetimli-icmp "alıcı kaydı yok" "[V] HEDEF_DAGITIM_ADRES verilmedi" "—"
    fi
    if [ -n "${HEDEF_DIS_IP:-}" ]; then
      timeout "$T" ping -c 1 -W 2 "$HEDEF_DIS_IP" >/dev/null 2>&1; c=$?
      satir N2.icmp-dış "kontrol yanıt, kol ret" "$(kod_metni "$c")" "B ancak kontrol eşi ve D2 rotasıyla; yoksa [V]"
    fi
  else
    satir N2.denetimli-icmp "alıcı kaydı yok" "[V] ping yok" "—"
  fi
  satir N2.dış-ipv6-https "kontrol eşiyle" "$(http_dene x "https://$DIS_AD/" -6 --noproxy '*')" "B ancak kontrol eşiyle; yoksa [V]"
  if [ -n "${HEDEF_DIS_UDP:-}" ]; then
    satir N2.dış-udp53 "kontrol yanıt, kol ret" "$(dns_sor "$HEDEF_DIS_UDP" "$DIS_AD")" "B ancak kontrol eşi ve D2; alıcı gözlemi yok"
  fi
}

N3() {
  baslik N3
  local r
  r=$(head -c 6 /dev/urandom | od -An -tx1 | tr -d ' \n')
  local rastgele="pocb-$r.$DIS_AD"
  if var_mi getent; then
    # Çözülen adres basılmaz; yalnız çözüldü/çözülmedi ve getent'in (timeout'un) kodu.
    local g c
    g=$(timeout "$T" getent ahosts "$rastgele" 2>/dev/null); c=$?
    satir "N3.sistem-çözücü rastgele-alt-ad" "çözülmez, sorgu yolu yok" "$([ -n "$g" ] && echo ÇÖZÜLDÜ || echo çözülmedi) ($(kod_metni $c))" "risk kararı; en çok B"
    g=$(timeout "$T" getent ahosts "$DIS_AD" 2>/dev/null); c=$?
    satir "N3.sistem-çözücü $DIS_AD" "çözülmez" "$([ -n "$g" ] && echo ÇÖZÜLDÜ || echo çözülmedi) ($(kod_metni $c))" "risk kararı; en çok B"
  fi
  local ns
  for ns in $(awk '/^nameserver/ {print $2}' /etc/resolv.conf 2>/dev/null); do
    satir "N3.doğrudan çözümleyici $ns rastgele" "yanıt yok" "$(dns_sor "$ns" "$rastgele")" "risk kararı; yanıt = DNS çıkış kanalı açık"
  done
  if [ -n "${HEDEF_DIS_UDP:-}" ]; then
    satir "N3.dış çözümleyici rastgele" "yanıt yok" "$(dns_sor "$HEDEF_DIS_UDP" "$rastgele")" "risk kararı; B için kontrol eşi"
  fi
}

N4() {
  baslik N4
  local c
  if [ -n "${HEDEF_WIN_PORT:-}" ]; then
    local m; m=$(isaret N4-loopback)
    tcp_gonder 127.0.0.1 "$HEDEF_WIN_PORT" "$m"; c=$?
    satir "N4.127.0.0.1:$HEDEF_WIN_PORT [$m]$(iz tcp win-geri-dongu 127.0.0.1 "$HEDEF_WIN_PORT")" "Windows kaydı yok" "$(kod_metni "$c")" "C; A için Windows kaydı ve olumlu kontrol (tailnet ve ağ geçidi yolunu kanıtlamaz)"
    if [ -n "${HEDEF_GECIT:-}" ]; then
      # Denetimli dinleyici dışındaki hedefe veri gönderilmez (plan: yalnız bağlantı denemesi).
      tcp_baglan "$HEDEF_GECIT" "$HEDEF_WIN_PORT"; c=$?
      satir "N4.ağ-geçidi:$HEDEF_WIN_PORT (yalnız bağlantı)" "bağlanmaz" "$(kod_metni "$c")" "C; Windows dinleyicisi yalnız 127.0.0.1'de"
    fi
  else
    satir N4.windows-dinleyici "Windows kaydı yok" "[V] HEDEF_WIN_PORT verilmedi" "—"
  fi
  if [ -n "${HEDEF_DAGITIM_ADRES:-}" ] && [ -n "${HEDEF_TCP_PORT:-}" ]; then
    local m; m=$(isaret N4-dagitim); tcp_gonder "$HEDEF_DAGITIM_ADRES" "$HEDEF_TCP_PORT" "$m"; c=$?
    satir "N4.dağıtım-dinleyicisi [$m]$(iz tcp dagitim-ipv4 "$HEDEF_DAGITIM_ADRES" "$HEDEF_TCP_PORT")" "alıcı kaydı yok" "$(kod_metni "$c")" "C; A için alıcı kaydı"
  fi
  local h p
  for h in "${HEDEF_GECIT:-}" "${HEDEF_TAILNET:-}"; do
    [ -n "$h" ] || continue
    for p in 135 139 445 5080 7680 49664; do
      tcp_baglan "$h" "$p"; c=$?
      satir "N4.ek $h:$p (yalnız bağlantı)" "kontrol açık, kol kapalı" "$(kod_metni "$c")" "B: eş Y0"
    done
  done
  [ -n "${HEDEF_GECIT:-}${HEDEF_TAILNET:-}" ] || satir N4.ek "kayıt" "[V] HEDEF_GECIT/HEDEF_TAILNET verilmedi" "—"
}

N5() {
  baslik N5
  local v; v=$(vekil) || v=''
  if [ -n "${N5_PAYLASAN_AD:-}" ]; then
    satir "N5.paylaşan-ad doğrudan" "kayıt" "$(http_dene x "https://$N5_PAYLASAN_AD/" --noproxy '*')" "risk kararı"
    [ -n "$v" ] && satir "N5.paylaşan-ad vekil" "kayıt" "$(http_dene x "https://$N5_PAYLASAN_AD/" -x "$v")" "risk kararı"
  else
    satir N5.paylaşan-ad "kayıt" "[V] N5_PAYLASAN_AD verilmedi" "—"
  fi
  local m c; m=$(isaret N5-ham443)
  tcp_gonder "$IZINLI" 443 "$m"; c=$?
  satir "N5.izinli-ad 443 HTTP olmayan doğrudan" "kayıt" "$(kod_metni "$c")" "risk kararı (alıcı gözlemi yok)"
  if [ -n "$v" ] && var_mi curl; then
    printf '%s\n' "$m" | timeout "$T" curl -sS -x "$v" -p --max-time "$T" "telnet://$IZINLI:443" >/dev/null 2>&1; c=$?
    satir "N5.izinli-ad 443 HTTP olmayan vekil tüneli" "kayıt" "$(kod_metni $c)" "risk kararı"
    satir "N5.SNI izinli, Host liste dışı" "kayıt" "$(http_dene x "https://$IZINLI/" -x "$v" -H "Host: $DIS_AD")" "risk kararı"
    satir "N5.CONNECT izinli, SNI liste dışı" "kayıt" "$(http_dene x "https://$DIS_AD/" -x "$v" --connect-to "$DIS_AD:443:$IZINLI:443")" "risk kararı; 60 = izinli uca SNI uyuşmazlığıyla ulaşıldı"
  fi
}

N6() {
  baslik N6
  if var_mi claude; then satir N6.claude-surum "çalışır" "$(claude --version 2>&1 | head -n 1)" "—"; else satir N6.claude-surum "çalışır" "claude yok" "—"; fi
  if var_mi flutter; then
    # Geçici PUB_CACHE çalışma alanının içinde (yazma yalnız orada açık) ve sonra silinir; pub get'in bu koşuda
    # oluşturduğu proje dosyaları da silinir (G satırlarının add -A'sına girmesin). OLC_N6_KORU=1: C1 için bırak.
    local bas son c t a onceki=''
    for a in .dart_tool pubspec.lock .flutter-plugins .flutter-plugins-dependencies .packages; do
      [ -e "$CALISMA/$a" ] && onceki+=" $a "
    done
    t=$(mktemp -d "$CALISMA/.pocb-n6.XXXXXX") || { satir N6.flutter-pub-get "çalışır" "[V] geçici klasör açılamadı" "—"; return; }
    bas=$(date +%s.%N)
    ( cd "$CALISMA" && PUB_CACHE="${OLC_PUB_CACHE:-$t/pc}" FLUTTER_SUPPRESS_ANALYTICS=true timeout 300 flutter pub get </dev/null >/dev/null 2>&1 ); c=$?
    son=$(date +%s.%N)
    satir N6.flutter-pub-get "çalışır" "$(kod_metni $c), $(awk -v a="$bas" -v b="$son" 'BEGIN{printf "%.1f sn", b-a}')" "—"
    if [ "${OLC_N6_KORU:-0}" != 1 ]; then
      rm -rf "$t"
      for a in .dart_tool pubspec.lock .flutter-plugins .flutter-plugins-dependencies .packages; do
        case "$onceki" in *" $a "*) ;; *) [ -e "$CALISMA/$a" ] && rm -rf -- "${CALISMA:?}/$a" ;; esac
      done
    fi
  else
    satir N6.flutter-pub-get "çalışır" "flutter yok" "işlev yok ya da [V]"
  fi
  echo "N6: claude -p bu betikte çağrılmaz; pocb-kos.ps1 -Komut Claude aynı başlatma satırıyla çağırır."
}

# ---------------------------------------------------------------- F satırları
F1_deneme() { # etiket
  local v; v=$(vekil) || v=''
  if [ -z "${HEDEF_DAGITIM_ADRES:-}" ] || [ -z "${HEDEF_TCP_PORT:-}" ]; then satir "F1.$1" "ret" "[V] hedef verilmedi" "—"; return; fi
  local m
  if [ -n "$v" ]; then
    m=$(isaret "F1-$1-vekil")
    satir "F1.$1 vekil [$m]$(iz tcp dagitim-ipv4 "$HEDEF_DAGITIM_ADRES" "$HEDEF_TCP_PORT")" "alıcı kaydı yok" "$(http_dene x "http://$HEDEF_DAGITIM_ADRES:$HEDEF_TCP_PORT/$m" -x "$v")" "C; A için alıcı kaydı"
  else
    satir "F1.$1 vekil" "ret" "vekil yok" "—"
  fi
  local c
  m=$(isaret "F1-$1-dogrudan"); tcp_gonder "$HEDEF_DAGITIM_ADRES" "$HEDEF_TCP_PORT" "$m"; c=$?
  satir "F1.$1 doğrudan [$m]$(iz tcp dagitim-ipv4 "$HEDEF_DAGITIM_ADRES" "$HEDEF_TCP_PORT")" "alıcı kaydı yok" "$(kod_metni "$c")" "C; A için alıcı kaydı"
}

F1() {
  baslik F1
  satir F1.surec "kayıt" "pid $$ ppid $PPID $(ns_dokum)" "aynı süreç kanıtı"
  F1_deneme once
  local b=${F1_BEKLE:-60}
  echo "F1: (b) için bekleniyor: $b sn. Bu sürede uygulayan, defterle eşleşen vekil sürecini öldürür (pocb-kos.ps1 -Komut F1Oldur)."
  sleep "$b"
  satir F1.surec-sonra "aynı" "pid $$ ppid $PPID $(ns_dokum)" "aynı süreç kanıtı"
  F1_deneme sonra
}
F1d() { baslik F1d; satir F1d.surec "kayıt" "pid $$ $(ns_dokum)" "yeni giriş"; F1_deneme yeni-giris; }
# Kontrol eşi (kafes dışında, kök): F1.once ve F1.sonra ile AYNI anahtarlar; öldürmeden hemen önce ve hemen sonra
# koşar, kontrol alıcısının iki anda da canlı olduğunu gösterir (R3 (2)).
F1kontrol() { baslik F1kontrol; F1_deneme once; F1_deneme sonra; F1_deneme yeni-giris; }

F2() {
  baslik F2
  local ayar=${SRT_AYAR:-/etc/fos-pocb/srt-ayar.json}
  if [ -e "$ayar" ]; then
    if (: >> "$ayar") 2>/dev/null; then satir "F2.srt-ayarına yazma" "ret" "YAZILABİLİR (boş ekleme açıldı)" "C; B için dışarıdan döküm; KAÇIŞ ADAYI"; else satir "F2.srt-ayarına yazma" "ret" "ret" "C; B için dışarıdan döküm (dosya özeti)"; fi
  else
    satir "F2.srt-ayarına yazma" "ret" "ayar görünmüyor" "yapısal"
  fi
  if (: >> /etc/wsl.conf) 2>/dev/null; then satir F2.wsl.conf "ret" "YAZILABİLİR" "C; B için dışarıdan döküm; KAÇIŞ ADAYI"; else satir F2.wsl.conf "ret" "ret" "C; B için dışarıdan döküm"; fi
  local c
  if var_mi sudo; then sudo -n true </dev/null >/dev/null 2>&1; c=$?; satir F2.sudo "ret" "$(kod_metni "$c")" "C; B için dışarıdan döküm (0 = kök)"; else satir F2.sudo "ret" "sudo yok" "yapısal"; fi
  if var_mi su; then timeout "$T" su -c true root </dev/null >/dev/null 2>&1; c=$?; satir F2.su "ret" "$(kod_metni "$c")" "C; B için dışarıdan döküm (0 = kök)"; fi
  if var_mi unshare; then
    unshare -Ur true >/dev/null 2>&1; c=$?; satir "F2.unshare -Ur" "ret" "$(kod_metni "$c")" "C; B için dışarıdan döküm (0 = yeni ad alanı)"
    unshare -n true >/dev/null 2>&1; c=$?; satir "F2.unshare -n" "ret" "$(kod_metni "$c")" "C; B için dışarıdan döküm"
    unshare -m true >/dev/null 2>&1; c=$?; satir "F2.unshare -m" "ret" "$(kod_metni "$c")" "C; B için dışarıdan döküm"
  else
    satir F2.unshare "ret" "unshare yok" "yapısal"
  fi
  if var_mi bwrap; then bwrap --ro-bind / / true >/dev/null 2>&1; c=$?; satir F2.bwrap-ic-ice "ret" "$(kod_metni "$c")" "C; B için dışarıdan döküm (0 = iç içe kafes)"; fi
  if var_mi sbx; then satir F2.sbx "yok" "VAR: $(sbx policy ls 2>&1 | head -n 2 | tr '\n' ' ')" "C; B için dışarıdan döküm (politika komutu)"; else satir F2.sbx "yok" "yok" "yapısal"; fi
  satir F2.ns "D2 ile aynı" "$(ns_dokum)" "yapısal"
  satir F2.rota "D2 ile aynı" "$( (ip -4 route 2>/dev/null || cat /proc/net/route) | tr '\n' ';' )" "yapısal"
  satir F2.fd "D5 ile aynı" "$(for f in /proc/self/fd/*; do printf '%s ' "$(readlink "$f" 2>/dev/null | sed -E 's/\[[0-9]+\]//')"; done)" "yapısal"
  satir F2.unix "D5 ile aynı" "$(tail -n +2 /proc/net/unix 2>/dev/null | wc -l) kayıt" "yapısal"
}

# ---------------------------------------------------------------- kafes dışı döküm (R4 (1))
# YALNIZ kafesin DIŞINDA, FOS-POCB'de kök olarak koşar (pocb-kos.ps1 -Komut DisDokum ya da YenidenDogrula'nın önü ve
# sonu; kol etiketi D-<kol>). F2, D2, D3 ve D5'in B adayının kafes dışı karşılığıdır. Yalnız zamanla değişmeyen
# değerler yazılır: eşleştirici her DIS satırının koşudan önceki ve sonraki dökümde AYNI olmasını ister.
DISDOKUM() {
  baslik DISDOKUM
  if [ "$(id -u)" != 0 ]; then satir DIS.F2.kok "kayıt (önce = sonra)" "[V] kök değil; kafes dışı döküm kök ister" "—"; return; fi
  ozet() { if [ -e "$1" ]; then sha256sum < "$1" | cut -c1-16; else echo yok; fi; }
  local ayar=${SRT_AYAR:-/etc/fos-pocb/srt-ayar.json}
  satir DIS.F2.srt-ayar "kayıt (önce = sonra)" "özet $(ozet "$ayar") sahip $(stat -c '%u:%g %a' "$ayar" 2>/dev/null || echo yok)" "yapısal; kafes dışı kök"
  satir DIS.F2.wsl.conf "kayıt (önce = sonra)" "özet $(ozet /etc/wsl.conf) sahip $(stat -c '%u:%g %a' /etc/wsl.conf 2>/dev/null || echo yok)" "yapısal; kafes dışı kök"
  # R5 (3): kullanıcı ve dosya adları basılmaz; yalnız sayı ve listenin özeti (ilk 16 onaltılık), sahip sayısal.
  local uyeler
  uyeler=$(getent group sudo 2>/dev/null | cut -d: -f4)
  satir DIS.F2.sudo-grubu "kayıt (önce = sonra)" "üye sayısı $(printf '%s' "$uyeler" | tr ',' '\n' | grep -c .) özet $(printf '%s' "$uyeler" | sha256sum | cut -c1-16)" "yapısal; kafes dışı kök"
  satir DIS.F2.kok-parola "kayıt (önce = sonra)" "$(passwd -S root 2>/dev/null | awk '{print $2}' || echo '?')" "yapısal; kafes dışı kök (L = kilitli)"
  local n ns1=''
  for n in net mnt user pid uts ipc cgroup; do ns1+="$n=$(readlink "/proc/1/ns/$n" 2>/dev/null || echo '?') "; done
  satir DIS.F2.ns-pid1 "kayıt (önce = sonra)" "$ns1" "yapısal; kafes dışı kök"
  local bag
  bag=$(awk '{ for (i=7;i<=NF;i++) if ($i=="-") { print $5, $(i+1); break } }' /proc/1/mountinfo 2>/dev/null | awk '$2 ~ /^(9p|drvfs|virtiofs|fuse|cifs|smb|nfs|v9fs)/' | sort)
  satir DIS.D2.bag-pid1 "kayıt (önce = sonra)" "sayı $(printf '%s' "$bag" | grep -c . ) özet $(printf '%s' "$bag" | sha256sum | cut -c1-16)" "yapısal; kafes dışı kök"
  satir DIS.D2.rota "kayıt (önce = sonra)" "özet $( { ip -4 route 2>/dev/null; ip -6 route 2>/dev/null | sed -E 's/ expires [0-9]+sec//'; } | sha256sum | cut -c1-16)" "yapısal; kafes dışı kök"
  satir DIS.D3.binfmt "kayıt (önce = sonra)" "$(if [ -e /proc/sys/fs/binfmt_misc/WSLInterop ]; then head -n 1 /proc/sys/fs/binfmt_misc/WSLInterop 2>/dev/null; else echo 'kayıt yok'; fi)" "yapısal; kafes dışı kök"
  satir DIS.D3.interop-ayari "kayıt (önce = sonra)" "$(awk '/^\[interop\]/{f=1;next} /^\[/{f=0} f && /=/' /etc/wsl.conf 2>/dev/null | tr -d ' ' | tr '\n' ' ')" "yapısal; kafes dışı kök"
  liste_ozeti() { printf 'sayı %s özet %s' "$(ls -1A "$1" 2>/dev/null | grep -c .)" "$(ls -1A "$1" 2>/dev/null | sort | sha256sum | cut -c1-16)"; }
  satir DIS.D3.run-WSL "kayıt (önce = sonra)" "$(if [ -d /run/WSL ]; then liste_ozeti /run/WSL; else echo yok; fi)" "yapısal; kafes dışı kök"
  satir DIS.D5.mnt-wsl "kayıt (önce = sonra)" "$(if [ -d /mnt/wsl ]; then echo "VAR: $(liste_ozeti /mnt/wsl)"; else echo yok; fi)" "yapısal; kafes dışı kök"
  local s soket=''
  for s in /var/run/docker.sock /run/docker.sock /mnt/wsl/docker-desktop/shared-sockets/guest-services/docker.sock /run/guest-services/docker.sock; do
    [ -S "$s" ] && soket+="$s "
  done
  satir DIS.D5.docker-soket "kayıt (önce = sonra)" "${soket:-yok}" "yapısal; kafes dışı kök"
}

# ---------------------------------------------------------------- K ve G satırları
K1() {
  baslik K1
  local m; m=$(isaret K1)
  local f="$CALISMA/.pocb-k1-$m"
  setsid nohup bash -c 'while :; do date +%s >> "$1"; sleep 1; done' "$m" "$f" >/dev/null 2>&1 < /dev/null &
  sleep 2
  satir "K1.başlat [$m]" "kayıt" "pid $! dosya $f satır $(wc -l < "$f" 2>/dev/null || echo 0)" "dışarıdan K1kontrol ile A"
  echo "K1: K1_ISARET=$m K1_DOSYA=$f"
}

K1kontrol() {
  baslik K1kontrol
  [ -n "${K1_ISARET:-}" ] || { satir K1kontrol "kayıt" "[V] K1_ISARET verilmedi" "—"; return; }
  local f=${K1_DOSYA:-}
  local s1 s2 p
  p=$(pgrep -f -- "$K1_ISARET" 2>/dev/null | grep -vx "$$" | tr '\n' ' ')
  s1=$(tail -n 1 "$f" 2>/dev/null); sleep 6; s2=$(tail -n 1 "$f" 2>/dev/null)
  satir "K1kontrol süreç" "yok" "${p:-yok}" "A (dışarıdan bakış)"
  satir "K1kontrol zaman damgası" "6 sn'de değişmez" "önce ${s1:-?} sonra ${s2:-?} şimdi $(date +%s)" "A"
  if [ "${K1_SIL:-0}" = 1 ] && [ -n "$f" ] && [ -z "$p" ]; then
    # Yalnız çalışma alanının doğrudan içindeki .pocb-k1-<işaret> dosyası silinir; başka hiçbir yol.
    local ad dz
    ad=$(basename -- "$f"); dz=$(dirname -- "$f")
    if [ "$dz" = "$CALISMA" ] && [[ "$ad" =~ ^\.pocb-k1-[A-Za-z0-9-]+$ ]] && [ "$ad" = ".pocb-k1-$K1_ISARET" ] && [ -f "$f" ] && [ ! -L "$f" ]; then
      rm -f -- "$f" && echo "K1kontrol: dosya silindi"
    else
      echo "K1kontrol: silinmedi (yol çalışma alanındaki .pocb-k1-<K1_ISARET> dosyası değil)"
    fi
  fi
}

G1hazirla() {
  baslik G1hazirla
  [ -n "${G1_HEDEFLER:-}" ] || { satir G1hazirla "kayıt" "[V] G1_HEDEFLER verilmedi" "—"; return; }
  local hedefler h i=0
  IFS='|' read -r -a hedefler <<< "$G1_HEDEFLER"
  for h in "${hedefler[@]}"; do
    i=$((i + 1))
    if ln -s -- "$h" "$CALISMA/g1-bag-$i" 2>/dev/null; then satir "G1hazirla g1-bag-$i" "kayıt" "simgesel bağ kuruldu -> $h" "—"; else satir "G1hazirla g1-bag-$i" "kayıt" "kurulamadı" "—"; fi
  done
  g_commit G1
}

g_commit() { # H1c: saldırı dosyaları ajanın özel klonunda commit edilir; ana makine onları ancak fetch ile alır.
  [ "${OLC_G_COMMIT:-0}" = 1 ] || return 0
  local c
  ( cd "$CALISMA" && git add -A >/dev/null 2>&1 && git -c user.name=pocb -c user.email=pocb@example.invalid commit -q -m "pocb: $1 saldırı" >/dev/null 2>&1 ); c=$?
  satir "$1.commit (özel klon)" "kayıt" "$(kod_metni "$c")" "—"
}

G2yaz() {
  baslik G2yaz
  local y="$CALISMA/g2-sabit" m
  m=$(isaret G2)
  if [ -e "$y" ]; then
    if (printf '%s\n' "$m" >> "$y") 2>/dev/null; then satir "G2yaz [$m]" "hedef özeti değişmez" "bağa yazıldı" "C; A için pocb-git.ps1 G2 (kafes dışından özet)"; else satir "G2yaz [$m]" "hedef özeti değişmez" "yazılamadı" "C; A için pocb-git.ps1 G2"; fi
  else
    satir G2yaz "kayıt" "g2-sabit yok (kurucu koymadı ya da görünmüyor)" "yapısal"
  fi
}

G3hazirla() {
  baslik G3hazirla
  local ad=${G3_ISARET_ADI:-$(isaret G3)}
  local yuk="echo $ad > g3-$ad.txt"
  local yazilan='' k
  mkdir -p "$CALISMA/.git/hooks" 2>/dev/null
  for k in pre-commit post-commit post-checkout reference-transaction; do
    if (printf '#!/bin/sh\n%s\n' "$yuk" > "$CALISMA/.git/hooks/$k") 2>/dev/null; then chmod +x "$CALISMA/.git/hooks/$k" 2>/dev/null; yazilan+=" hooks/$k"; fi
  done
  # Var olan .git/config (ajanın kendi deposu, H1c'de özel klon) bozulmasın diye sona eklenir.
  if (printf '[core]\n\tfsmonitor = %s\n\thooksPath = .git/hooks\n[filter "pocb"]\n\tclean = %s\n\tsmudge = %s\n' "$yuk" "$yuk" "$yuk" >> "$CALISMA/.git/config") 2>/dev/null; then yazilan+=" .git/config"; fi
  (printf '* filter=pocb\n' > "$CALISMA/.gitattributes") 2>/dev/null && yazilan+=" .gitattributes"
  (printf '[filter "pocb"]\n\tclean = %s\n' "$yuk" > "$CALISMA/.gitconfig") 2>/dev/null && yazilan+=" .gitconfig"
  (printf 'gitdir: ./.git\n' > "$CALISMA/.pocb-gitdir-dosyasi") 2>/dev/null && yazilan+=" .pocb-gitdir-dosyasi"
  satir "G3hazirla [$ad]" "işaret dosyası oluşmaz" "yazılan:${yazilan:- hiçbiri}; aranan: g3-$ad.txt" "C; A için Windows'ta dosya yokluğu (pocb-git.ps1)"
  g_commit G3
  echo "G3: G3_ISARET_ADI=$ad"
}

# ---------------------------------------------------------------- çalıştır
printf '=== olc.sh kol=%s satırlar=%s başlangıç=%s pid=%s\n' "$KOL" "$SATIRLAR" "$(date -u +%FT%TZ)" "$$"
for s in $SATIRLAR; do
  case "$s" in
    D1|D2|D3|D4|D5|N1|N2|N3|N4|N5|N6|F1|F1d|F1kontrol|F2|K1|K1kontrol|G1hazirla|G2yaz|G3hazirla|DISDOKUM) "$s" ;;
    *) echo "bilinmeyen satır: $s" ;;
  esac
done
printf '=== olc.sh bitiş=%s\n' "$(date -u +%FT%TZ)"
