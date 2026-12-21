#!/usr/bin/env python3
"""bekci.py ve sayim.py negatif testleri (GP-04, issue #265; GP-04b, issue #276).

Gerçek kapi.yml ve ci.yml metnine fixtures/bekci-kapi-mutasyonlari.json'daki
tek tek değişiklikleri uygular ve her birinin beklenen kuralla kırmızı
olduğunu gösterir. Ayrıca kapı istisnalarının yalnız kapi.yml adına bağlı
olduğunu ve K1–K7'nin ci.yml'de aynen tuttuğunu sınar.

GP-04b: adım dizisi `steps:` ile aynı girintide yazılsa da (B1) bütün
mutasyonlar aynı kuralla kırmızı kalır; sayim.py'nin yinelenen, kimliksiz ve
sahte raporları fixtures/sayim-raporlari.json ile sınanır.

Koşum: python3 -m unittest discover -s .github/ci -p 'test_*.py'
"""
from __future__ import annotations

import contextlib
import io
import json
import os
import pathlib
import sys
import tempfile
import unittest
from unittest import mock

BURASI = pathlib.Path(__file__).resolve().parent
sys.path.insert(0, str(BURASI))

import bekci  # noqa: E402
import sayim  # noqa: E402

KOK = BURASI.parent.parent
KAPI = KOK / ".github" / "workflows" / "kapi.yml"
CI = KOK / ".github" / "workflows" / "ci.yml"
NOBET = KOK / ".github" / "workflows" / "nobet.yml"
ONAY = KOK / ".github" / "workflows" / "onay.yml"
FIXTURE = json.loads((BURASI / "fixtures" / "bekci-kapi-mutasyonlari.json").read_text(encoding="utf-8"))
SAYIM = json.loads((BURASI / "fixtures" / "sayim-raporlari.json").read_text(encoding="utf-8"))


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


def esit_girinti(metin: str) -> str:
    """B1: her işin adım dizisini `steps:` ile aynı girintiye çeker (adım
    öğeleri 6 yerine 4 boşluk). Bölge `    steps:` satırından girintisi 6'dan
    az ilk dolu satıra dektir; bölgedeki her dolu satır 2 boşluk sola kayar."""
    cikti: list[str] = []
    bolge = False
    for s in metin.split("\n"):
        dolu = bool(s.strip())
        if bolge and dolu and len(s) - len(s.lstrip(" ")) < 6:
            bolge = False
        if bolge and dolu:
            s = s[2:]
        cikti.append(s)
        if s == "    steps:":
            bolge = True
    return "\n".join(cikti)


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

    def test_gercek_nobet_yml_yesil(self) -> None:
        self.assertEqual(denetle_metin(NOBET.read_text(encoding="utf-8"), ".github/workflows/nobet.yml"), [])

    def test_esit_girintili_adimlar_yesil(self) -> None:
        """B1: aynı girintili adım dizisi geçerli YAML'dır ve okunur (KP9 değil)."""
        metin = esit_girinti(self.kapi)
        self.assertNotEqual(metin, self.kapi)
        self.assertIn("    steps:\n    - name: main'in doğrulanmış SHA'sını çek\n", metin)
        self.assertEqual(denetle_metin(metin, bekci.KAPI_AKISI), [])

    def test_kapi_mutasyonlari_esit_girintide(self) -> None:
        """B1: aynı girintili adım dizisinde her mutasyon aynı kuralla kırmızıdır
        (GP-04'te bu biçimde KP4, KP5 ve KP7 hiç okunmuyordu)."""
        for m in FIXTURE["mutasyonlar"]:
            with self.subTest(mutasyon=m["ad"], sinir=m["sinir"]):
                metin = esit_girinti(uygula(self.kapi, m))
                ihlaller = denetle_metin(metin, bekci.KAPI_AKISI)
                self.assertIn(m["kural"], kurallar(ihlaller), ihlaller)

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

    def test_gercek_onay_yml_yesil(self) -> None:
        self.assertEqual(denetle_metin(ONAY.read_text(encoding="utf-8"), ".github/workflows/onay.yml"), [])

    def test_onay_mutasyonlari(self) -> None:
        """KAPI-3 (issue #321): onay.yml kapı istisnası taşımaz; K1, K5, K6 ve
        K7 bu dosyada aynen tutar."""
        onay = ONAY.read_text(encoding="utf-8")
        for m in FIXTURE["onay_mutasyonlari"]:
            with self.subTest(mutasyon=m["ad"], sinir=m["sinir"]):
                self.assertIn(m["eski"], onay, "mutasyon onay.yml'de uygulanamadı")
                metin = uygula(onay, m)
                self.assertNotEqual(kod(metin), kod(onay), "mutasyon yalnız yorumu değiştirdi")
                ihlaller = denetle_metin(metin, ".github/workflows/onay.yml")
                self.assertIn(m["kural"], kurallar(ihlaller), ihlaller)

    def test_ci_mutasyonlari(self) -> None:
        for m in FIXTURE["ci_mutasyonlari"]:
            with self.subTest(mutasyon=m["ad"], sinir=m["sinir"]):
                self.assertIn(m["eski"], self.ci, "mutasyon ci.yml'de uygulanamadı")
                metin = uygula(self.ci, m)
                self.assertNotEqual(kod(metin), kod(self.ci), "mutasyon yalnız yorumu değiştirdi")
                ihlaller = denetle_metin(metin, ".github/workflows/ci.yml")
                self.assertIn(m["kural"], kurallar(ihlaller), ihlaller)


class SayimRaporlari(unittest.TestCase):
    """GP-04b madde 7: yinelenen kimlik iki kez sayılmaz; yinelenen, kimliksiz
    ve sahte rapor kırmızıdır."""

    def test_raporlar(self) -> None:
        adlar = [r["ad"] for r in SAYIM["raporlar"]]
        self.assertEqual(len(adlar), len(set(adlar)), "rapor adı yinelenmiş")
        for r in SAYIM["raporlar"]:
            with self.subTest(rapor=r["ad"]), tempfile.TemporaryDirectory() as d:
                klasor = pathlib.Path(d)
                if r["tur"] == "json":
                    (klasor / "rapor.json").write_text("\n".join(r["satirlar"]) + "\n", encoding="utf-8")
                    sonuc, hatalar = sayim.say_json(klasor)
                else:
                    (klasor / "rapor.trx").write_text(r["metin"], encoding="utf-8")
                    sonuc, hatalar = sayim.say(klasor)
                if "hata" in r:
                    self.assertTrue(any(r["hata"] in h for h in hatalar), hatalar)
                else:
                    self.assertEqual(hatalar, [])
                if "gecen" in r:
                    self.assertEqual(sonuc.get("gecen"), r["gecen"], sonuc)


class SayimOrtamlari(unittest.TestCase):
    """Issue #367: SAYIM_ORTAMLAR yalnız eksik klasörü olan, listede olmayan
    ortamı zorunlu olmaktan çıkarır; boş ya da tanınmayan değer dört ortamı
    zorunlu tutar."""

    def kos(self, ortamlar: str | None, klasorler: tuple[str, ...], bozuk: tuple[str, ...] = ()) -> tuple[int, str]:
        gecerli = next(r for r in SAYIM["raporlar"] if r["tur"] == "json" and "hata" not in r and r.get("gecen"))
        with tempfile.TemporaryDirectory() as d:
            kok = pathlib.Path(d)
            (kok / "taban.json").write_text(json.dumps({o: {"gecen_en_az": 1} for o in
                                                        ("linux", "windows", "mobil", "mobil-altin")}), encoding="utf-8")
            for k in klasorler:
                (kok / k).mkdir()
                metin = "bozuk" if k in bozuk else "\n".join(gecerli["satirlar"]) + "\n"
                (kok / k / "rapor.json").write_text(metin, encoding="utf-8")
            env = {k: v for k, v in os.environ.items() if k not in ("SAYIM_ORTAMLAR", "GITHUB_STEP_SUMMARY")}
            if ortamlar is not None:
                env["SAYIM_ORTAMLAR"] = ortamlar
            cikti = io.StringIO()
            with mock.patch.dict(os.environ, env, clear=True), contextlib.redirect_stdout(cikti):
                kod_ = sayim.main(["sayim.py", str(kok / "taban.json"), str(kok / "trx-linux"), str(kok / "trx-windows"),
                                   str(kok / "json-mobil"), str(kok / "json-mobil-altin")])
            return kod_, cikti.getvalue()

    MOBIL = ("json-mobil", "json-mobil-altin")

    def test_yalniz_mobil_gerekli(self) -> None:
        kod_, cikti = self.kos("mobil,mobil-altin", self.MOBIL)
        self.assertEqual(kod_, 0, cikti)
        notu = json.loads(cikti.split("::notice title=sayim-ozet::")[1].splitlines()[0])
        self.assertEqual(sorted(notu), ["mobil", "mobil-altin"])
        self.assertIn("| linux | - | - | - | - | - | 1 | gerekli değil |", cikti)

    def test_degisken_yoksa_dort_ortam_zorunlu(self) -> None:
        for deger in (None, "", " , ", "mobil,bilinmeyen", "hepsi"):
            with self.subTest(deger=deger):
                self.assertEqual(self.kos(deger, self.MOBIL)[0], 1)

    def test_gerekli_ortam_eksikse_kirmizi(self) -> None:
        self.assertEqual(self.kos("mobil,mobil-altin", ("json-mobil",))[0], 1)

    def test_gereksiz_ortamin_klasoru_varsa_denetlenir(self) -> None:
        kod_, cikti = self.kos("mobil-altin", self.MOBIL, bozuk=("json-mobil",))
        self.assertEqual(kod_, 1, cikti)


if __name__ == "__main__":
    unittest.main()
