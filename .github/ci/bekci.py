#!/usr/bin/env python3
"""İş akışı güven tabanı denetimi (GP-02, issue #244).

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

Bağımlılığı yoktur (YAML kütüphanesi gerekmez); denetim sözdizimsel ve
bilerek katıdır: kuşkulu her satır ihlal sayılır.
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


def girinti(satir: str) -> int:
    return len(satir) - len(satir.lstrip(" "))


def denetle(yol: pathlib.Path) -> list[str]:
    ihlaller: list[str] = []
    satirlar = yol.read_text(encoding="utf-8").splitlines()
    ad = yol.relative_to(KOK).as_posix()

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

        # Üst düzey permissions bloğu: yalnız contents: read.
        if ust_izin_girintisi is not None:
            if g > ust_izin_girintisi:
                if yalin != "contents: read":
                    ihlal(no, "K7", f"üst düzey izin yalnız 'contents: read' olabilir: {yalin}")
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
        if re.search(r"\bworkflow_run\b", satir):
            ihlal(no, "K1", "workflow_run")
        if re.search(r"\bsecrets\.", satir) or "secrets:" in satir:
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
    return ihlaller


def main() -> int:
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
    print("Güven tabanı kuralları tutuyor (K1–K7).")
    return 0


if __name__ == "__main__":
    sys.exit(main())
