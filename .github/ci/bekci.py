#!/usr/bin/env python3
"""İş akışı güven tabanı denetimi (GP-02, issue #244; kapı istisnaları GP-04, issue #265).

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
aşağıdaki ek kurallar (KP1–KP8) uygulanır:

  KP1 (K1) Tetik yalnız `workflow_run` (`workflows: [ci]`, `types: [completed]`)
      ve `workflow_dispatch`. pull_request_target yine K1 ihlalidir.
  KP2 (K6) Tek sır `secrets.KAPI_UYGULAMA_ANAHTARI`, yalnız `environment: kapi`
      taşıyan işte. Başka her sır kullanımı K6 ihlalidir.
  KP3 (K7) Üst düzey izinler yalnız şu salt okunur girdiler: actions, checks,
      contents, issues, pull-requests (hepsi `read`). İş düzeyinde izin yok.
  KP4 Her `actions/checkout` adımı `ref: ${{ needs.ref-denetimi.outputs.ana_sha }}`
      ve `persist-credentials: false` taşır; `repository:` ve `token:` girdisi yok.
  KP5 Yerel eylem (`./`), artifact indirme ve önbellek eylemi yok.
  KP6 `environment:` yalnız `kapi`; sır kullanan iş `environment: kapi` taşır.
  KP7 `run:` gövdelerinde hiç `${{ }}` ifadesi yok (PR verisi kabuğa girmez).
  KP8 `ref-denetimi` işi var, `refs/heads/main` denetler; öteki her iş ona bağlıdır.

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


def kapi_denetle(satirlar: list[str], ihlal) -> None:
    """KP1–KP8: yalnız kapi.yml. İşleri ve adımları girintiyle ayırır."""
    ust: str | None = None
    tetikler: set[str] = set()
    on_satirlari: set[str] = set()
    isler: dict[str, dict] = {}
    is_adi: str | None = None
    adimlar_girintisi: int | None = None
    adim: dict | None = None

    def adimi_kapat() -> None:
        nonlocal adim
        if adim is not None and is_adi is not None:
            isler[is_adi]["adimlar"].append(adim)
        adim = None

    for no, ham in enumerate(satirlar, start=1):
        satir = ham.rstrip()
        yalin = satir.strip()
        if not yalin or yalin.startswith("#"):
            continue
        g = girinti(satir)
        if g == 0:
            adimi_kapat()
            ust = yalin.split(":", 1)[0]
            is_adi = None
            continue
        if ust != "jobs" and re.search(r"\bsecrets\b", satir):
            # Genel K6 bu dosyada kapalı; işler dışındaki (üst düzey env, on,
            # defaults) her sır kullanımı ihlaldir.
            ihlal(no, "K6", "kapi.yml'de sır yalnız environment: kapi taşıyan işte kullanılabilir")
        if ust == "on":
            if g == 2:
                tetikler.add(yalin.split(":", 1)[0])
            on_satirlari.add(yalin)
            continue
        if ust != "jobs":
            continue
        if g == 2:
            adimi_kapat()
            is_adi = yalin.rstrip(":")
            isler[is_adi] = {"no": no, "ortam": [], "needs": "", "sir": [], "adimlar": []}
            adimlar_girintisi = None
            continue
        if is_adi is None:
            continue
        bilgi = isler[is_adi]
        if re.search(r"\bsecrets\b", satir):
            bilgi["sir"].append((no, satir))
        if g == 4:
            adimi_kapat()
            adimlar_girintisi = None
            if yalin.startswith("environment:"):
                bilgi["ortam"].append((no, yalin.split(":", 1)[1].strip()))
            elif yalin.startswith("needs:"):
                bilgi["needs"] = yalin
            elif yalin == "steps:":
                adimlar_girintisi = g
            continue
        if adimlar_girintisi is None:
            continue
        if yalin.startswith("- ") and g == adimlar_girintisi + 2:
            adimi_kapat()
            adim = {"no": no, "satirlar": []}
        if adim is not None:
            adim["satirlar"].append((no, g, yalin))
    adimi_kapat()

    # KP1: tetikler.
    if tetikler != {"workflow_run", "workflow_dispatch"}:
        ihlal(0, "KP1", f"tetik yalnız workflow_run ve workflow_dispatch olabilir: {sorted(tetikler)}")
    if "workflows: [ci]" not in on_satirlari or "types: [completed]" not in on_satirlari:
        ihlal(0, "KP1", "workflow_run yalnız `workflows: [ci]` ve `types: [completed]` olabilir")
    for s in on_satirlari:
        if s.startswith("workflows:") and s != "workflows: [ci]":
            ihlal(0, "KP1", f"workflow_run başka iş akışını dinliyor: {s}")
        if s.startswith("types:") and s != "types: [completed]":
            ihlal(0, "KP1", f"workflow_run türü yalnız completed: {s}")

    # KP8: ref denetimi işi.
    ref_isi = isler.get("ref-denetimi")
    if ref_isi is None:
        ihlal(0, "KP8", "ref-denetimi işi yok")
    else:
        govde = " ".join(y for a in ref_isi["adimlar"] for _, _, y in a["satirlar"])
        if "refs/heads/main" not in govde:
            ihlal(ref_isi["no"], "KP8", "ref-denetimi refs/heads/main denetlemiyor")
    for ad, bilgi in isler.items():
        if ad != "ref-denetimi" and not re.search(r"\bref-denetimi\b", bilgi["needs"]):
            ihlal(bilgi["no"], "KP8", f"{ad} işi ref-denetimi'ne bağlı değil")

    for ad, bilgi in isler.items():
        ortamlar = [o for _, o in bilgi["ortam"]]
        # KP6: ortam.
        for no, o in bilgi["ortam"]:
            if o != "kapi":
                ihlal(no, "KP6", f"environment yalnız kapi olabilir: {o}")
        # KP2 ve KP6: sır.
        for no, s in bilgi["sir"]:
            kalan = KAPI_SIRRI.sub("", s)
            if re.search(r"\bsecrets\b", kalan):
                ihlal(no, "K6", "kapi.yml'de yalnız secrets.KAPI_UYGULAMA_ANAHTARI kullanılabilir")
            if ortamlar != ["kapi"]:
                ihlal(no, "KP6", f"sır kullanan {ad} işi environment: kapi taşımıyor")

        for a in bilgi["adimlar"]:
            uses = None
            run_girintisi: int | None = None
            with_girdileri: dict[str, str] = {}
            for no, g, y in a["satirlar"]:
                govde = y[2:] if y.startswith("- ") else y
                if run_girintisi is not None:
                    if g > run_girintisi:
                        if "${{" in y:
                            ihlal(no, "KP7", "run: gövdesinde ifade")
                        continue
                    run_girintisi = None
                m = re.match(r"uses:\s*['\"]?([^'\"\s#]+)", govde)
                if m:
                    uses = m.group(1)
                    continue
                r = re.match(r"run:\s*(.*)$", govde)
                if r:
                    if "${{" in r.group(1):
                        ihlal(no, "KP7", "run: satırında ifade")
                    run_girintisi = g if y.startswith("- ") else g
                    continue
                k = re.match(r"([A-Za-z0-9_-]+):\s*(.*)$", govde)
                if k:
                    with_girdileri[k.group(1)] = k.group(2).strip()
            if uses is None:
                continue
            eylem = uses.split("@", 1)[0].lower()
            # KP5: yerel eylem, artifact, önbellek.
            if uses.startswith("./") or uses.startswith("../"):
                ihlal(a["no"], "KP5", f"yerel eylem: {uses}")
            if any(eylem.startswith(y) for y in KAPI_YASAK_EYLEMLER):
                ihlal(a["no"], "KP5", f"artifact ya da önbellek eylemi: {uses}")
            # KP4: checkout.
            if eylem == "actions/checkout":
                if with_girdileri.get("ref") != KAPI_REF:
                    ihlal(a["no"], "KP4", f"checkout ref'i main'in doğrulanmış SHA'sı değil: {with_girdileri.get('ref')}")
                if with_girdileri.get("persist-credentials") != "false":
                    ihlal(a["no"], "KP4", "checkout persist-credentials: false değil")
                for yasak in ("repository", "token", "ssh-key"):
                    if yasak in with_girdileri:
                        ihlal(a["no"], "KP4", f"checkout {yasak} girdisi")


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
    print("Güven tabanı kuralları tutuyor (K1–K7; kapi.yml için KP1–KP8).")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
