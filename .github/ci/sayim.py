#!/usr/bin/env python3
"""TRX sayımı ve taban karşılaştırması (GP-02, issue #244).

Kullanım: sayim.py <taban.json> <linux-trx-klasörü> <windows-trx-klasörü>

Klasörler aynı koşunun ci-kopru ve ci-kopru-windows işlerinin yüklediği
artifact'lardır. Her klasörde tam bir .trx dosyası olmalıdır. Sayım
UnitTestResult öğelerinden yapılır ve ResultSummary/Counters ile
karşılaştırılır. Kırmızı koşullar:

  - klasörde .trx yok ya da birden fazla
  - başarısız (Failed, Error, Timeout, Aborted) test var
  - geçen sayısı tabandaki alt sınırın altında
  - Counters ile öğe sayımı tutmuyor
  - hiç test koşmamış

Sonuç ve özet GITHUB_STEP_SUMMARY'e yazılır. Dosya TRX'i yalnız veri
olarak okur; depodaki hiçbir dosyayı okumaz.
"""
from __future__ import annotations

import json
import os
import pathlib
import sys
import xml.etree.ElementTree as ET

NS = "{http://microsoft.com/schemas/VisualStudio/TeamTest/2010}"
BASARISIZ = {"Failed", "Error", "Timeout", "Aborted"}


def say(klasor: pathlib.Path) -> tuple[dict[str, int], list[str]]:
    hatalar: list[str] = []
    trx = sorted(klasor.rglob("*.trx")) if klasor.is_dir() else []
    if len(trx) != 1:
        return {}, [f"{klasor}: tek .trx beklenirdi, bulunan {len(trx)}"]
    kok = ET.parse(trx[0]).getroot()
    sonuc = {"gecen": 0, "atlanan": 0, "basarisiz": 0, "diger": 0}
    for s in kok.iter(f"{NS}UnitTestResult"):
        o = s.get("outcome", "")
        if o == "Passed":
            sonuc["gecen"] += 1
        elif o == "NotExecuted":
            sonuc["atlanan"] += 1
        elif o in BASARISIZ:
            sonuc["basarisiz"] += 1
        else:
            sonuc["diger"] += 1
    sonuc["toplam"] = sum(sonuc.values())

    sayaclar = kok.find(f"{NS}ResultSummary/{NS}Counters")
    if sayaclar is None:
        hatalar.append(f"{trx[0].name}: ResultSummary/Counters yok")
    else:
        beyan_gecen = int(sayaclar.get("passed", "-1"))
        beyan_toplam = int(sayaclar.get("total", "-1"))
        if beyan_gecen != sonuc["gecen"]:
            hatalar.append(
                f"{trx[0].name}: Counters.passed={beyan_gecen}, öğe sayımı={sonuc['gecen']}"
            )
        if beyan_toplam != sonuc["toplam"]:
            hatalar.append(
                f"{trx[0].name}: Counters.total={beyan_toplam}, öğe sayımı={sonuc['toplam']}"
            )
    return sonuc, hatalar


def main(argv: list[str]) -> int:
    if len(argv) != 4:
        print("kullanım: sayim.py <taban.json> <linux-klasörü> <windows-klasörü>")
        return 2
    taban = json.loads(pathlib.Path(argv[1]).read_text(encoding="utf-8"))
    klasorler = {"linux": pathlib.Path(argv[2]), "windows": pathlib.Path(argv[3])}

    hatalar: list[str] = []
    satirlar = [
        "| Ortam | Geçen | Atlanan | Başarısız | Diğer | Toplam | Taban (geçen ≥) | Sonuç |",
        "|---|---|---|---|---|---|---|---|",
    ]
    for ortam, klasor in klasorler.items():
        alt = int(taban[ortam]["gecen_en_az"])
        sonuc, h = say(klasor)
        ortam_hatalari = list(h)
        if sonuc:
            if sonuc["toplam"] == 0:
                ortam_hatalari.append(f"{ortam}: hiç test koşmadı")
            if sonuc["basarisiz"]:
                ortam_hatalari.append(f"{ortam}: {sonuc['basarisiz']} başarısız test")
            if sonuc["diger"]:
                ortam_hatalari.append(f"{ortam}: {sonuc['diger']} bilinmeyen sonuçlu test")
            if sonuc["gecen"] < alt:
                ortam_hatalari.append(
                    f"{ortam}: geçen {sonuc['gecen']} < taban {alt}"
                )
        durum = "kırmızı" if ortam_hatalari else "yeşil"
        satirlar.append(
            f"| {ortam} | {sonuc.get('gecen', '-')} | {sonuc.get('atlanan', '-')} | "
            f"{sonuc.get('basarisiz', '-')} | {sonuc.get('diger', '-')} | "
            f"{sonuc.get('toplam', '-')} | {alt} | {durum} |"
        )
        hatalar.extend(ortam_hatalari)

    ozet = ["## sayim", "", *satirlar, ""]
    if hatalar:
        ozet += ["**Kırmızı:**", "", *[f"- {h}" for h in hatalar], ""]
    metin = "\n".join(ozet)
    print(metin)
    yol = os.environ.get("GITHUB_STEP_SUMMARY")
    if yol:
        with open(yol, "a", encoding="utf-8") as f:
            f.write(metin + "\n")
    for h in hatalar:
        print(f"::error::{h}")
    return 1 if hatalar else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
