#!/usr/bin/env python3
"""Test sayımı ve taban karşılaştırması (GP-02, issue #244; GP-03, issue #252).

Kullanım: sayim.py <taban.json> <linux-trx-klasörü> <windows-trx-klasörü>
                   <mobil-json-klasörü> <mobil-altin-json-klasörü>

Klasörler aynı koşunun ci-kopru, ci-kopru-windows, ci-mobil ve ci-mobil-altin
işlerinin yüklediği artifact'lardır. Dört ortamın hepsi zorunludur; eksik
ortam yeşil sayılmaz. İstisna (issue #367): SAYIM_ORTAMLAR ortam değişkeni
virgüllü bir ortam listesi taşıyorsa yalnız o ortamlar zorunludur; listede
olmayan ortamın klasörü yoksa satırı "gerekli değil" yazılır ve sayım notuna
girmez, klasörü varsa yine sayılır ve denetlenir. Boş, tanınmayan ya da
ortam adı taşımayan değer dört ortamı da zorunlu tutar. Hangi ortamın
gerekli olduğuna main'deki kapi.py bağımsız karar verir; bu değişken yetki
değildir. Mobil toplamı (genel + altın) özet tablosunda ayrı bir
bilgi satırıdır.

Köprü: her klasörde tam bir .trx dosyası olmalıdır. Sayım UnitTestResult
öğelerinden yapılır ve ResultSummary/Counters ile karşılaştırılır.

Mobil: klasörde tam bir .json dosyası (package:test JSON raporu, satır başına
bir olay) olmalıdır. Sayım testDone olaylarından yapılır; gizli (hidden)
yükleme girdileri geçen sayılmaz, ama başarısız sonuçları başarısız sayılır.
Rapor tek bir `done` olayıyla (success: true) bitmeli ve her testStart'ın
testDone'ı olmalıdır. Her test kimliği bir kez sayılır: yinelenen ya da
kimliksiz testStart/testDone kırmızıdır ve sayacı artırmaz (GP-04b, issue
#276). Okunamayan TRX ya da sayaç da kırmızıdır.

Kırmızı koşullar:

  - klasörde sonuç dosyası yok ya da birden fazla
  - başarısız test var
  - geçen sayısı tabandaki alt sınırın altında
  - özet (Counters ya da done) ile öğe sayımı tutmuyor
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
    try:
        kok = ET.parse(trx[0]).getroot()
    except ET.ParseError:
        return {}, [f"{trx[0].name}: TRX okunamadı (XML değil)"]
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
        try:
            beyan_gecen = int(sayaclar.get("passed", "-1"))
            beyan_toplam = int(sayaclar.get("total", "-1"))
        except ValueError:
            beyan_gecen = beyan_toplam = -1
        if beyan_gecen != sonuc["gecen"]:
            hatalar.append(
                f"{trx[0].name}: Counters.passed={beyan_gecen}, öğe sayımı={sonuc['gecen']}"
            )
        if beyan_toplam != sonuc["toplam"]:
            hatalar.append(
                f"{trx[0].name}: Counters.total={beyan_toplam}, öğe sayımı={sonuc['toplam']}"
            )
    return sonuc, hatalar


def test_kimligi(deger: object) -> int | None:
    """package:test kimliği: bool olmayan, negatif olmayan tamsayı."""
    if isinstance(deger, bool) or not isinstance(deger, int) or deger < 0:
        return None
    return deger


def say_json(klasor: pathlib.Path) -> tuple[dict[str, int], list[str]]:
    """package:test JSON raporunu (flutter test --file-reporter json:...) sayar."""
    hatalar: list[str] = []
    raporlar = sorted(klasor.rglob("*.json")) if klasor.is_dir() else []
    if len(raporlar) != 1:
        return {}, [f"{klasor}: tek .json beklenirdi, bulunan {len(raporlar)}"]
    rapor = raporlar[0]
    sonuc = {"gecen": 0, "atlanan": 0, "basarisiz": 0, "diger": 0}
    baslayan: set[int] = set()
    biten: set[int] = set()
    done: list[dict] = []
    for no, satir in enumerate(rapor.read_text(encoding="utf-8").splitlines(), start=1):
        satir = satir.strip()
        if not satir:
            continue
        try:
            olay = json.loads(satir)
        except json.JSONDecodeError:
            hatalar.append(f"{rapor.name}:{no}: JSON olmayan satır")
            continue
        if not isinstance(olay, dict):
            hatalar.append(f"{rapor.name}:{no}: olay nesne değil")
            continue
        tur = olay.get("type")
        if tur == "testStart":
            kimlik = test_kimligi(olay.get("test", {}).get("id") if isinstance(olay.get("test"), dict) else None)
            if kimlik is None:
                hatalar.append(f"{rapor.name}:{no}: testStart'ın kimliği yok ya da tamsayı değil")
            elif kimlik in baslayan:
                hatalar.append(f"{rapor.name}:{no}: yinelenen testStart kimliği {kimlik}")
            else:
                baslayan.add(kimlik)
        elif tur == "testDone":
            # GP-04b (issue #276): her test kimliği bir kez sayılır; yinelenen
            # testDone sayacı artırmaz ve raporu kırmızı yapar.
            kimlik = test_kimligi(olay.get("testID"))
            if kimlik is None:
                hatalar.append(f"{rapor.name}:{no}: testDone'ın kimliği yok ya da tamsayı değil")
                continue
            if kimlik in biten:
                hatalar.append(f"{rapor.name}:{no}: yinelenen testDone kimliği {kimlik}")
                continue
            biten.add(kimlik)
            sonuc_adi = olay.get("result")
            if sonuc_adi in ("failure", "error"):
                sonuc["basarisiz"] += 1
            elif sonuc_adi != "success":
                sonuc["diger"] += 1
            elif olay.get("hidden"):
                continue
            elif olay.get("skipped"):
                sonuc["atlanan"] += 1
            else:
                sonuc["gecen"] += 1
        elif tur == "done":
            done.append(olay)
    sonuc["toplam"] = sum(sonuc.values())

    if len(done) != 1:
        hatalar.append(f"{rapor.name}: tek 'done' olayı beklenirdi, bulunan {len(done)}")
    elif done[0].get("success") is not True:
        hatalar.append(f"{rapor.name}: done.success={done[0].get('success')}")
    eksik = baslayan - biten
    if eksik:
        hatalar.append(f"{rapor.name}: {len(eksik)} test başladı ama bitmedi")
    fazla = biten - baslayan
    if fazla:
        hatalar.append(f"{rapor.name}: {len(fazla)} testDone'ın testStart'ı yok")
    return sonuc, hatalar


def main(argv: list[str]) -> int:
    if len(argv) != 6:
        print(
            "kullanım: sayim.py <taban.json> <linux-klasörü> <windows-klasörü> "
            "<mobil-klasörü> <mobil-altin-klasörü>"
        )
        return 2
    taban = json.loads(pathlib.Path(argv[1]).read_text(encoding="utf-8"))
    klasorler = {
        "linux": (pathlib.Path(argv[2]), say),
        "windows": (pathlib.Path(argv[3]), say),
        "mobil": (pathlib.Path(argv[4]), say_json),
        "mobil-altin": (pathlib.Path(argv[5]), say_json),
    }
    sonuclar: dict[str, dict[str, int]] = {}
    istenen = {o.strip() for o in os.environ.get("SAYIM_ORTAMLAR", "").split(",") if o.strip()}
    zorunlu = istenen if istenen and istenen <= set(klasorler) else set(klasorler)

    hatalar: list[str] = []
    satirlar = [
        "| Ortam | Geçen | Atlanan | Başarısız | Diğer | Toplam | Taban (geçen ≥) | Sonuç |",
        "|---|---|---|---|---|---|---|---|",
    ]
    for ortam, (klasor, sayici) in klasorler.items():
        alt = int(taban[ortam]["gecen_en_az"])
        if ortam not in zorunlu and not klasor.exists():
            satirlar.append(f"| {ortam} | - | - | - | - | - | {alt} | gerekli değil |")
            sonuclar[ortam] = {}
            continue
        sonuc, h = sayici(klasor)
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
        sonuclar[ortam] = sonuc

    # Bilgi satırı: mobil toplamı (genel + altın). Kendi başına hata üretmez;
    # iki bileşen yukarıda ayrı ayrı denetlenir.
    mobil = [sonuclar.get("mobil", {}), sonuclar.get("mobil-altin", {})]
    if all(mobil):
        def topla(anahtar: str) -> int:
            return sum(s[anahtar] for s in mobil)

        alt_toplam = int(taban["mobil"]["gecen_en_az"]) + int(
            taban["mobil-altin"]["gecen_en_az"]
        )
        satirlar.append(
            f"| mobil toplam (bilgi) | {topla('gecen')} | {topla('atlanan')} | "
            f"{topla('basarisiz')} | {topla('diger')} | {topla('toplam')} | "
            f"{alt_toplam} | — |"
        )
    else:
        satirlar.append("| mobil toplam (bilgi) | - | - | - | - | - | - | — |")

    ozet = ["## sayim", "", *satirlar, ""]
    if hatalar:
        ozet += ["**Kırmızı:**", "", *[f"- {h}" for h in hatalar], ""]
    metin = "\n".join(ozet)
    print(metin)
    yol = os.environ.get("GITHUB_STEP_SUMMARY")
    if yol:
        with open(yol, "a", encoding="utf-8") as f:
            f.write(metin + "\n")
    # Kapı (GP-04, issue #265, düzeltme turu 1 madde 3): main push koşusunun
    # sayımı bu notla okunur; taban.json bunun gerisinde kalamaz. Biçim sabittir:
    # başlık `sayim-ozet`, ileti {ortam: geçen} JSON'u. Yalnız sayılabilen
    # ortamlar yazılır; eksik ortamı kapi.py kapalı-hata sayar.
    gecenler = {o: s["gecen"] for o, s in sonuclar.items() if s}
    print("::notice title=sayim-ozet::" + json.dumps(gecenler, ensure_ascii=True, separators=(",", ":"), sort_keys=True))
    for h in hatalar:
        print(f"::error::{h}")
    return 1 if hatalar else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
