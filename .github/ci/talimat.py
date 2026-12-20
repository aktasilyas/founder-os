#!/usr/bin/env python3
"""Talimat zinciri denetimi (GP-08, issue #286).

Beş denetim; hepsi çevrimdışı, bağımlılıksız ve deterministiktir:

  esitlik   .claude/skills ile .agents/skills aynı dosyaları aynı baytlarla taşır;
            beklenen skill klasörlerinin iki kopyası da vardır.
  boyut     Proje skill'lerinin SKILL.md dosyası, ISLETIM.md, kök AGENTS.md ve
            AGENTS.md zinciri üst sınırların altındadır.
  atif      Etkin talimat zincirinde kesimden önceki kayıtlara atıf yoktur.
  matris    GECIS-MATRISI.md'deki her "Yeni yer" hedefi gerçekten vardır.
  kimlik    ISLETIM.md'nin ilk paragrafı yetki kaynağı cümlesiyle başlar.

Belirteç sınırı neden bayt: skill gövdesi bağlam sıkışınca en çok 5.000
belirteçle geri yüklenir. Koşucuda sağlayıcının belirteç sayacı yoktur ve ağ
çağrısı istenmez; bu yüzden sınır UTF-8 bayt vekiliyle uygulanır (SKILL_BAYT).
Vekil kesin değildir: Türkçe metinde belirteç başına bayt değişir. Yanlış
çıkarsa sayı düşürülür, yöntem değişmez. Satır sonu CRLF ise LF sayılır;
böylece Windows çalışma kopyası ile koşucu aynı sayıyı verir.

Koşum: python3 .github/ci/talimat.py   (ihlal varsa çıkış kodu 1)
Testler: python3 -m unittest discover -s .github/ci -p 'test_*.py'
"""
from __future__ import annotations

import pathlib
import re
import sys

KOK = pathlib.Path(__file__).resolve().parent.parent.parent

SKILL_KOKLERI = (".claude/skills", ".agents/skills")
# İki kopyası da bulunmak zorunda olan klasörler.
BEKLENEN_SKILLLER = ("fos-lider", "fos-yurut", "idea-research")
# Bayt sınırı uygulanan skill'ler. Sekiz web skill'i kapsam dışıdır: GP-07'de
# arşive gider, bugün en büyüğü sınırın üstündedir.
SINIRLI_SKILLLER = BEKLENEN_SKILLLER

SKILL_BAYT = 15_000
ISLETIM_BAYT = 14_000  # "en çok üç sayfa"nın deterministik vekili
AGENTS_SATIR = 150
ZINCIR_BAYT = 32 * 1024  # Codex AGENTS.md zincirini bu sınırda keser
ZINCIRLER = (("AGENTS.md", "mobile/AGENTS.md"), ("AGENTS.md", "bridge/AGENTS.md"))

ISLETIM = "docs/yonetim/ISLETIM.md"
KARARLAR = "docs/yonetim/KARARLAR.md"
P0 = "docs/yonetim/P0.md"
MATRIS = "docs/yonetim/GECIS-MATRISI.md"
ILK_SATIR = "**Yetki yalnız bu dosyadan ve zorlayan dosyalardan gelir**"

# Eski atıf taramasının kapalı listesi (rapor F; #286 açık nokta 2).
ESKI_ATIFLAR = (
    ("eski karar no", re.compile(r"\bK-0(?:0[1-9]|[1-4]\d|5[0-3])\b")),
    ("eski yetki no", re.compile(r"\bY-0(?:0[1-9]|[12]\d|3[0-5])\b")),
    ("onay bağı", re.compile(r"onay bağı", re.IGNORECASE)),
    ("eski etiket", re.compile(r"durum:(?:onayli|uygulama|inceleme(?!de)|takildi|bitti)\b|risk:(?:yuksek|guvenlik|dusuk|orta)\b")),
    ("eski belge yolu", re.compile(r"docs/superpowers/")),
    ("eski devir dosyası", re.compile(r"MIMAR-DEVIR")),
    ("eski skill", re.compile(r"\bfos-cto\b|\bfos-is\b")),
)

# Taranan etkin talimat zinciri. Desenler kökten eşleşir; `**` her derinlik.
TARANAN_SABIT = (
    "AGENTS.md", "CLAUDE.md", "bridge/AGENTS.md", "mobile/AGENTS.md",
    "README.md", "bridge/README.md", "mobile/README.md",
    ISLETIM, P0, ".claude/settings.json",
)
TARANAN_AGACLAR = (".github", ".claude/skills", ".agents/skills")

# Taranmayanlar: tarihsel kayıt ya da tarayıcının kendisi.
#   docs/superpowers/**, docs/arsiv/**, docs/reference/**  tarihsel (ağaç dışı)
#   KARARLAR.md, GECIS-MATRISI.md                          kaynak sütunu eski no taşır
#   talimat.py, test_talimat.py                            listeyi ve örnekleri taşır
TARAMA_DISI = (
    ".github/ci/talimat.py",
    ".github/ci/test_talimat.py",
)

# Bilinen istisnalar: dosya -> (tam isabet sayısı, neden). Sayı tamdır: fazlası
# da eksiği de kırmızıdır; istisna bayatlayınca listeden çıkarılır.
ISTISNALAR: dict[str, tuple[int, str]] = {
    ".github/kapi/yollar.yml": (5, "eski yönetim dosyaları GP-07 taşıyana dek R3 kalır"),
    ".github/CODEOWNERS": (5, "yollar.yml R3 listesinin aynası"),
    ".github/kapi/test_kapi.py": (1, "yukarıdaki R3 satırının testi"),
    ".github/kapi/ayar.json": (1, "çalışıyor etiketinin güncel adı (issue #352); GP-10'da yenisiyle değişir"),
    ".github/kapi/fixtures/senaryolar.json": (1, "yukarıdaki R3 satırının senaryosu"),
    ".github/workflows/ci.yml": (2, "başlık yorumu; iş akışı dosyasını yerel belirteç itemez"),
    ".github/workflows/kapi.yml": (2, "başlık yorumu; iş akışı dosyasını yerel belirteç itemez"),
    ".github/ISSUE_TEMPLATE/is.md": (8, "iş şablonu GP-10'da yeniden yazılır"),
}


def _oku(yol: pathlib.Path) -> bytes:
    return yol.read_bytes().replace(b"\r\n", b"\n")


def _metin(yol: pathlib.Path) -> str:
    return _oku(yol).decode("utf-8")


def _dosyalar(kok: pathlib.Path, agac: str) -> dict[str, pathlib.Path]:
    dizin = kok / agac
    if not dizin.is_dir():
        return {}
    return {y.relative_to(dizin).as_posix(): y for y in sorted(dizin.rglob("*")) if y.is_file()}


def esitlik(kok: pathlib.Path) -> list[str]:
    ihlal: list[str] = []
    a_kok, b_kok = SKILL_KOKLERI
    a, b = _dosyalar(kok, a_kok), _dosyalar(kok, b_kok)
    for ad in BEKLENEN_SKILLLER:
        for kok_adi, liste in ((a_kok, a), (b_kok, b)):
            if f"{ad}/SKILL.md" not in liste:
                ihlal.append(f"esitlik: {kok_adi}/{ad}/SKILL.md yok")
    for ad in sorted(set(a) | set(b)):
        if ad not in a:
            ihlal.append(f"esitlik: {a_kok}/{ad} yok ({b_kok} altında var)")
        elif ad not in b:
            ihlal.append(f"esitlik: {b_kok}/{ad} yok ({a_kok} altında var)")
        elif _oku(a[ad]) != _oku(b[ad]):
            ihlal.append(f"esitlik: {ad} iki klasörde farklı")
    return ihlal


def boyut(kok: pathlib.Path) -> list[str]:
    ihlal: list[str] = []
    for skill_kok in SKILL_KOKLERI:
        for ad in SINIRLI_SKILLLER:
            yol = kok / skill_kok / ad / "SKILL.md"
            if yol.is_file() and len(_oku(yol)) > SKILL_BAYT:
                ihlal.append(f"boyut: {skill_kok}/{ad}/SKILL.md {len(_oku(yol))} bayt > {SKILL_BAYT}")
    isletim = kok / ISLETIM
    if not isletim.is_file():
        ihlal.append(f"boyut: {ISLETIM} yok")
    elif len(_oku(isletim)) > ISLETIM_BAYT:
        ihlal.append(f"boyut: {ISLETIM} {len(_oku(isletim))} bayt > {ISLETIM_BAYT}")
    agents = kok / "AGENTS.md"
    if not agents.is_file():
        ihlal.append("boyut: AGENTS.md yok")
    else:
        satir = len(_metin(agents).splitlines())
        if satir > AGENTS_SATIR:
            ihlal.append(f"boyut: AGENTS.md {satir} satır > {AGENTS_SATIR}")
    for zincir in ZINCIRLER:
        toplam = sum(len(_oku(kok / d)) for d in zincir if (kok / d).is_file())
        if toplam >= ZINCIR_BAYT:
            ihlal.append(f"boyut: {' + '.join(zincir)} {toplam} bayt >= {ZINCIR_BAYT}")
    return ihlal


def taranacaklar(kok: pathlib.Path) -> list[str]:
    yollar = {d for d in TARANAN_SABIT if (kok / d).is_file()}
    for agac in TARANAN_AGACLAR:
        yollar |= {f"{agac}/{ad}" for ad in _dosyalar(kok, agac)}
    return sorted(yollar - set(TARAMA_DISI))


def isabetler(metin: str) -> list[tuple[int, str, str]]:
    bulunan: list[tuple[int, str, str]] = []
    for no, satir in enumerate(metin.splitlines(), 1):
        for ad, desen in ESKI_ATIFLAR:
            for m in desen.finditer(satir):
                bulunan.append((no, ad, m.group(0)))
    return bulunan


def atif(kok: pathlib.Path, istisnalar: dict[str, tuple[int, str]] | None = None) -> list[str]:
    istisnalar = ISTISNALAR if istisnalar is None else istisnalar
    ihlal: list[str] = []
    for yol in taranacaklar(kok):
        try:
            metin = _metin(kok / yol)
        except UnicodeDecodeError:
            continue  # ikili dosya (görsel, yazı tipi) talimat taşımaz
        bulunan = isabetler(metin)
        if yol in istisnalar:
            izinli = istisnalar[yol][0]
            if len(bulunan) != izinli:
                ihlal.append(f"atif: {yol} istisnası {izinli} isabet bekliyor, {len(bulunan)} bulundu")
            continue
        for no, ad, parca in bulunan:
            ihlal.append(f"atif: {yol}:{no}: {ad}: {parca}")
    for yol in istisnalar:
        if not (kok / yol).is_file():
            ihlal.append(f"atif: istisna dosyası yok: {yol}")
    return ihlal


_HEDEF = (
    ("isletim", re.compile(r"^ISLETIM §(\d+)(?:\.(\d+))?$")),
    ("kr", re.compile(r"^(KR-\d{3})$")),
    ("p0", re.compile(r"^P0 (.+)$")),
    ("skill", re.compile(r"^skill ([a-z0-9-]+)$")),
)


def _bolum(metin: str, no: str) -> str | None:
    """`## N.` başlığından sonraki `## ` başlığına dek olan metin."""
    satirlar = metin.splitlines()
    for i, s in enumerate(satirlar):
        if s.startswith(f"## {no}. "):
            son = next((j for j in range(i + 1, len(satirlar)) if satirlar[j].startswith("## ")), len(satirlar))
            return "\n".join(satirlar[i + 1:son])
    return None


def hedef_var(kok: pathlib.Path, hedef: str) -> str | None:
    """Hedef varsa None, yoksa neden."""
    for tur, desen in _HEDEF:
        m = desen.match(hedef)
        if not m:
            continue
        if tur == "isletim":
            if not (kok / ISLETIM).is_file():
                return f"{ISLETIM} yok"
            bolum = _bolum(_metin(kok / ISLETIM), m.group(1))
            if bolum is None:
                return f"{ISLETIM} içinde '## {m.group(1)}.' başlığı yok"
            if m.group(2) and not re.search(rf"(?m)^{m.group(2)}\. ", bolum):
                return f"{ISLETIM} {m.group(1)}. bölümde '{m.group(2)}.' maddesi yok"
            return None
        if tur == "kr":
            if not (kok / KARARLAR).is_file():
                return f"{KARARLAR} yok"
            return None if re.search(rf"(?m)^\| {m.group(1)} \|", _metin(kok / KARARLAR)) else f"{KARARLAR} içinde {m.group(1)} satırı yok"
        if tur == "p0":
            if not (kok / P0).is_file():
                return f"{P0} yok"
            return None if re.search(rf"(?m)^## {re.escape(m.group(1))}$", _metin(kok / P0)) else f"{P0} içinde '## {m.group(1)}' başlığı yok"
        if tur == "skill":
            eksik = [k for k in SKILL_KOKLERI if not (kok / k / m.group(1) / "SKILL.md").is_file()]
            return f"{eksik[0]}/{m.group(1)}/SKILL.md yok" if eksik else None
    return "tanınmayan hedef yazımı"


def matris(kok: pathlib.Path) -> list[str]:
    yol = kok / MATRIS
    if not yol.is_file():
        return [f"matris: {MATRIS} yok"]
    ihlal: list[str] = []
    satir_sayisi = 0
    hedef_sutunu: int | None = None
    for no, satir in enumerate(_metin(yol).splitlines(), 1):
        if not satir.startswith("|"):
            hedef_sutunu = None
            continue
        hucreler = [h.strip() for h in satir.strip().strip("|").split("|")]
        if "Yeni yer" in hucreler:
            hedef_sutunu = hucreler.index("Yeni yer")
            continue
        if hedef_sutunu is None or set(satir) <= set("|-: "):
            continue
        satir_sayisi += 1
        if hedef_sutunu >= len(hucreler) or not hucreler[hedef_sutunu]:
            ihlal.append(f"matris: {MATRIS}:{no}: hedef yok")
            continue
        for hedef in (h.strip() for h in hucreler[hedef_sutunu].split(";")):
            neden = hedef_var(kok, hedef)
            if neden:
                ihlal.append(f"matris: {MATRIS}:{no}: '{hedef}': {neden}")
    if satir_sayisi == 0:
        ihlal.append(f"matris: {MATRIS} içinde 'Yeni yer' sütunlu satır yok")
    return ihlal


def kimlik(kok: pathlib.Path) -> list[str]:
    yol = kok / ISLETIM
    if not yol.is_file():
        return [f"kimlik: {ISLETIM} yok"]
    govde = [s for s in _metin(yol).splitlines() if s.strip() and not s.startswith("#")]
    if not govde or not govde[0].startswith(ILK_SATIR):
        return [f"kimlik: {ISLETIM} ilk paragrafı yetki kaynağı cümlesiyle başlamıyor"]
    return []


DENETIMLER = (esitlik, boyut, atif, matris, kimlik)


def denetle(kok: pathlib.Path = KOK) -> list[str]:
    ihlal: list[str] = []
    for d in DENETIMLER:
        ihlal += d(kok)
    return ihlal


def main() -> int:
    ihlal = denetle()
    for i in ihlal:
        print(i)
    print(f"talimat: {len(ihlal)} ihlal")
    return 1 if ihlal else 0


if __name__ == "__main__":
    sys.exit(main())
