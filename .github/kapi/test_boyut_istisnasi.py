#!/usr/bin/env python3
"""Tek PR'lık boyut istisnasının testleri (GP-08, issue #286). Bağımlılıksız:
python3 -m unittest. Sahte API ve temel fixture test_kapi.py'den alınır.

Beklenen özet burada kapi.py'den bağımsız kurulur: kanonik satır biçimi
değişirse bu testler kırmızı olur. İstisna kaydı ayar.json'dan silinince
`GercekKayit` sınıfı da silinir.
"""
from __future__ import annotations

import copy
import hashlib
import json
import pathlib
import sys
import unittest

BURASI = pathlib.Path(__file__).resolve().parent
sys.path.insert(0, str(BURASI))

import kapi  # noqa: E402
import test_kapi as tk  # noqa: E402

PR = tk.TEMEL["pr"]
ANA = tk.TEMEL["yanitlar"]["git/ref/heads/main"]["object"]["sha"]
HEAD = tk.TEMEL["yanitlar"][f"pulls/{PR}"]["head"]["sha"]
BUYUK = {"filename": "mobile/lib/buyuk.dart", "status": "added", "additions": 500, "deletions": 0, "changes": 500, "patch": "+a"}
SENARYO = {s["ad"]: s for s in tk.SENARYOLAR}
TUR = {"040000": "tree", "100644": "blob", "100755": "blob", "120000": "blob", "160000": "commit"}


def beklenen_ozet(yanitlar: dict) -> str:
    """kapi.fark_ozeti'nden bağımsız kurulur: metin elle birleştirilir."""
    def oku(sha: str) -> dict:
        return {g["path"]: (g["mode"], g["sha"]) for g in yanitlar[f"git/trees/{sha}"]["tree"] if g["type"] != "tree"}

    def alan(deger: str | None) -> str:
        return "null" if deger is None else json.dumps(deger)

    eski, yeni = oku(ANA), oku(HEAD)
    kayitlar = []
    for yol in sorted(set(eski) | set(yeni)):
        if eski.get(yol) != yeni.get(yol):
            e, y = eski.get(yol, (None, None)), yeni.get(yol, (None, None))
            kayitlar.append("[" + ",".join(alan(x) for x in (yol, e[0], e[1], y[0], y[1])) + "]")
    return hashlib.sha256(("[" + ",".join(kayitlar) + "]").encode("ascii")).hexdigest()


def kur(taban: str = "r1-temel", **kayit) -> tuple[tk.SahteApi, dict]:
    """Adı verilen senaryonun üzerine eşiği aşan bir ürün dosyası ve geçerli
    bir istisna kaydı koyar; `kayit` alanları kaydın üzerine yazar."""
    api, ayar = tk.kur(copy.deepcopy(SENARYO[taban]))
    api.yanitlar[f"pulls/{PR}/files"].append(copy.deepcopy(BUYUK))
    api.yanitlar[f"pulls/{PR}"]["changed_files"] += 1
    for sha in (ANA, HEAD):  # temel fixture tür alanı taşımaz; gerçek API taşır
        for g in agac(api, sha):
            g.setdefault("type", TUR[g["mode"]])
    ayar["boyut_istisnasi"] = {"pr": PR, "fark_ozeti": beklenen_ozet(api.yanitlar), "satir": 600, "dosya": 25, **kayit}
    return api, ayar


def hukum(api: tk.SahteApi, ayar: dict) -> dict:
    return kapi.karar(api, tk.TEMEL["depo"], PR, tk.HARITA, ayar)


def agac(api: tk.SahteApi, sha: str) -> list:
    return api.yanitlar[f"git/trees/{sha}"]["tree"]


class Istisna(unittest.TestCase):
    def kirmizi(self, h: dict, bilgi: str | None = None, neden: str = "boyut-bol") -> None:
        self.assertEqual(h["hukum"], "kirmizi", h)
        self.assertIn(neden, tk.kodlar(h["nedenler"]), h)
        self.assertNotIn("boyut-istisnasi", tk.kodlar(h["bilgiler"]), h)
        if bilgi:
            self.assertIn(bilgi, tk.kodlar(h["bilgiler"]), h)

    def test_kayit_yoksa_bol(self) -> None:
        api, ayar = kur()
        del ayar["boyut_istisnasi"]
        self.kirmizi(hukum(api, ayar))

    def test_tutan_kayit_yalniz_boyutu_kaldirir(self) -> None:
        api, ayar = kur()
        h = hukum(api, ayar)
        self.assertEqual((h["hukum"], h["nedenler"]), ("yesil", []), h)
        self.assertIn("boyut-istisnasi", tk.kodlar(h["bilgiler"]))
        self.assertEqual(h["baglam"]["fark_ozeti"]["ozet"], ayar["boyut_istisnasi"]["fark_ozeti"])
        self.assertEqual(h["baglam"]["boyut"], {"satir": 512, "dosya": 2})

    def test_baska_pr(self) -> None:
        self.kirmizi(hukum(*kur(pr=PR + 1)))

    def test_icerik_bir_bayt_farkli(self) -> None:
        api, ayar = kur()
        agac(api, HEAD)[0]["sha"] = "0" * 39 + "1"
        self.kirmizi(hukum(api, ayar), "boyut-istisnasi-ozet")

    def test_kip_degisti(self) -> None:
        api, ayar = kur()
        agac(api, HEAD)[0]["mode"] = "100755"
        self.kirmizi(hukum(api, ayar), "boyut-istisnasi-ozet")

    def test_eklenen_ve_silinen_dosya(self) -> None:
        for sha, ad in ((HEAD, "eklenen"), (ANA, "silinen")):
            with self.subTest(ad):
                api, ayar = kur()
                agac(api, sha).append({"path": "mobile/lib/yeni.dart", "mode": "100644", "type": "blob", "sha": "9" * 40})
                self.kirmizi(hukum(api, ayar), "boyut-istisnasi-ozet")

    def test_yeniden_adlandirma_silme_ve_ekleme_gorunur(self) -> None:
        api, ayar = kur()
        agac(api, ANA).append({"path": "mobile/lib/a.dart", "mode": "100644", "type": "blob", "sha": "9" * 40})
        agac(api, HEAD).append({"path": "mobile/lib/b.dart", "mode": "100644", "type": "blob", "sha": "9" * 40})
        self.kirmizi(hukum(api, ayar), "boyut-istisnasi-ozet")
        self.assertEqual(kapi.fark_ozeti(api, ANA, HEAD), (beklenen_ozet(api.yanitlar), 3))

    def test_onceki_icerik_degisti(self) -> None:
        api, ayar = kur()
        agac(api, ANA)[0]["sha"] = "0" * 39 + "2"
        self.kirmizi(hukum(api, ayar), "boyut-istisnasi-ozet")

    def test_ust_sinir(self) -> None:
        for alan, deger in (("satir", 511), ("dosya", 1)):
            with self.subTest(alan):
                self.kirmizi(hukum(*kur(**{alan: deger})), "boyut-istisnasi-sinir")
        self.assertEqual(hukum(*kur(satir=512, dosya=2))["hukum"], "yesil")

    def test_bicimsiz_kayit(self) -> None:
        bozuk = [{"pr": True}, {"pr": str(PR)}, {"satir": 0}, {"dosya": None}, {"fark_ozeti": "a" * 63},
                 {"fark_ozeti": "A" * 64}, {"fark_ozeti": None}, {"fark_ozeti": "a" * 64 + "\n"}]
        for b in bozuk:
            with self.subTest(b):
                self.kirmizi(hukum(*kur(**b)), "boyut-istisnasi-gecersiz")
        api, ayar = kur()
        ayar["boyut_istisnasi"] = [ayar["boyut_istisnasi"]]
        self.kirmizi(hukum(api, ayar), "boyut-istisnasi-gecersiz")

    def test_eksik_agac_verisi_kapali_hata(self) -> None:
        def kesik(a): a["truncated"] = True
        def alansiz(a): del a["truncated"]
        def kipsiz(a): del a["tree"][0]["mode"]
        def bozuk_sha(a): a["tree"][0]["sha"] = "f6"
        def sha_satir_sonu(a): a["tree"][0]["sha"] += "\n"
        def sha_buyuk_harf(a): a["tree"][0]["sha"] = "F" * 40
        def yinelenen(a): a["tree"].append(copy.deepcopy(a["tree"][0]))
        def dizin(a, yol="mobile/lib"): a["tree"].append({"path": yol, "mode": "040000", "type": "tree", "sha": "8" * 40})
        def yinelenen_dizin(a): dizin(a); dizin(a)
        def dizin_ve_dosya_ayni_yol(a): dizin(a, a["tree"][0]["path"])
        def tursuz(a): del a["tree"][0]["type"]
        def blob_kipli_dizin(a): a["tree"][0]["type"] = "tree"
        def dizin_kipli_blob(a): a["tree"][0]["mode"] = "040000"
        def bilinmeyen_kip(a): a["tree"][0]["mode"] = "100664"
        def bilinmeyen_tur(a): a["tree"][0]["type"] = "tag"
        def giris_sozluk_degil(a): a["tree"].append("mobile/lib/x.dart")
        for sha in (ANA, HEAD):
            for boz in (kesik, alansiz, kipsiz, bozuk_sha, sha_satir_sonu, sha_buyuk_harf, yinelenen, yinelenen_dizin,
                        dizin_ve_dosya_ayni_yol, tursuz, blob_kipli_dizin, dizin_kipli_blob, bilinmeyen_kip,
                        bilinmeyen_tur, giris_sozluk_degil):
                with self.subTest(sha=sha, boz=boz.__name__):
                    api, ayar = kur()
                    boz(api.yanitlar[f"git/trees/{sha}"])
                    with self.assertRaises(kapi.KapiHatasi):  # başka bir denetim yakalamasa da
                        kapi.fark_ozeti(api, ANA, HEAD)
                    h = hukum(api, ayar)
                    self.assertEqual(h["hukum"], "kirmizi", h)
                    self.assertNotIn("boyut-istisnasi", tk.kodlar(h["bilgiler"]), h)

    def test_oteki_kapilar_surer(self) -> None:
        """İstisna tutsa da öteki nedenler kırmızı bırakır; boyut nedeni kalkmıştır."""
        for taban, neden in (("r3-onaysiz", "onay-yok"), ("r3-onay-eski-head", "onay-yok"), ("dur-etkin", "dur-etkin"),
                             ("is-basarisiz", "ci-is-basarisiz"), ("main-kirmizi", "main-kirmizi"),
                             ("taslak-pr", "pr-taslak"), ("head-main-gerisinde", "head-main-gerisinde"),
                             ("dondurma", "dondurma"), ("birlesim-agaci-farkli", "birlesim-agaci-farkli")):
            with self.subTest(taban):
                h = hukum(*kur(taban))
                self.assertEqual(h["hukum"], "kirmizi", h)
                self.assertIn(neden, tk.kodlar(h["nedenler"]), h)
                self.assertNotIn("boyut-bol", tk.kodlar(h["nedenler"]), h)

    def test_r3_kurucu_onayiyla_yesil(self) -> None:
        h = hukum(*kur("r3-onayli"))
        self.assertEqual((h["hukum"], h["sinif"]), ("yesil", "R3"), h)

    def test_ozet_main_alininca_degismez(self) -> None:
        """İki ağaca aynı dosyalar girince (main dala alınır) ve giriş sırası
        değişince özet aynıdır."""
        api, _ = kur()
        once = kapi.fark_ozeti(api, ANA, HEAD)
        for sha in (ANA, HEAD):
            agac(api, sha).insert(0, {"path": ".github/kapi/yeni_test.py", "mode": "100644", "type": "blob", "sha": "7" * 40})
            agac(api, sha).insert(0, {"path": ".github/kapi", "mode": "040000", "type": "tree", "sha": ("8" if sha == ANA else "9") * 40})
        self.assertEqual(kapi.fark_ozeti(api, ANA, HEAD), once)
        self.assertEqual(once, (beklenen_ozet(api.yanitlar), 1))

    def test_serilestirme_alan_sinirlari_belirsiz_degil(self) -> None:
        """Ayraç, tırnak, satır sonu ve ASCII dışı karakter taşıyan yollar özeti
        bağımsız hesapla aynı verir; alanları kaydıran iki ağaç aynı özeti vermez."""
        api, _ = kur()
        for yol in ('a","100644', "satir\nsonu", "sıfır\x00bayt", "ğüşiöç/İ.dart", "a\\b"):
            agac(api, HEAD).append({"path": yol, "mode": "100644", "type": "blob", "sha": "9" * 40})
        self.assertEqual(kapi.fark_ozeti(api, ANA, HEAD), (beklenen_ozet(api.yanitlar), 6))
        ozetler = set()
        for yollar in (("a", "b"), ("a\nb",), ("a,b",), ('a"],["b',)):
            api, _ = kur()
            for yol in yollar:
                agac(api, HEAD).append({"path": yol, "mode": "100644", "type": "blob", "sha": "9" * 40})
            ozetler.add(kapi.fark_ozeti(api, ANA, HEAD)[0])
        self.assertEqual(len(ozetler), 4)

    def test_izinli_kip_ve_tur_ciftleri(self) -> None:
        api, _ = kur()
        for i, (kip, tur) in enumerate(sorted(TUR.items())):
            agac(api, HEAD).append({"path": f"x/{i}", "mode": kip, "type": tur, "sha": "9" * 40})
        self.assertEqual(kapi.fark_ozeti(api, ANA, HEAD), (beklenen_ozet(api.yanitlar), 5))

    def test_esik_altinda_agac_okunmaz(self) -> None:
        api, ayar = tk.kur(copy.deepcopy(SENARYO["r1-temel"]))
        ayar["boyut_istisnasi"] = {"pr": PR, "fark_ozeti": "0" * 64, "satir": 1, "dosya": 1}
        h = hukum(api, ayar)
        self.assertEqual(h["hukum"], "yesil", h)
        self.assertNotIn("fark_ozeti", h["baglam"])


class GercekKayit(unittest.TestCase):
    def test_ayar_json_kaydi_gecerli_ve_tek_pr(self) -> None:
        k = tk.GERCEK_AYAR["boyut_istisnasi"]
        self.assertEqual(set(k), {"aciklama", "pr", "fark_ozeti", "satir", "dosya"})
        self.assertEqual((k["pr"], k["satir"], k["dosya"]), (288, 1698, 27))
        self.assertRegex(k["fark_ozeti"], r"^[0-9a-f]{64}$")


if __name__ == "__main__":
    unittest.main()
