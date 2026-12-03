#!/usr/bin/env python3
"""bekci.py negatif testleri (GP-04, issue #265).

Gerçek kapi.yml ve ci.yml metnine fixtures/bekci-kapi-mutasyonlari.json'daki
tek tek değişiklikleri uygular ve her birinin beklenen kuralla kırmızı
olduğunu gösterir. Ayrıca kapı istisnalarının yalnız kapi.yml adına bağlı
olduğunu ve K1–K7'nin ci.yml'de aynen tuttuğunu sınar.

Koşum: python3 -m unittest discover -s .github/ci -p 'test_*.py'
"""
from __future__ import annotations

import json
import pathlib
import sys
import tempfile
import unittest

BURASI = pathlib.Path(__file__).resolve().parent
sys.path.insert(0, str(BURASI))

import bekci  # noqa: E402

KOK = BURASI.parent.parent
KAPI = KOK / ".github" / "workflows" / "kapi.yml"
CI = KOK / ".github" / "workflows" / "ci.yml"
FIXTURE = json.loads((BURASI / "fixtures" / "bekci-kapi-mutasyonlari.json").read_text(encoding="utf-8"))


def denetle_metin(metin: str, ad: str) -> list[str]:
    with tempfile.TemporaryDirectory() as d:
        yol = pathlib.Path(d) / "akis.yml"
        yol.write_text(metin, encoding="utf-8")
        return bekci.denetle(yol, ad=ad)


def kurallar(ihlaller: list[str]) -> set[str]:
    # Biçim: "<ad>:<no>: <KURAL>: <metin>"
    return {i.split(": ", 2)[1] for i in ihlaller if i.count(": ") >= 2}


def uygula(metin: str, m: dict) -> str:
    return metin.replace(m["eski"], m["yeni"], 1)


def kod(metin: str) -> list[str]:
    """Yorum satırları atılmış metin: mutasyon yorumda kalmışsa değişmez."""
    return [s for s in metin.splitlines() if not s.lstrip().startswith("#")]


class KapiIstisnasi(unittest.TestCase):
    def setUp(self) -> None:
        self.kapi = KAPI.read_text(encoding="utf-8")
        self.ci = CI.read_text(encoding="utf-8")

    def test_gercek_kapi_yml_yesil(self) -> None:
        self.assertEqual(denetle_metin(self.kapi, bekci.KAPI_AKISI), [])

    def test_gercek_ci_yml_yesil(self) -> None:
        self.assertEqual(denetle_metin(self.ci, ".github/workflows/ci.yml"), [])

    def test_istisna_dosya_adina_bagli(self) -> None:
        """Aynı kapi.yml başka adla K1, K6 ve K7'ye takılır."""
        for ad in (".github/workflows/ci.yml", ".github/workflows/kapi2.yml", ".github/workflows/nobet.yml"):
            with self.subTest(ad=ad):
                k = kurallar(denetle_metin(self.kapi, ad))
                self.assertLessEqual({"K1", "K6", "K7"}, k, k)

    def test_kapi_mutasyonlari(self) -> None:
        adlar = [m["ad"] for m in FIXTURE["mutasyonlar"]]
        self.assertEqual(len(adlar), len(set(adlar)), "mutasyon adı yinelenmiş")
        for m in FIXTURE["mutasyonlar"]:
            with self.subTest(mutasyon=m["ad"], sinir=m["sinir"]):
                self.assertIn(m["eski"], self.kapi, "mutasyon kapi.yml'de uygulanamadı")
                metin = uygula(self.kapi, m)
                self.assertNotEqual(kod(metin), kod(self.kapi), "mutasyon yalnız yorumu değiştirdi")
                ihlaller = denetle_metin(metin, bekci.KAPI_AKISI)
                self.assertIn(m["kural"], kurallar(ihlaller), ihlaller)

    def test_ci_mutasyonlari(self) -> None:
        for m in FIXTURE["ci_mutasyonlari"]:
            with self.subTest(mutasyon=m["ad"], sinir=m["sinir"]):
                self.assertIn(m["eski"], self.ci, "mutasyon ci.yml'de uygulanamadı")
                metin = uygula(self.ci, m)
                self.assertNotEqual(kod(metin), kod(self.ci), "mutasyon yalnız yorumu değiştirdi")
                ihlaller = denetle_metin(metin, ".github/workflows/ci.yml")
                self.assertIn(m["kural"], kurallar(ihlaller), ihlaller)


if __name__ == "__main__":
    unittest.main()
