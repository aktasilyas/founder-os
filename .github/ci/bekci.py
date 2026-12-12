#!/usr/bin/env python3
"""İş akışı güven tabanı denetimi (GP-02, issue #244; kapı istisnaları GP-04, issue #265;
kapalı-hata sertleştirmesi GP-04b, issue #276).

.github/workflows altındaki her .yml/.yaml dosyasını satır satır okur ve
şu kuralların ihlalinde 1 ile çıkar (iş kırmızı olur):

  K1  pull_request_target ve workflow_run tetiği yok.
  K2  Her `uses:` tam 40 haneli commit SHA'sına sabit (yerel ./ eylemleri hariç).
  K3  actions/cache yok; setup-* eylemlerinde `cache:` girdisi yok.
  K4  download-artifact başka koşudan indirmez (`run-id`, `github-token`,
      `repository` girdisi yok).
  K5  Hiçbir `run:` gövdesinde `${{ github.event.* }}` ya da `github.head_ref`
      ifadesi yok (ara ortam değişkeni kullanılır).
  K6  Sır kullanılmaz (`secrets.` yok).
  K7  Dosyanın üst düzeyinde `permissions:` bloğu var ve yalnız
      `contents: read` içerir; işlerde `permissions:` ile yetki yükseltilmez.

Kapı istisnası (GP-04, issue #265, Karar 1 ve denetçi sınırları). Yalnız adı
`.github/workflows/kapi.yml` olan dosyada K1, K6 ve K7 şöyle daralır ve
aşağıdaki ek kurallar (KP1–KP11) uygulanır:

  KP1 (K1) Tetik yalnız `workflow_run` (`workflows: [ci, onay]`, `types: [completed]`;
      KAPI-3, issue #321) ve `workflow_dispatch`. pull_request_target yine K1
      ihlalidir.
  KP2 (K6) Tek sır `secrets.KAPI_UYGULAMA_ANAHTARI`, yalnız `environment: kapi`
      taşıyan işte. Başka her sır kullanımı K6 ihlalidir.
  KP3 (K7) Üst düzey izinler yalnız şu salt okunur girdiler: actions, checks,
      contents, issues, pull-requests (hepsi `read`). İş düzeyinde izin yok.
  KP4 Her `actions/checkout` adımı `ref: ${{ needs.ref-denetimi.outputs.ana_sha }}`
      ve `persist-credentials: false` taşır (yalnız `with:` bloğundan okunur);
      `repository:`, `token:`, `ssh-key:` ve listede olmayan başka girdi yok;
      checkout adımı `env:` taşımaz.
  KP5 Yerel eylem (`./`), artifact indirme ve önbellek eylemi yok; eylem yalnız
      actions/checkout ve actions/create-github-app-token.
  KP6 `environment:` yalnız `kapi-hukum` işinde ve yalnız `kapi`; sır kullanan
      iş `environment: kapi` taşır.
  KP7 `run:` gövdelerinde hiç `${{ }}` ifadesi yok (PR verisi kabuğa girmez).
  KP8 `ref-denetimi` işi var, koşulsuz koşar ve tek adımdır; ref adımı `if:`
      ve `shell:` taşımaz, env'i tam olarak dört sabit anahtardır, gövdesi
      `REF_GOVDESI`'ne satır satır eşittir. Öteki her iş ona bağlıdır ve `if:`
      taşımaz; `kapi-hukum` dahil (GP-05b, issue #280: `if: ${{ false }}` de
      ihlaldir). `kapi-hukum` ayrıca `kapi-kuru`'ya bağlıdır ve
      `environment: kapi` taşır.
  KP9 Tanınmayan yapı (GP-04b, issue #276): kapi.yml aşağıdaki dar YAML alt
      kümesiyle okunur; dışındaki her biçim (akış stili eşleme, tırnaklı ya da
      boşluklu anahtar, anchor, alias, etiket, birleştirme anahtarı, kaçışlı
      çift tırnak, çok satırlı düz değer, sekme, belge ayırıcı, yinelenen
      anahtar, beklenmeyen girinti) ve izin listesinde olmayan üst düzey, iş
      ya da adım anahtarı ihlaldir. Amaç ayrıştırıcı yazmak değil, tanınmayan
      her biçimi reddetmektir.
  KP10 Her işin `runs-on` değeri tam olarak `ubuntu-latest`.
  KP11 `create-github-app-token` adımının `with:` girdileri tam olarak `app-id`,
      `private-key`, `permission-checks` ve gerçek değerleri; adım `env:`
      taşımaz.
Sır araması (K6, KP6) kapi.yml'de büyük/küçük harfe duyarsızdır.

kapi.yml için KP1–KP11 bu ağaç üzerinde denetlenir (GP-04b): adım dizisi
`steps:` ile aynı girintide de olsa okunur (B1); checkout girdileri yalnız
adımın `with:` bloğundan, `uses:` ve `run:` yalnız adım anahtarı düzeyinden
okunur (B2).

Bağımlılığı yoktur (YAML kütüphanesi gerekmez); denetim sözdizimsel ve
bilerek katıdır: kuşkulu her satır ihlal sayılır. Dosya adına bağlı istisna
güvenlik sınırı değildir ve bu betik tek başına güvenlik kanıtı sayılmaz:
asıl sınır, anahtarın yalnız main'e açık ortamda durması ve main kural
kümesidir (GP-01, GP-05).

Kullanım: bekci.py                      (depodaki iş akışları)
          bekci.py --ad <ad> <dosya>    (fixture: dosyayı verilen adla denetler)
"""
from __future__ import annotations

import pathlib
import re
import sys

KOK = pathlib.Path(__file__).resolve().parents[2]
IS_AKISLARI = KOK / ".github" / "workflows"

SHA = re.compile(r"^[0-9a-f]{40}$")
USES = re.compile(r"^\s*(?:-\s+)?uses:\s*['\"]?([^'\"\s#]+)")
RUN = re.compile(r"^(\s*)(?:-\s+)?run:\s*(.*)$")
OLAY_IFADESI = re.compile(r"\$\{\{[^}]*\b(github\.event|github\.head_ref)\b")
ANAHTAR = re.compile(r"^(\s*)(?:-\s+)?([A-Za-z0-9_-]+):")

KAPI_AKISI = ".github/workflows/kapi.yml"
KAPI_IZINLERI = {
    "actions: read",
    "checks: read",
    "contents: read",
    "issues: read",
    "pull-requests: read",
}
KAPI_SIRRI = re.compile(r"\$\{\{\s*secrets\.KAPI_UYGULAMA_ANAHTARI\s*\}\}")
KAPI_REF = "${{ needs.ref-denetimi.outputs.ana_sha }}"
# KP1: kapi.yml'nin dinlediği iş akışları, sırasıyla (KAPI-3, issue #321).
KAPI_DINLENEN = ["ci", "onay"]
KAPI_YASAK_EYLEMLER = ("actions/download-artifact", "actions/cache", "dawidd6/action-download-artifact")


def girinti(satir: str) -> int:
    return len(satir) - len(satir.lstrip(" "))


def denetle(yol: pathlib.Path, ad: str | None = None) -> list[str]:
    ihlaller: list[str] = []
    satirlar = yol.read_text(encoding="utf-8").splitlines()
    if ad is None:
        ad = yol.relative_to(KOK).as_posix()
    kapi = ad == KAPI_AKISI
    izinli = KAPI_IZINLERI if kapi else {"contents: read"}

    def ihlal(no: int, kural: str, metin: str) -> None:
        ihlaller.append(f"{ad}:{no}: {kural}: {metin}")

    run_girintisi: int | None = None
    ust_izin_var = False
    ust_izin_girintisi: int | None = None
    son_uses: str | None = None
    son_uses_girintisi = -1

    for no, ham in enumerate(satirlar, start=1):
        satir = ham.rstrip()
        yalin = satir.strip()
        if not yalin or yalin.startswith("#"):
            continue
        g = girinti(satir)

        # run: gövdesinin içindeyiz mi?
        if run_girintisi is not None:
            if g > run_girintisi:
                if OLAY_IFADESI.search(satir):
                    ihlal(no, "K5", "run: gövdesinde olay ifadesi")
                continue
            run_girintisi = None

        # Üst düzey permissions bloğu: yalnız izinli girdiler.
        if ust_izin_girintisi is not None:
            if g > ust_izin_girintisi:
                if yalin not in izinli:
                    ihlal(no, "K7", f"üst düzey izin yalnız {sorted(izinli)} olabilir: {yalin}")
                continue
            ust_izin_girintisi = None

        if g == 0 and re.match(r"^permissions:", satir):
            ust_izin_var = True
            deger = satir.split(":", 1)[1].strip()
            if deger:
                ihlal(no, "K7", f"permissions tek satır değer alamaz: {deger}")
            ust_izin_girintisi = 0
            continue

        if g > 0 and re.match(r"^\s*permissions:", satir):
            ihlal(no, "K7", "iş düzeyinde permissions tanımı")

        if re.search(r"\bpull_request_target\b", satir):
            ihlal(no, "K1", "pull_request_target")
        if re.search(r"\bworkflow_run\b", satir) and not kapi:
            ihlal(no, "K1", "workflow_run")
        if (re.search(r"\bsecrets\.", satir) or "secrets:" in satir) and not kapi:
            ihlal(no, "K6", "sır kullanımı")

        m = USES.match(satir)
        if m:
            hedef = m.group(1)
            son_uses = hedef
            son_uses_girintisi = g
            if not hedef.startswith("./"):
                if "@" not in hedef or not SHA.match(hedef.rsplit("@", 1)[1]):
                    ihlal(no, "K2", f"tam commit SHA'sına sabit değil: {hedef}")
            eylem = hedef.split("@", 1)[0].lower()
            if eylem.startswith("actions/cache"):
                ihlal(no, "K3", f"önbellek eylemi: {hedef}")
            continue

        # Yeni adım (`- `) önceki `uses:` adımını kapatır.
        if son_uses is not None and yalin.startswith("- ") and g <= son_uses_girintisi:
            son_uses = None

        # Son `uses:` adımının `with:` girdileri.
        if son_uses is not None and g >= son_uses_girintisi:
            a = ANAHTAR.match(satir)
            if a:
                anahtar = a.group(2)
                eylem = son_uses.split("@", 1)[0].lower()
                if anahtar == "cache" and eylem.startswith("actions/setup-"):
                    ihlal(no, "K3", f"{eylem} için cache girdisi")
                if eylem == "actions/download-artifact" and anahtar in {
                    "run-id",
                    "github-token",
                    "repository",
                }:
                    ihlal(no, "K4", f"download-artifact başka koşudan: {anahtar}")
        elif son_uses is not None and g < son_uses_girintisi:
            son_uses = None

        r = RUN.match(satir)
        if r:
            if OLAY_IFADESI.search(r.group(2)):
                ihlal(no, "K5", "run: satırında olay ifadesi")
            run_girintisi = len(r.group(1))
            continue

    if not ust_izin_var:
        ihlal(0, "K7", "üst düzey permissions bloğu yok")
    if kapi:
        kapi_denetle(satirlar, ihlal)
    return ihlaller


# --------------------------------------------------------------------------
# kapi.yml: dar YAML alt kümesi (GP-04b, issue #276)
# --------------------------------------------------------------------------
#
# Okunan biçim: blok eşleme (`anahtar:` ya da `anahtar: değer`), blok dizi
# (`- `; anahtarın altında daha içeride ya da anahtarla aynı girintide),
# düz, tek tırnaklı ya da kaçışsız çift tırnaklı tek satır değer, `|` ve
# `|-` blok değer, yalnız düz öğeli akış dizisi (`[a, b]`). Gerisi KP9.

ANAHTAR_SATIRI = re.compile(r"([A-Za-z0-9_-]+):(?: +(.*))?")
AKIS_DIZISI = re.compile(r"\[ *([A-Za-z0-9_.-]+(?: *, *[A-Za-z0-9_.-]+)*) *\](?: +#.*)?")
CIFT_TIRNAK = re.compile(r'"([^"\\]*)"(?: +#.*)?')
TEK_TIRNAK = re.compile(r"'((?:[^']|'')*)'(?: +#.*)?")
YASAK_BAS = "&*!{%@`?>|,]#"


class YapiHatasi(Exception):
    def __init__(self, no: int, metin: str):
        super().__init__(metin)
        self.no = no


class Skaler:
    def __init__(self, deger: str | None, no: int):
        self.deger, self.no = deger, no


class Dizi:
    def __init__(self, ogeler: list, no: int):
        self.ogeler, self.no = ogeler, no


class Esleme:
    def __init__(self, no: int):
        self.no = no
        self.anahtarlar: dict[str, tuple[object, int]] = {}

    def get(self, ad: str):
        return self.anahtarlar[ad][0] if ad in self.anahtarlar else None


def _dizi_mi(metin: str) -> bool:
    return metin == "-" or metin.startswith("- ")


class Ayristirici:
    def __init__(self, metin: str):
        self.satirlar: list[tuple[int, int, str, str]] = []
        for no, ham in enumerate(metin.splitlines(), start=1):
            bas = ham[: len(ham) - len(ham.lstrip(" \t"))]
            if "\t" in bas:
                raise YapiHatasi(no, "girintide sekme")
            self.satirlar.append((no, len(bas), ham[len(bas):].rstrip(), ham))
        self.i = 0

    def bak(self):
        """Boş ve yorum satırlarını atlar; sıradaki anlamlı satırı tüketmeden döner."""
        while self.i < len(self.satirlar):
            no, g, t, _ = self.satirlar[self.i]
            if not t or t.startswith("#"):
                self.i += 1
                continue
            if t in ("---", "...") or t.startswith("%") or t.startswith("--- "):
                raise YapiHatasi(no, "belge ayırıcı ya da yönerge")
            return self.satirlar[self.i]
        return None

    def belge(self) -> Esleme:
        s = self.bak()
        if s is None:
            raise YapiHatasi(0, "boş dosya")
        if s[1] != 0 or _dizi_mi(s[2]):
            raise YapiHatasi(s[0], "üst düzey eşleme beklenirdi")
        kok = self.esleme(0)
        s = self.bak()
        if s is not None:
            raise YapiHatasi(s[0], "beklenmeyen girinti")
        return kok

    def blok(self, g: int):
        s = self.bak()
        return self.dizi(g) if _dizi_mi(s[2]) else self.esleme(g)

    def esleme(self, g: int) -> Esleme:
        e: Esleme | None = None
        while True:
            s = self.bak()
            if s is None or s[1] < g:
                break
            no, sg, t, _ = s
            if sg > g:
                raise YapiHatasi(no, "beklenmeyen girinti")
            if _dizi_mi(t):
                raise YapiHatasi(no, "eşleme içinde beklenmeyen dizi öğesi")
            m = ANAHTAR_SATIRI.fullmatch(t)
            if not m:
                raise YapiHatasi(no, "tanınmayan satır (düz `anahtar:` beklenirdi)")
            ad, deger = m.group(1), m.group(2)
            if e is None:
                e = Esleme(no)
            if ad in e.anahtarlar:
                raise YapiHatasi(no, f"yinelenen anahtar: {ad}")
            self.i += 1
            if deger is None or deger.startswith("#"):
                s2 = self.bak()
                if s2 is not None and s2[1] > g:
                    dugum = self.blok(s2[1])
                elif s2 is not None and s2[1] == g and _dizi_mi(s2[2]):
                    dugum = self.dizi(g)
                else:
                    dugum = Skaler(None, no)
            else:
                dugum = self.deger(deger, no, g)
            e.anahtarlar[ad] = (dugum, no)
        if e is None:
            raise YapiHatasi(self.satirlar[min(self.i, len(self.satirlar) - 1)][0], "boş eşleme")
        return e

    def dizi(self, g: int) -> Dizi:
        ogeler: list = []
        ilk = 0
        while True:
            s = self.bak()
            if s is None or s[1] < g:
                break
            no, sg, t, ham = s
            if sg > g:
                raise YapiHatasi(no, "beklenmeyen girinti")
            if not _dizi_mi(t):
                break  # anahtarla aynı girintideki dizinin sonu: üst eşleme sürer
            ilk = ilk or no
            if t == "-":
                raise YapiHatasi(no, "boş dizi öğesi")
            geri = t[1:]
            icerik = geri.lstrip(" ")
            c = g + 1 + (len(geri) - len(icerik))
            if _dizi_mi(icerik):
                raise YapiHatasi(no, "iç içe dizi")
            if ANAHTAR_SATIRI.fullmatch(icerik):
                # Öğe bir eşlemedir; ilk anahtarı tire satırındadır.
                self.satirlar[self.i] = (no, c, icerik, ham)
                ogeler.append(self.esleme(c))
            else:
                self.i += 1
                ogeler.append(self.deger(icerik, no, g))
        return Dizi(ogeler, ilk)

    def deger(self, metin: str, no: int, ust: int):
        if metin in ("|", "|-"):
            return self.blok_deger(no, ust)
        if metin[0] in YASAK_BAS or metin.startswith("- ") or metin.startswith("<<"):
            raise YapiHatasi(no, f"desteklenmeyen YAML biçimi: {metin[:12]!r}")
        if metin[0] == "[":
            m = AKIS_DIZISI.fullmatch(metin)
            if not m:
                raise YapiHatasi(no, "akış dizisi yalnız düz öğeli olabilir")
            sonuc: object = Dizi([Skaler(x.strip(), no) for x in m.group(1).split(",")], no)
        elif metin[0] == '"':
            m = CIFT_TIRNAK.fullmatch(metin)
            if not m:
                raise YapiHatasi(no, "çift tırnaklı değerde kaçış ya da tanınmayan biçim")
            sonuc = Skaler(m.group(1), no)
        elif metin[0] == "'":
            m = TEK_TIRNAK.fullmatch(metin)
            if not m:
                raise YapiHatasi(no, "tek tırnaklı değer tanınmıyor")
            sonuc = Skaler(m.group(1).replace("''", "'"), no)
        else:
            d = metin
            k = d.find(" #")
            if k >= 0:
                d = d[:k].rstrip()
            if ": " in d or d.endswith(":") or "\t" in d:
                raise YapiHatasi(no, "düz değerde ': ' ya da sekme")
            sonuc = Skaler(d, no)
        s = self.bak()
        if s is not None and s[1] > ust:
            raise YapiHatasi(s[0], "çok satırlı düz değer ya da beklenmeyen girinti")
        return sonuc

    def blok_deger(self, no: int, ust: int) -> Skaler:
        icerik: list[str] = []
        ic: int | None = None
        while self.i < len(self.satirlar):
            _, sg, t, ham = self.satirlar[self.i]
            if not t:
                icerik.append("")
                self.i += 1
                continue
            if ic is None:
                if sg <= ust:
                    break
                ic = sg
            if sg < ic:
                break
            icerik.append(ham[ic:].rstrip())
            self.i += 1
        if ic is None:
            raise YapiHatasi(no, "boş blok değer")
        return Skaler("\n".join(icerik).strip("\n"), no)


def skaler(d) -> str | None:
    return d.deger if isinstance(d, Skaler) else None


def liste(d) -> list[str | None] | None:
    if isinstance(d, Dizi):
        return [skaler(o) for o in d.ogeler]
    if isinstance(d, Skaler) and d.deger is not None:
        return [d.deger]
    return None


def metinler(d):
    """Düğümün içindeki her anahtar adını ve değeri (satır no ile) verir."""
    if isinstance(d, Skaler):
        if d.deger is not None:
            yield d.no, d.deger
    elif isinstance(d, Dizi):
        for o in d.ogeler:
            yield from metinler(o)
    elif isinstance(d, Esleme):
        for ad, (alt, no) in d.anahtarlar.items():
            yield no, ad
            yield from metinler(alt)


KAPI_UST_ANAHTARLAR = {"name", "run-name", "on", "permissions", "jobs", "concurrency"}
KAPI_IS_ANAHTARLARI = {"name", "needs", "if", "runs-on", "timeout-minutes", "environment", "outputs", "steps"}
KAPI_ADIM_ANAHTARLARI = {"name", "id", "uses", "with", "env", "run", "if", "shell"}
KAPI_IZINLI_EYLEMLER = {"actions/checkout", "actions/create-github-app-token"}
KAPI_CHECKOUT_GIRDILERI = {"ref", "persist-credentials", "sparse-checkout"}
KAPI_SIRLI_IS = "kapi-hukum"
# GP-05b (issue #280): anahtarlı iş anahtarsız hükme de bağlıdır.
KAPI_SIRLI_IS_BAGIMLILIKLARI = ("ref-denetimi", "kapi-kuru")
# GP-04b düzeltme turu 1, madde 1: ref adımının `run` gövdesi bu metne satır
# satır eşit olmalıdır (bulunma değil). Değiştirmek bu sabiti de değiştiren
# bir R3 PR'ıdır.
REF_GOVDESI = (
    'if [ "$KOSU_REF" != "refs/heads/main" ]; then',
    '  echo "::error::kapi yalnız main\'de koşar (koşulan ref başka)."',
    '  echo "Kırmızı: koşulan ref main değil." >> "$GITHUB_STEP_SUMMARY"',
    "  exit 1",
    "fi",
    'ana="$(gh api "repos/$DEPO/git/ref/heads/main" --jq .object.sha)"',
    'if ! printf \'%s\' "$ana" | grep -Eq \'^[0-9a-f]{40}$\' || [ "$ana" != "$KOSU_SHA" ]; then',
    '  echo "::error::main\'in ucu koşulan SHA değil (main hareket etti); sonraki koşu yeniden bakar."',
    '  echo "Kırmızı: main\'in ucu koşulan SHA değil." >> "$GITHUB_STEP_SUMMARY"',
    "  exit 1",
    "fi",
    'echo "ana_sha=$ana" >> "$GITHUB_OUTPUT"',
)
# Ref adımının env'i tam olarak bu dört anahtar ve değerdir.
REF_ORTAMI = {
    "KOSU_REF": "${{ github.ref }}",
    "KOSU_SHA": "${{ github.sha }}",
    "DEPO": "${{ github.repository }}",
    "GH_TOKEN": "${{ github.token }}",
}
# KP10: her işin koşucusu.
KAPI_KOSUCU = "ubuntu-latest"
# KP11: create-github-app-token adımının girdileri tam olarak bunlardır.
KAPI_BELIRTEC_GIRDILERI = {
    "app-id": "${{ vars.KAPI_UYGULAMA_KIMLIGI }}",
    "private-key": "${{ secrets.KAPI_UYGULAMA_ANAHTARI }}",
    "permission-checks": "write",
}
SIR = re.compile(r"\bsecrets\b", re.IGNORECASE)


def kapi_denetle(satirlar: list[str], ihlal) -> None:
    """KP1–KP11: yalnız kapi.yml. Önce dar YAML alt kümesiyle ağaç kurulur;
    kurulamazsa KP9 ve ağaç denetimi yapılmaz (kapalı-hata)."""
    # İşler dışındaki (üst düzey env, on, defaults) her sır kullanımı K6'dır.
    ust = None
    for no, ham in enumerate(satirlar, start=1):
        yalin = ham.strip()
        if not yalin or yalin.startswith("#"):
            continue
        if girinti(ham) == 0:
            ust = yalin.split(":", 1)[0]
        if ust != "jobs" and SIR.search(ham):
            ihlal(no, "K6", "kapi.yml'de sır yalnız environment: kapi taşıyan işte kullanılabilir")

    try:
        kok = Ayristirici("\n".join(satirlar)).belge()
    except YapiHatasi as h:
        ihlal(h.no, "KP9", f"tanınmayan yapı (kapalı-hata): {h}")
        return

    for ad, (_, no) in kok.anahtarlar.items():
        if ad not in KAPI_UST_ANAHTARLAR:
            ihlal(no, "KP9", f"tanınmayan üst düzey anahtar: {ad}")

    # KP1: tetikler.
    on = kok.get("on")
    if not isinstance(on, Esleme) or set(on.anahtarlar) != {"workflow_run", "workflow_dispatch"}:
        tetik = sorted(on.anahtarlar) if isinstance(on, Esleme) else on
        ihlal(getattr(on, "no", 0), "KP1", f"tetik yalnız workflow_run ve workflow_dispatch olabilir: {tetik}")
    else:
        wr = on.get("workflow_run")
        if (
            not isinstance(wr, Esleme)
            or set(wr.anahtarlar) != {"workflows", "types"}
            or liste(wr.get("workflows")) != KAPI_DINLENEN
            or liste(wr.get("types")) != ["completed"]
        ):
            ihlal(getattr(wr, "no", on.no), "KP1", "workflow_run yalnız `workflows: [ci, onay]` ve `types: [completed]` olabilir")
        wd = on.get("workflow_dispatch")
        if isinstance(wd, Esleme) and set(wd.anahtarlar) - {"inputs"}:
            ihlal(wd.no, "KP1", "workflow_dispatch yalnız inputs taşıyabilir")

    # KP3: üst düzey izinler.
    izin = kok.get("permissions")
    if not isinstance(izin, Esleme):
        ihlal(getattr(izin, "no", 0), "KP3", "üst düzey permissions eşleme değil")
    else:
        for ad, (d, no) in izin.anahtarlar.items():
            if f"{ad}: {skaler(d)}" not in KAPI_IZINLERI:
                ihlal(no, "KP3", f"izin listesinde olmayan izin: {ad}: {skaler(d)}")

    isler = kok.get("jobs")
    if not isinstance(isler, Esleme):
        ihlal(getattr(isler, "no", 0), "KP9", "jobs eşleme değil")
        return

    # KP8: ref denetimi işi.
    ref_isi = isler.get("ref-denetimi")
    if not isinstance(ref_isi, Esleme):
        ihlal(0, "KP8", "ref-denetimi işi yok")
    else:
        ref_denetle(ref_isi, ihlal)

    for ad, (is_, no) in isler.anahtarlar.items():
        if not isinstance(is_, Esleme):
            ihlal(no, "KP9", f"{ad} işi eşleme değil")
            continue
        for k, (_, kno) in is_.anahtarlar.items():
            if k not in KAPI_IS_ANAHTARLARI:
                ihlal(kno, "KP9", f"{ad} işinde tanınmayan anahtar: {k}")

        # KP8: bağımlılık ve koşul.
        if ad != "ref-denetimi":
            if "ref-denetimi" not in (liste(is_.get("needs")) or []):
                ihlal(no, "KP8", f"{ad} işi ref-denetimi'ne bağlı değil")
            # GP-05b (issue #280): istisna yok; `if: ${{ false }}` dahil her
            # `if:` ihlaldir.
            kosul = is_.get("if")
            if kosul is not None:
                ihlal(is_.anahtarlar["if"][1], "KP8", f"{ad} işi `if:` taşıyamaz (ref-denetimi kırmızıyken koşturabilir): {skaler(kosul)}")
            if ad == KAPI_SIRLI_IS:
                bagli = liste(is_.get("needs")) or []
                for gerekli in KAPI_SIRLI_IS_BAGIMLILIKLARI:
                    if gerekli not in bagli:
                        ihlal(no, "KP8", f"{KAPI_SIRLI_IS} işi {gerekli} işine bağlı değil")
                if skaler(is_.get("environment")) != "kapi":
                    ihlal(no, "KP8", f"{KAPI_SIRLI_IS} işi `environment: kapi` taşımıyor")

        # KP10 (düzeltme turu 1, madde 5): koşucu sabit.
        kosucu = is_.get("runs-on")
        if not isinstance(kosucu, Skaler) or kosucu.deger != KAPI_KOSUCU:
            ihlal(is_.anahtarlar["runs-on"][1] if "runs-on" in is_.anahtarlar else no, "KP10", f"{ad} işinin koşucusu yalnız {KAPI_KOSUCU} olabilir")

        # KP6: ortam yalnız kapi-hukum'da ve yalnız `kapi`.
        ortam = is_.get("environment")
        ortamli = False
        if ortam is not None:
            ono = is_.anahtarlar["environment"][1]
            if ad != KAPI_SIRLI_IS:
                ihlal(ono, "KP6", f"environment yalnız {KAPI_SIRLI_IS} işinde olabilir: {ad}")
            elif skaler(ortam) != "kapi":
                ihlal(ono, "KP6", f"environment yalnız kapi olabilir: {skaler(ortam)}")
            else:
                ortamli = True

        # KP2 ve KP6: sır. Arama büyük/küçük harfe duyarsızdır (düzeltme turu 1,
        # madde 7); izinli tek biçim tam `${{ secrets.KAPI_UYGULAMA_ANAHTARI }}`.
        for sno, metin in metinler(is_):
            if not SIR.search(metin):
                continue
            if SIR.search(KAPI_SIRRI.sub("", metin)):
                ihlal(sno, "K6", "kapi.yml'de yalnız secrets.KAPI_UYGULAMA_ANAHTARI kullanılabilir")
            if not ortamli:
                ihlal(sno, "KP6", f"sır kullanan {ad} işi environment: kapi taşımıyor")

        adimlar = is_.get("steps")
        if not isinstance(adimlar, Dizi) or not adimlar.ogeler:
            ihlal(no, "KP9", f"{ad} işinde steps dizisi yok")
            continue
        for adim in adimlar.ogeler:
            adim_denetle(ad, adim, ihlal)


def ref_denetle(ref_isi: Esleme, ihlal) -> None:
    no = ref_isi.no
    for k in ("needs", "if"):
        if k in ref_isi.anahtarlar:
            ihlal(ref_isi.anahtarlar[k][1], "KP8", f"ref-denetimi {k} taşıyamaz")
    cikti = ref_isi.get("outputs")
    if not isinstance(cikti, Esleme) or skaler(cikti.get("ana_sha")) != "${{ steps.ref.outputs.ana_sha }}":
        ihlal(no, "KP8", "ref-denetimi ana_sha çıktısını ref adımından vermiyor")
    adimlar = ref_isi.get("steps")
    adimlar = adimlar.ogeler if isinstance(adimlar, Dizi) else []
    # Düzeltme turu 1, madde 1: ref-denetimi tek adımdır; ref adımı koşul ve
    # kabuk adı taşımaz, env'i tam olarak REF_ORTAMI'dır, gövdesi REF_GOVDESI'ne
    # satır satır eşittir.
    if len(adimlar) != 1:
        ihlal(no, "KP8", f"ref-denetimi tek adım olmalı (bulunan {len(adimlar)})")
    ref_adimi = [a for a in adimlar if isinstance(a, Esleme) and skaler(a.get("id")) == "ref"]
    if len(ref_adimi) != 1:
        ihlal(no, "KP8", "ref-denetimi'nde tek `id: ref` adımı yok")
        return
    a = ref_adimi[0]
    for k in ("if", "shell"):
        if k in a.anahtarlar:
            ihlal(a.anahtarlar[k][1], "KP8", f"ref adımı {k} taşıyamaz")
    ortam = a.get("env")
    if not isinstance(ortam, Esleme) or {k: skaler(d) for k, (d, _) in ortam.anahtarlar.items()} != REF_ORTAMI:
        ihlal(a.no, "KP8", f"ref adımının env'i tam olarak {sorted(REF_ORTAMI)} ve gerçek değerleri değil")
    govde = [s.rstrip() for s in (skaler(a.get("run")) or "").split("\n")]
    if govde != list(REF_GOVDESI):
        ihlal(a.no, "KP8", "ref-denetimi gövdesi refs/heads/main denetiminin sabit metnine satır satır eşit değil")


def adim_denetle(is_adi: str, adim, ihlal) -> None:
    if not isinstance(adim, Esleme):
        ihlal(getattr(adim, "no", 0), "KP9", f"{is_adi}: adım eşleme değil")
        return
    for k, (_, kno) in adim.anahtarlar.items():
        if k not in KAPI_ADIM_ANAHTARLARI:
            ihlal(kno, "KP9", f"{is_adi}: adımda tanınmayan anahtar: {k}")
    uses_d, run_d = adim.get("uses"), adim.get("run")
    if (uses_d is None) == (run_d is None):
        ihlal(adim.no, "KP9", f"{is_adi}: adım tam olarak bir uses ya da run taşımalı")
    for k in ("with", "env"):
        d = adim.get(k)
        if d is not None and not isinstance(d, Esleme):
            ihlal(adim.anahtarlar[k][1], "KP9", f"{is_adi}: {k} eşleme değil")

    # KP7: kabuk gövdesi ve kabuk adı.
    for k in ("run", "shell"):
        d = adim.get(k)
        if d is None:
            continue
        if not isinstance(d, Skaler) or d.deger is None:
            ihlal(adim.anahtarlar[k][1], "KP9", f"{is_adi}: {k} tek değer değil")
        elif "${{" in d.deger:
            ihlal(d.no, "KP7", f"{k}: içinde ifade")

    if uses_d is None:
        return
    uses = skaler(uses_d)
    if not uses:
        ihlal(adim.no, "KP9", f"{is_adi}: uses tek değer değil")
        return
    eylem = uses.split("@", 1)[0].lower()
    # KP5: yerel eylem, artifact, önbellek; izin listesi.
    if uses.startswith(("./", "../", "docker://")):
        ihlal(adim.no, "KP5", f"yerel ya da docker eylemi: {uses}")
    if any(eylem.startswith(y) for y in KAPI_YASAK_EYLEMLER):
        ihlal(adim.no, "KP5", f"artifact ya da önbellek eylemi: {uses}")
    if eylem not in KAPI_IZINLI_EYLEMLER:
        ihlal(adim.no, "KP5", f"izin listesinde olmayan eylem: {uses}")
    # KP11 (düzeltme turu 1, madde 6): belirteç adımının girdileri sabit; env yok.
    if eylem == "actions/create-github-app-token":
        girdi = adim.get("with")
        degerler = {k: skaler(d) for k, (d, _) in girdi.anahtarlar.items()} if isinstance(girdi, Esleme) else None
        if degerler != KAPI_BELIRTEC_GIRDILERI:
            ihlal(adim.no, "KP11", f"create-github-app-token girdileri tam olarak {sorted(KAPI_BELIRTEC_GIRDILERI)} ve gerçek değerleri değil")
        if "env" in adim.anahtarlar:
            ihlal(adim.anahtarlar["env"][1], "KP11", "create-github-app-token adımı env taşıyamaz")
    # KP4: checkout girdileri yalnız `with:` bloğundan; adım env taşımaz
    # (düzeltme turu 1, madde 2: INPUT_* ortam değişkeniyle girdi örtülmez).
    if eylem == "actions/checkout":
        if "env" in adim.anahtarlar:
            ihlal(adim.anahtarlar["env"][1], "KP4", "checkout adımı env taşıyamaz")
        girdi = adim.get("with")
        girdi = girdi if isinstance(girdi, Esleme) else Esleme(adim.no)
        if skaler(girdi.get("ref")) != KAPI_REF:
            ihlal(adim.no, "KP4", f"checkout ref'i main'in doğrulanmış SHA'sı değil: {skaler(girdi.get('ref'))}")
        if skaler(girdi.get("persist-credentials")) != "false":
            ihlal(adim.no, "KP4", "checkout persist-credentials: false değil")
        for k, (_, kno) in girdi.anahtarlar.items():
            if k not in KAPI_CHECKOUT_GIRDILERI:
                ihlal(kno, "KP4", f"checkout {k} girdisi")


def main(argv: list[str]) -> int:
    if len(argv) == 3 and argv[0] == "--ad":
        ihlaller = denetle(pathlib.Path(argv[2]), ad=argv[1])
        for i in ihlaller:
            print(i)
        return 1 if ihlaller else 0
    dosyalar = sorted(
        p for p in IS_AKISLARI.glob("*") if p.suffix in {".yml", ".yaml"} and p.is_file()
    )
    if not dosyalar:
        print("::error::İş akışı dosyası bulunamadı.")
        return 1
    tum: list[str] = []
    for d in dosyalar:
        tum.extend(denetle(d))
    for d in dosyalar:
        print(f"denetlendi: {d.relative_to(KOK).as_posix()}")
    if tum:
        for i in tum:
            print(f"::error::{i}")
        print(f"Güven tabanı ihlali: {len(tum)}")
        return 1
    print("Güven tabanı kuralları tutuyor (K1–K7; kapi.yml için KP1–KP11).")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
