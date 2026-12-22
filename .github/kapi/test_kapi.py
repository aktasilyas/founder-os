#!/usr/bin/env python3
"""kapi.py fixture testleri (GP-04, issue #265). Bağımlılıksız: python3 -m
unittest. `ci` içinde on-kontrol işinde koşar; ağ ve belirteç kullanmaz.

Senaryolar fixtures/senaryolar.json'dadır ve temel.json'un üzerine yazar.
Sahte API sayfa boyu 2'dir: her liste isteği kapi.py'nin sayfalama döngüsünden
geçer.
"""
from __future__ import annotations

import base64
import copy
import json
import os
import pathlib
import subprocess
import sys
import tempfile
import unittest
from unittest import mock

BURASI = pathlib.Path(__file__).resolve().parent
sys.path.insert(0, str(BURASI))

import kapi  # noqa: E402

FIX = BURASI / "fixtures"
TEMEL = json.loads((FIX / "temel.json").read_text(encoding="utf-8"))
SENARYOLAR = json.loads((FIX / "senaryolar.json").read_text(encoding="utf-8"))["senaryolar"]
NOBET = json.loads((FIX / "nobet.json").read_text(encoding="utf-8"))["senaryolar"]
HARITA = kapi.Harita.dosyadan()
GERCEK_AYAR = kapi.ayar_oku()


class SahteApi(kapi.Api):
    sayfa_boyu = 2

    def __init__(self, yanitlar: dict):
        self.yanitlar = yanitlar
        self.istekler: list[str] = []

    def _get(self, yol: str, params: dict) -> object:
        anahtar = yol + (f"@{params['ref']}" if "ref" in params else "")
        self.istekler.append(anahtar)
        if anahtar not in self.yanitlar:
            raise kapi.KapiHatasi(f"HTTP 404 (sahte): {anahtar}")
        deger = copy.deepcopy(self.yanitlar[anahtar])
        if isinstance(deger, dict) and "taban" in deger:
            return {"encoding": "base64", "content": base64.b64encode(json.dumps(deger["taban"]).encode()).decode()}
        if "page" not in params:
            return deger
        b, s = self.sayfa_boyu, params["page"]
        if params.get("per_page") != b:
            raise kapi.KapiHatasi("sahte: per_page beklenen değil")
        if isinstance(deger, list):
            return deger[(s - 1) * b : s * b]
        if isinstance(deger, dict):
            for k, v in deger.items():
                if isinstance(v, list):
                    return {**deger, k: v[(s - 1) * b : s * b]}
        raise kapi.KapiHatasi(f"sahte: sayfalanamaz: {anahtar}")


def birlestir(a: object, b: object) -> object:
    if isinstance(a, dict) and isinstance(b, dict):
        r = dict(a)
        for k, v in b.items():
            r[k] = birlestir(a[k], v) if k in a else v
        return r
    return copy.deepcopy(b)


def ayarla(y: dict, islemler: dict) -> None:
    """'a|b|0' yolu: değer null ise siler, son parça '+' ise listeye ekler."""
    for yol, v in islemler.items():
        *ust, son = yol.split("|")
        hedef = y
        for p in ust:
            hedef = hedef[int(p) if isinstance(hedef, list) else p]
        if son == "+":
            hedef.append(copy.deepcopy(v))
            continue
        k = int(son) if isinstance(hedef, list) else son
        if v is None:
            del hedef[k]
        else:
            hedef[k] = copy.deepcopy(v)


def kur(sen: dict) -> tuple[SahteApi, dict]:
    y = copy.deepcopy(TEMEL["yanitlar"])
    if sen.get("kanit"):  # issue #312: ağır işleri atlanmış main koşusu
        y.update(copy.deepcopy(TEMEL["kanit"]["yanitlar"]))
        ayarla(y, TEMEL["kanit"]["ayarla"])
    uret = sen.get("uret_dosyalar")
    if uret:
        dosyalar = []
        for i in range(uret["sayi"]):
            d = {
                "filename": uret["filename"].format(i=i),
                "status": uret["status"],
                "additions": uret["additions"],
                "deletions": uret["deletions"],
                "changes": uret["additions"] + uret["deletions"],
            }
            if "previous_filename" in uret:
                d["previous_filename"] = uret["previous_filename"].format(i=i)
            dosyalar.append(d)
        y["pulls/7/files"] = dosyalar
    for k, v in sen.get("yanitlar", {}).items():
        if v is None:
            y.pop(k, None)
        else:
            y[k] = copy.deepcopy(v)
    for k, v in sen.get("yamalar", {}).items():
        y[k] = birlestir(y[k], v)
    ayarla(y, sen.get("ayarla", {}))
    ayar = birlestir(copy.deepcopy(GERCEK_AYAR), TEMEL["ayar"])
    ayar = birlestir(ayar, sen.get("ayar", {}))
    return SahteApi(y), ayar


def kodlar(liste: list) -> set[str]:
    return {n["kod"] for n in liste}


def kabuk_yasak(*a, **k):
    raise AssertionError("kapi.py karar sırasında süreç başlattı")


class HukumSenaryolari(unittest.TestCase):
    """Kabul (B) maddeleri ve denetçi sınırlarının fixture'ları."""

    def setUp(self) -> None:
        self.yamalar = [
            mock.patch.object(subprocess, "run", kabuk_yasak),
            mock.patch.object(subprocess, "Popen", kabuk_yasak),
            mock.patch.object(os, "system", kabuk_yasak),
        ]
        for y in self.yamalar:
            y.start()

    def tearDown(self) -> None:
        for y in self.yamalar:
            y.stop()

    def test_senaryolar(self) -> None:
        adlar = [s["ad"] for s in SENARYOLAR]
        self.assertEqual(len(adlar), len(set(adlar)), "senaryo adı yinelenmiş")
        for sen in SENARYOLAR:
            with self.subTest(senaryo=sen["ad"], kabul=sen.get("kabul")):
                api, ayar = kur(sen)
                h = kapi.karar(api, TEMEL["depo"], TEMEL["pr"], HARITA, ayar)
                b = sen["beklenen"]
                ozet = json.dumps({"nedenler": h["nedenler"], "sinif": h["sinif"]}, ensure_ascii=False)
                self.assertEqual(h["hukum"], b["hukum"], ozet)
                if "sinif" in b:
                    self.assertEqual(h["sinif"], b["sinif"], ozet)
                self.assertLessEqual(set(b.get("nedenler", [])), kodlar(h["nedenler"]), ozet)
                self.assertFalse(set(b.get("nedenler_yok", [])) & kodlar(h["nedenler"]), ozet)
                self.assertLessEqual(set(b.get("sinif_nedenleri", [])), kodlar(h["sinif_nedenleri"]), ozet)
                self.assertFalse(set(b.get("sinif_nedenleri_yok", [])) & kodlar(h["sinif_nedenleri"]), ozet)
                self.assertLessEqual(set(b.get("bilgiler", [])), kodlar(h["bilgiler"]), ozet)
                if "dur1_istenir" in b:
                    self.assertEqual(h["dur1_istenir"], b["dur1_istenir"])
                if h["hukum"] == "yesil":
                    # Karar 4: yeşil hüküm bağlandığı veriyi taşır.
                    for alan in ("head_sha", "ana_sha", "birlesim_sha", "birlesim_ebeveynleri", "is_akisi_kimligi",
                                 "is_akisi_yolu", "kosu_kimligi", "kosu_denemesi", "isler", "kosu_uygulamasi",
                                 "main_gerisinde", "birlesim_agaci", "head_agaci", "main_sayimi"):
                        self.assertIn(alan, h["baglam"], alan)

    def test_ayni_agac_fark_siniri(self) -> None:
        api, ayar = kur({"kanit": True})
        dosya = {"filename": "docs/flutter/a.md", "status": "modified"}
        api.yanitlar[f"compare/{'f0' * 20}...{'b2' * 20}"]["files"] = [dosya] * kapi.FARK_SINIRI
        h = kapi.karar(api, TEMEL["depo"], TEMEL["pr"], HARITA, ayar)
        self.assertIn("ayni-agac-fark-eksik", kodlar(h["nedenler"]))

    def test_ayni_agac_kabul_baglami(self) -> None:
        """Issue #314: yeşil hüküm yolu ve kaynağı (PR, koşu, deneme, M, sayım) taşır."""
        api, ayar = kur({"kanit": True})
        h = kapi.karar(api, TEMEL["depo"], TEMEL["pr"], HARITA, ayar)
        self.assertEqual(h["hukum"], "yesil", h["nedenler"])
        self.assertEqual(h["baglam"]["main_yolu"], "ayni-agac")
        kaynak = {k: h["baglam"]["ayni_agac"].get(k) for k in ("kaynak_pr", "kaynak_kosu", "kaynak_deneme", "kaynak_m")}
        self.assertEqual(kaynak, {"kaynak_pr": 6, "kaynak_kosu": 700, "kaynak_deneme": 1, "kaynak_m": "c5" * 20})
        self.assertEqual(h["baglam"]["main_sayimi"], {"linux": 1245, "mobil": 2353})
        api, ayar = kur({})
        self.assertEqual(kapi.karar(api, TEMEL["depo"], TEMEL["pr"], HARITA, ayar)["baglam"]["main_yolu"], "tam")

    def test_etki_main_baglami(self) -> None:
        """Issue #367 ikinci adım: yeşil hüküm main yolunu ve her grubun
        çapasını (commit, adım) taşır; sayım çapalardan birleşir."""
        for ad, capalar in (
            ("etki-main-mobil-capa-onceki", {"kopru": ("f0" * 20, 1), "mobil": ("b2" * 20, 0)}),
            ("etki-main-belge-iki-capa", {"kopru": ("f0" * 20, 1), "mobil": ("f0" * 20, 1)}),
            ("etki-main-gunun-ilki-tam", {"kopru": ("b2" * 20, 0), "mobil": ("b2" * 20, 0)}),
            ("etki-main-yeniden-kosu-tam", {"kopru": ("b2" * 20, 0), "mobil": ("b2" * 20, 0)}),
        ):
            with self.subTest(senaryo=ad):
                api, ayar = kur(next(s for s in SENARYOLAR if s["ad"] == ad))
                h = kapi.karar(api, TEMEL["depo"], TEMEL["pr"], HARITA, ayar)
                self.assertEqual(h["hukum"], "yesil", h["nedenler"])
                self.assertEqual(h["baglam"]["main_yolu"], "etki")
                self.assertEqual({k: (v["sha"], v["adim"]) for k, v in h["baglam"]["main_capalari"].items()}, capalar)
                self.assertEqual(h["baglam"]["main_sayimi"], {"linux": 1245, "mobil": 2353})

    def test_sayfalama_ucuncu_sayfayi_okur(self) -> None:
        sen = next(s for s in SENARYOLAR if s["ad"] == "sayfalama")
        api, ayar = kur(sen)
        kapi.karar(api, TEMEL["depo"], TEMEL["pr"], HARITA, ayar)
        self.assertGreaterEqual(api.istekler.count("pulls/7/files"), 3)

    def test_kabuk_ozel_karakter_ciktiya_ham_gecmez(self) -> None:
        sen = next(s for s in SENARYOLAR if s["ad"] == "kabuk-ozel-karakterli-baslik-ve-dal")
        api, ayar = kur(sen)
        h = kapi.karar(api, TEMEL["depo"], TEMEL["pr"], HARITA, ayar)
        metin = "\n".join(kapi.hukum_ozeti(h))
        for yasak in ("$(", "`", "::error", "::set-output", "|&"):
            self.assertNotIn(yasak, metin)
        baslik = TEMEL["yanitlar"]["pulls/7"]["title"]
        g = kapi.guvenli(sen["yamalar"]["pulls/7"]["title"])
        self.assertNotIn("$", g)
        self.assertNotIn("`", g)
        self.assertNotIn("::", g)
        self.assertNotIn("\n", g)
        self.assertTrue(baslik)

    def test_karar_3_eski_hukme_dayanmaz(self) -> None:
        """Aynı HEAD'de onay geri çekilince yeniden sorgu kırmızı verir."""
        sen = next(s for s in SENARYOLAR if s["ad"] == "r3-onayli")
        api, ayar = kur(sen)
        ilk = kapi.karar(api, TEMEL["depo"], TEMEL["pr"], HARITA, ayar)
        self.assertEqual(ilk["hukum"], "yesil")
        api.yanitlar["pulls/7/reviews"].append(
            {"user": {"login": "kurucu"}, "state": "DISMISSED", "commit_id": ilk["baglam"]["head_sha"]}
        )
        ikinci = kapi.karar(api, TEMEL["depo"], TEMEL["pr"], HARITA, ayar)
        self.assertEqual(ikinci["hukum"], "kirmizi")
        api.yanitlar["issues/1/timeline"] = [
            {"event": "labeled", "label": {"name": "DUR"}, "actor": {"login": "makine"}, "performed_via_github_app": None}
        ]
        ucuncu = kapi.karar(api, TEMEL["depo"], TEMEL["pr"], HARITA, ayar)
        self.assertIn("dur-etkin", kodlar(ucuncu["nedenler"]))

    def test_sahte_denetimler_hic_okunmaz(self) -> None:
        """Fark 3 (f): başka kimliğin yazdığı kapi/ci denetimi okunmaz."""
        api, ayar = kur({})
        kapi.karar(api, TEMEL["depo"], TEMEL["pr"], HARITA, ayar)
        # İzinli check-run okumaları yalnız doğrulanmış koşuların sayim işinin
        # notlarıdır: main push koşusu (8006) ve PR'ın ci koşusu (9006;
        # GP-04b madde 6, PR sayımı korunan yoldan). Commit'e yazılmış
        # denetimler hiç okunmaz.
        okunan = [i for i in api.istekler if "check-runs" in i]
        self.assertTrue(okunan)
        self.assertEqual(set(okunan), {"check-runs/8006/annotations", "check-runs/9006/annotations"})

    def test_olay_taban_alani_kaynak_alinmaz(self) -> None:
        """Karar 4: PR nesnesindeki base.sha (olayın taşıdığı) değil güncel main."""
        api, ayar = kur({})
        h = kapi.karar(api, TEMEL["depo"], TEMEL["pr"], HARITA, ayar)
        self.assertEqual(h["baglam"]["ana_sha"], "b2" * 20)
        self.assertNotEqual(h["baglam"]["ana_sha"], TEMEL["yanitlar"]["pulls/7"]["base"]["sha"])


class DenetimYaz(unittest.TestCase):
    """Düzeltme turu 1 madde 2: yazmadan önce yeniden doğrulama."""

    def ilk(self, ad: str) -> tuple[SahteApi, dict, dict]:
        sen = next(s for s in SENARYOLAR if s["ad"] == ad)
        api, ayar = kur(sen)
        hk = kapi.karar(api, TEMEL["depo"], TEMEL["pr"], HARITA, ayar)
        self.assertEqual(hk["hukum"], "yesil", hk["nedenler"])
        return api, ayar, hk

    def govde(self, api: SahteApi, ayar: dict, hk: dict) -> dict:
        g = kapi.denetim_govdesi(api, TEMEL["depo"], hk, HARITA, ayar)
        self.assertIsNotNone(g)
        self.assertEqual(g["name"], "kapi")
        self.assertEqual(g["head_sha"], hk["baglam"]["head_sha"])
        return g

    def test_degismeyen_hukum_yesil_yazilir(self) -> None:
        api, ayar, hk = self.ilk("r1-temel")
        self.assertEqual(self.govde(api, ayar, hk)["conclusion"], "success")

    def test_kirmizi_hukum_yesil_yazilmaz(self) -> None:
        api, ayar, hk = self.ilk("r1-temel")
        hk = copy.deepcopy(hk)
        hk["hukum"] = "kirmizi"
        self.assertEqual(self.govde(api, ayar, hk)["conclusion"], "failure")

    def test_head_degisti(self) -> None:
        api, ayar, hk = self.ilk("r1-temel")
        api.yanitlar["pulls/7"]["head"]["sha"] = "d4" * 20
        self.assertEqual(self.govde(api, ayar, hk)["conclusion"], "failure")

    def test_main_degisti(self) -> None:
        api, ayar, hk = self.ilk("r1-temel")
        api.yanitlar["git/ref/heads/main"] = {"object": {"sha": "d4" * 20}}
        self.assertEqual(self.govde(api, ayar, hk)["conclusion"], "failure")

    def test_birlesim_degisti(self) -> None:
        api, ayar, hk = self.ilk("r1-temel")
        api.yanitlar["pulls/7"]["merge_commit_sha"] = "d4" * 20
        self.assertEqual(self.govde(api, ayar, hk)["conclusion"], "failure")

    def test_onay_geri_cekildi(self) -> None:
        api, ayar, hk = self.ilk("r3-onayli")
        api.yanitlar["pulls/7/reviews"].append({"user": {"login": "kurucu"}, "state": "DISMISSED", "commit_id": "a1" * 20})
        g = self.govde(api, ayar, hk)
        self.assertEqual(g["conclusion"], "failure")
        self.assertIn("onay-yok", g["output"]["summary"])

    def test_dur_kondu(self) -> None:
        api, ayar, hk = self.ilk("r1-temel")
        api.yanitlar["issues/1/timeline"] = [
            {"event": "labeled", "label": {"name": "DUR"}, "actor": {"login": "makine"}, "performed_via_github_app": None}
        ]
        g = self.govde(api, ayar, hk)
        self.assertEqual(g["conclusion"], "failure")
        self.assertIn("dur-etkin", g["output"]["summary"])

    def test_pr_kapandi(self) -> None:
        api, ayar, hk = self.ilk("r1-temel")
        api.yanitlar["pulls/7"]["state"] = "closed"
        self.assertEqual(self.govde(api, ayar, hk)["conclusion"], "failure")

    def test_baglam_alani_eksik(self) -> None:
        api, ayar, hk = self.ilk("r1-temel")
        hk = copy.deepcopy(hk)
        del hk["baglam"]["birlesim_agaci"]
        self.assertEqual(self.govde(api, ayar, hk)["conclusion"], "failure")

    def test_headsiz_hukum_yazilmaz(self) -> None:
        api, ayar, hk = self.ilk("r1-temel")
        hk = copy.deepcopy(hk)
        hk["baglam"]["head_sha"] = "$(id)"
        self.assertIsNone(kapi.denetim_govdesi(api, TEMEL["depo"], hk, HARITA, ayar))


class HaritaTestleri(unittest.TestCase):
    def test_gercek_yollar_yml_okunur(self) -> None:
        self.assertTrue(HARITA.listeler["R3"])

    def test_talimat_dosyalari_her_derinlikte_r3(self) -> None:
        for yol in ("AGENTS.md", "bridge/AGENTS.md", "a/b/c/d/AGENTS.override.md", "CLAUDE.md", "x/y/CLAUDE.local.md",
                    ".claude/skills/fos-yurut/SKILL.md", "mobile/.claude/settings.json", ".agents/skills/a/SKILL.md",
                    "derin/.codex/config.toml", "a/.mcp.json", "b/.claude.json", "mobile/.gitattributes"):
            with self.subTest(yol=yol):
                self.assertEqual(HARITA.sinif(yol), "R3")

    def test_gp08_talimat_zinciri_r3(self) -> None:
        # GP-08 kabul eki 2: yeni yolların sınıfı (issue #286).
        for yol in ("AGENTS.md", "CLAUDE.md", ".claude/settings.json", ".github/ci/talimat.py",
                    ".github/ci/test_talimat.py", ".github/workflows/ci.yml",
                    ".claude/skills/fos-lider/SKILL.md", ".agents/skills/fos-lider/SKILL.md",
                    ".claude/skills/fos-yurut/SKILL.md", ".agents/skills/fos-yurut/SKILL.md",
                    "docs/yonetim/ISLETIM.md", "docs/yonetim/KARARLAR.md", "docs/yonetim/P0.md",
                    "docs/yonetim/GECIS-MATRISI.md"):
            with self.subTest(yol=yol):
                self.assertEqual(HARITA.sinif(yol), "R3")

    def test_siniflar(self) -> None:
        beklenen = {
            ".github/kapi/yollar.yml": "R3",
            ".github/CODEOWNERS": "R3",
            "bridge/src/FounderOs.Bridge/Api/PairEndpoints.cs": "R3",
            "bridge/tests/FounderOs.Bridge.Tests/FounderOs.Bridge.Tests.csproj": "R3",
            "docs/superpowers/KARARLAR.md": "R3",
            "bridge/src/FounderOs.Bridge/Application/JobRunner.cs": "R2",
            "bridge/src/FounderOs.Bridge/Domain/CompanyMemory.cs": "R2",
            "bridge/tests/FounderOs.Bridge.Tests/Fixtures/a.json": "R2",
            "mobile/lib/app/bootstrap.dart": "R2",
            "mobile/pubspec.yaml": "R2",
            "mobile/test/drift/x_test.dart": "R2",
            "araclar/yeni.sh": "R2",
            "mobile/lib/ui/ekran.dart": "R1",
            "mobile/test/ui/ekran_test.dart": "R1",
            "docs/not.md": "R0",
            "README.md": "R0",
        }
        for yol, sinif in beklenen.items():
            with self.subTest(yol=yol):
                self.assertEqual(HARITA.sinif(yol), sinif)

    def test_cakismada_yuksek_sinif(self) -> None:
        # Ek A'nın R1 'Domain kalanı' satırı bridge/src/** (R2) ile çakışır;
        # issue #265: çakışmada yüksek sınıf. Raporda erişilemeyen satır olarak yazılı.
        self.assertEqual(HARITA.sinif("bridge/src/FounderOs.Bridge/Domain/Idea.cs"), "R2")

    def test_desen_dili(self) -> None:
        self.assertTrue(kapi.desen_derle("a/*.md").fullmatch("a/b.md"))
        self.assertFalse(kapi.desen_derle("a/*.md").fullmatch("a/x/b.md"))
        self.assertTrue(kapi.desen_derle("**/x.md").fullmatch("x.md"))
        self.assertTrue(kapi.desen_derle("**/x.md").fullmatch("a/b/x.md"))
        self.assertFalse(kapi.desen_derle("a/**").fullmatch("a"))
        self.assertTrue(kapi.desen_derle("a/{b,c}.dart").fullmatch("a/c.dart"))
        self.assertFalse(kapi.desen_derle("a/{b,c}.dart").fullmatch("a/d.dart"))
        for kotu in ("a/**b", "/a", "a/[bc]", "a/{b"):
            with self.subTest(desen=kotu), self.assertRaises(kapi.KapiHatasi):
                kapi.desen_derle(kotu)

    def test_yollar_okuyucu_kapali_hata(self) -> None:
        metin = (BURASI / "yollar.yml").read_text(encoding="utf-8")
        for bozuk in (metin + "\nR4:\n  - \"a\"\n", metin.replace('  - ".github/**"', "  - .github/**"),
                      metin + "\n  bilinmeyen satır\n", metin.replace("surum: 1", "surum: 2"),
                      metin.replace('  - "docs/teknik/**"', '  - ".github/**"')):
            with self.subTest(), self.assertRaises(kapi.KapiHatasi):
                kapi.yollar_oku(bozuk)

    def test_esdeger_okuyucu_denetimi(self) -> None:
        # Issue #314 (PR #315 incelemesi): esdeger yalnız docs/ altında ve R3 ile çakışmaz.
        metin = (BURASI / "yollar.yml").read_text(encoding="utf-8")
        for desen in ("docs/**", "docs/yonetim/**", "README.md", ".claude/**", "*.md", "{docs,a}/b.md"):
            with self.subTest(desen=desen), self.assertRaisesRegex(kapi.KapiHatasi, "esdeger yalnız docs/"):
                kapi.yollar_oku(metin.replace('  - "docs/teknik/**"', f'  - "{desen}"'))
        self.assertEqual(kapi.ornek_yol("bridge/src/**/Api/{A,B}.cs"), "bridge/src/Api/A.cs")

    def test_yollar_denetimi(self) -> None:
        r = kapi.yollar_denetimi(HARITA, ["README.md", "docs/a.md", "bridge/src/P/Domain/A.cs", "x/y.txt"])
        self.assertEqual(r["listelenmeyen_dosya"], 1)
        self.assertIn("R1 bridge/src/**/Domain/**", r["erisilemeyen"])
        self.assertIn("R3 .github/**", r["hicbir_dosyaya_uymayan"])


class KodSahipleri(unittest.TestCase):
    """CODEOWNERS: her R3 deseni yalnız kurucuya ait; fazla ya da eksik satır yok."""

    def test_r3_desenleri_kurucuda(self) -> None:
        metin = (BURASI.parent / "CODEOWNERS").read_text(encoding="utf-8")
        satirlar = [s.split() for s in metin.splitlines() if s.strip() and not s.lstrip().startswith("#")]
        for s in satirlar:
            self.assertEqual(s[1:], ["@" + GERCEK_AYAR["kurucu"]], s)
        desenler = [s[0] for s in satirlar]
        self.assertEqual(len(desenler), len(set(desenler)), "CODEOWNERS'ta yinelenen desen")
        r3 = kapi.yollar_oku((BURASI / "yollar.yml").read_text(encoding="utf-8"))["R3"]
        self.assertEqual(set(desenler), set(r3))
        # CODEOWNERS {a,b} seçeneğini tanımaz.
        self.assertFalse([d for d in desenler if "{" in d])


class Nobet(unittest.TestCase):
    def test_nobet_senaryolari(self) -> None:
        for sen in NOBET:
            with self.subTest(senaryo=sen["ad"]):
                # GP-05b (issue #280): gerçek ayar artık dolu. nobet.json
                # senaryoları kimliği ve Kontrol issue'sunu tanımsız tabanın
                # üzerine yazar (ör. uygulama-kimligi-tanimsiz); taban o hâlde kalır.
                taban = {**copy.deepcopy(GERCEK_AYAR), "kapi_uygulama_kimligi": None, "kontrol_issue": None}
                ayar = birlestir(taban, sen.get("ayar", {}))
                sonuc = kapi.nobet(SahteApi(copy.deepcopy(sen["yanitlar"])), ayar)
                self.assertEqual(sonuc["dur1_istenir"], sen["beklenen"]["dur1_istenir"], sonuc)
                self.assertLessEqual(set(sen["beklenen"].get("nedenler", [])), kodlar(sonuc["nedenler"]), sonuc)
                if "dur1_yururlukte" in sen["beklenen"]:
                    self.assertEqual(sonuc.get("dur1_yururlukte"), sen["beklenen"]["dur1_yururlukte"])


class Girdiler(unittest.TestCase):
    def test_pr_listesi(self) -> None:
        with mock.patch.dict(os.environ, {"PR_LISTESI": "[7, 5, 7]", "PR_GIRDI": ""}):
            self.assertEqual(kapi.pr_listesi(None), [5, 7])
        with mock.patch.dict(os.environ, {"PR_LISTESI": "[]", "PR_GIRDI": "12"}):
            self.assertEqual(kapi.pr_listesi(None), [12])
        for kotu in ("7; rm -rf /", "$(id)", "0", "-1", "1e3"):
            with self.subTest(girdi=kotu), self.assertRaises(kapi.KapiHatasi):
                kapi.pr_listesi(kotu)

    def test_gercek_ayar(self) -> None:
        self.assertEqual(GERCEK_AYAR["beklenen_isler"],
                         ["ci-kopru", "ci-kopru-windows", "ci-mobil", "ci-mobil-altin", "ci-mobil-apk", "sayim"])
        # GP-05b (issue #280): kapının üç ayarı dolu.
        self.assertIs(type(GERCEK_AYAR["kontrol_issue"]), int)
        self.assertEqual(GERCEK_AYAR["kontrol_issue"], 281)
        self.assertIs(type(GERCEK_AYAR["kapi_uygulama_kimligi"]), int)
        self.assertEqual(GERCEK_AYAR["kapi_uygulama_kimligi"], 6031604)
        self.assertIsInstance(GERCEK_AYAR["makine_kullanicisi"], str)
        self.assertEqual(GERCEK_AYAR["makine_kullanicisi"], "aktasilyas-ajan")
        self.assertIs(GERCEK_AYAR["tuzak_teli"], False)
        self.assertEqual(GERCEK_AYAR["on_is"], "on-kontrol")
        # Issue #352: iş bağı açık, çalışıyor etiketi tanımlı.
        self.assertIs(GERCEK_AYAR["is_bagi"], True)
        self.assertIsInstance(GERCEK_AYAR["etiketler"]["calisiyor"], str)
        self.assertTrue(GERCEK_AYAR["etiketler"]["calisiyor"])
        # Issue #340: main itme koşusunda atlama kapalıdır (her koşu tam matris).
        self.assertIs(GERCEK_AYAR["on_kontrol_atlama"], False)
        # Issue #367: etki matrisi iki grupla açık; gruplar beklenen işleri
        # (sayim dışında) tam ve ayrık böler, dört sayım ortamını kapsar.
        etki = kapi.etki_coz(GERCEK_AYAR)
        self.assertEqual(sorted(etki), ["kopru", "mobil"])
        self.assertEqual(sorted(i for g in etki.values() for i in g["isler"]),
                         sorted(set(GERCEK_AYAR["beklenen_isler"]) - {"sayim"}))
        self.assertEqual(sorted(o for g in etki.values() for o in g["ortamlar"]),
                         ["linux", "mobil", "mobil-altin", "windows"])
        self.assertEqual(etki["kopru"]["desenler"], ["bridge/**"])
        self.assertEqual(etki["mobil"]["desenler"], ["mobile/**"])
        # İkinci adım kabul yolu main'de, ama kapalı: main koşusu tam kalır.
        self.assertIs(GERCEK_AYAR["etki_main"], True)
        self.assertEqual(GERCEK_AYAR["etki_main_adim"], 10)
        # IT-367-2: taban.json'daki her ortam tam bir grubun ortamıdır; çapadan
        # gelmeyen ortam `taban-sayim-yok` ile kırmızıdır (etki-main-capa-ortam-yok).
        taban = json.loads((BURASI / "taban.json").read_text(encoding="utf-8"))
        ortamlar = [o for g in GERCEK_AYAR["etki"].values() for o in g["ortamlar"]]
        self.assertEqual(sorted(ortamlar), sorted(o for o, d in taban.items() if isinstance(d, dict) and "gecen_en_az" in d))

    def test_belirtecsiz_api_kapali_hata(self) -> None:
        with self.assertRaises(kapi.KapiHatasi):
            kapi.GitHubApi("ornek/depo", "")
        with self.assertRaises(kapi.KapiHatasi):
            kapi.GitHubApi("ornek/depo;id", "x")


class PrsizKosu(unittest.TestCase):
    """GP-05b madde 9 (issue #280): main itmesinde ve zamanlanmış ci
    koşusunda PR yoktur; hukum boş liste yazar, denetim-yaz hiçbir şey
    yazmadan 0 döner. Dosya yoksa ya da biçimi bozuksa kapalı-hata (1)."""

    ORTAM = {"GITHUB_REPOSITORY": "ornek/depo", "GH_TOKEN": "x", "KAPI_BELIRTECI": "y",
             "PR_LISTESI": "[]", "PR_GIRDI": "", "GITHUB_STEP_SUMMARY": ""}

    def setUp(self) -> None:
        self.klasor = tempfile.TemporaryDirectory()
        self.addCleanup(self.klasor.cleanup)
        self.dosya = pathlib.Path(self.klasor.name) / "hukum.json"
        ortam = mock.patch.dict(os.environ, self.ORTAM)
        ortam.start()
        self.addCleanup(ortam.stop)
        # Ağa çıkan her istek testi kırar.
        istek = mock.patch.object(kapi.GitHubApi, "_istek", side_effect=AssertionError("ağ isteği"))
        istek.start()
        self.addCleanup(istek.stop)

    def yaz(self) -> int:
        return kapi.main(["denetim-yaz", "--sonuc", str(self.dosya)])

    def test_hukum_prsiz_bos_liste_yazar(self) -> None:
        self.assertEqual(kapi.main(["hukum", "--cikti", str(self.dosya)]), 0)
        self.assertEqual(json.loads(self.dosya.read_text(encoding="utf-8")), [])

    def test_prsiz_zincir_yesil_ve_denetimsiz(self) -> None:
        self.assertEqual(kapi.main(["hukum", "--cikti", str(self.dosya)]), 0)
        self.assertEqual(self.yaz(), 0)

    def test_bos_liste_denetim_yazmaz(self) -> None:
        self.dosya.write_text("[]", encoding="utf-8")
        self.assertEqual(self.yaz(), 0)

    def test_dosya_yok_kapali_hata(self) -> None:
        self.assertEqual(self.yaz(), 1)

    def test_bozuk_bicim_kapali_hata(self) -> None:
        for icerik in ("", "{", "{}", "null", '{"pr": 7}', "[1]", '["7"]', "[null]"):
            with self.subTest(icerik=icerik):
                self.dosya.write_text(icerik, encoding="utf-8")
                self.assertEqual(self.yaz(), 1)

    def test_okunamayan_dosya_kapali_hata(self) -> None:
        self.dosya.mkdir()
        self.assertEqual(self.yaz(), 1)


class OnKontrol(unittest.TestCase):
    """Issue #313: ön işin atlama kararı geçici git deposunda. Yalnız liste içi
    belge değişikliği olan iki ebeveynli birleşme atla=true; geri kalan her
    durum atla=false."""

    def setUp(self) -> None:
        self._gecici = tempfile.TemporaryDirectory()
        self.kok = pathlib.Path(self._gecici.name) / "depo"
        self.kok.mkdir()
        self.env = {
            **os.environ,
            "GIT_CEILING_DIRECTORIES": self._gecici.name,
            "GIT_AUTHOR_NAME": "t", "GIT_AUTHOR_EMAIL": "t@ornek.invalid",
            "GIT_COMMITTER_NAME": "t", "GIT_COMMITTER_EMAIL": "t@ornek.invalid",
        }
        self.git("init", "-q", "-b", "main")
        self.yaz("docs/teknik/a.md", "a")
        self.yaz("src/x.ts", "x")
        self.git("add", "-A")
        self.git("commit", "-q", "-m", "taban")

    def tearDown(self) -> None:
        self._gecici.cleanup()

    def git(self, *arg: str) -> str:
        return subprocess.run(
            ["git", "-c", "commit.gpgsign=false", *arg], cwd=self.kok, env=self.env,
            check=True, capture_output=True, text=True,
        ).stdout

    def yaz(self, yol: str, icerik: str) -> None:
        f = self.kok / yol
        f.parent.mkdir(parents=True, exist_ok=True)
        f.write_text(icerik, encoding="utf-8")

    def dal(self, islem) -> None:
        """is dalında islem'i commit'ler ve main'e --no-ff birleştirir."""
        self.git("checkout", "-q", "-b", "is")
        islem()
        self.git("add", "-A")
        self.git("commit", "-q", "-m", "is")
        self.git("checkout", "-q", "main")
        self.git("merge", "-q", "--no-ff", "-m", "birlesim", "is")

    def karar(self, olay: object = "push", deneme: object = "1") -> tuple[bool, str]:
        with mock.patch.dict(os.environ, self.env, clear=True):
            return kapi.on_kontrol(HARITA, olay, deneme, self.kok)

    def yanlis(self, parca: str, **k) -> None:
        atla, neden = self.karar(**k)
        self.assertFalse(atla, neden)
        self.assertIn(parca, neden)

    def test_liste_ici_belge_birlesmesi_atlar(self) -> None:
        self.dal(lambda: self.yaz("docs/teknik/a.md", "b"))
        atla, neden = self.karar()
        self.assertTrue(atla, neden)

    def test_tek_ebeveyn(self) -> None:
        self.yaz("docs/teknik/a.md", "b")
        self.git("commit", "-q", "-am", "dogrudan")
        self.yanlis("iki ebeveynli değil (1)")

    def test_uc_ebeveyn(self) -> None:
        for ad in ("b1", "b2"):
            self.git("checkout", "-q", "-b", ad, "main")
            self.yaz(f"docs/teknik/{ad}.md", ad)
            self.git("add", "-A")
            self.git("commit", "-q", "-m", ad)
        self.git("checkout", "-q", "main")
        self.git("merge", "-q", "--no-ff", "-m", "ahtapot", "b1", "b2")
        self.yanlis("iki ebeveynli değil (3)")

    def test_agac_farki(self) -> None:
        self.git("checkout", "-q", "-b", "is")
        self.yaz("docs/teknik/a.md", "b")
        self.git("commit", "-q", "-am", "is")
        self.git("checkout", "-q", "main")
        self.yaz("docs/flutter/c.md", "c")
        self.git("add", "-A")
        self.git("commit", "-q", "-m", "main ilerledi")
        self.git("merge", "-q", "--no-ff", "-m", "birlesim", "is")
        self.yanlis("tree(HEAD) != tree(HEAD^2)")

    def test_farkta_github(self) -> None:
        self.dal(lambda: self.yaz(".github/kapi/yeni.txt", "x"))
        self.yanlis("farkta .github yolu")

    def test_liste_disi_yol(self) -> None:
        self.dal(lambda: self.yaz("src/x.ts", "y"))
        self.yanlis("listesi dışı yol: src/x.ts")

    def test_liste_icinde_r3_yolu(self) -> None:
        self.dal(lambda: self.yaz("docs/reference/AGENTS.md", "x"))
        self.yanlis("R3 yolu: docs/reference/AGENTS.md")

    def test_yeniden_adlandirma_iki_ad(self) -> None:
        self.dal(lambda: self.git("mv", "docs/teknik/a.md", "src/a.md"))
        self.yanlis("listesi dışı yol: src/a.md")

    def test_yeniden_adlandirma_listeye(self) -> None:
        self.dal(lambda: self.git("mv", "src/x.ts", "docs/teknik/x.ts"))
        self.yanlis("listesi dışı yol: src/x.ts")

    def test_silme(self) -> None:
        self.dal(lambda: self.git("rm", "-q", "src/x.ts"))
        self.yanlis("listesi dışı yol: src/x.ts")

    def test_deneme_2(self) -> None:
        self.dal(lambda: self.yaz("docs/teknik/a.md", "b"))
        self.yanlis("deneme 1 değil", deneme="2")

    def test_olay_pull_request(self) -> None:
        self.dal(lambda: self.yaz("docs/teknik/a.md", "b"))
        for olay in ("pull_request", None, ""):
            with self.subTest(olay=olay):
                self.yanlis("olay push değil", olay=olay)

    def test_git_hatasi(self) -> None:
        bos = pathlib.Path(self._gecici.name) / "bos"
        bos.mkdir()
        self.kok = bos
        self.yanlis("git hatası")

    # Issue #367: ci.yml ön işinin grup kararı (yalnız eniyileme).
    def etki(self, olay: object = "pull_request") -> dict:
        with mock.patch.dict(os.environ, self.env, clear=True):
            return kapi.etki_ciktisi(HARITA, GERCEK_AYAR, olay, self.kok)[0]

    def test_etki_mobil(self) -> None:
        self.dal(lambda: (self.yaz("mobile/lib/a.dart", "a"), self.yaz("docs/flutter/a.md", "a")))
        self.assertEqual(self.etki(), {"kopru": False, "mobil": True})

    def test_etki_kopru(self) -> None:
        self.dal(lambda: self.yaz("bridge/src/a.cs", "a"))
        self.assertEqual(self.etki(), {"kopru": True, "mobil": False})

    def test_etki_yalniz_esdeger_belge(self) -> None:
        self.dal(lambda: self.yaz("docs/teknik/a.md", "b"))
        self.assertEqual(self.etki(), {"kopru": False, "mobil": False})

    def test_etki_tam_matris_durumlari(self) -> None:
        tam = {"kopru": True, "mobil": True}
        for ad, yol in (("github", ".github/ci/x.py"), ("r3", "mobile/analysis_options.yaml"),
                        ("liste dışı belge", "docs/not.md"), ("ortak", "README.md"), ("dondurulmuş", "src/x.ts")):
            with self.subTest(ad=ad):
                self.setUp()
                self.dal(lambda: (self.yaz("mobile/lib/a.dart", "a"), self.yaz(yol, "yeni")))
                self.assertEqual(self.etki(), tam)

    def test_etki_yeniden_adlandirma_ve_silme(self) -> None:
        self.git("mv", "src/x.ts", "bridge-eski.cs")
        self.yaz("bridge/src/eski.cs", "e")
        self.git("add", "-A")
        self.git("commit", "-q", "-m", "hazirlik")
        (self.kok / "mobile/lib").mkdir(parents=True)
        self.dal(lambda: self.git("mv", "bridge/src/eski.cs", "mobile/lib/yeni.dart"))
        self.assertEqual(self.etki(), {"kopru": True, "mobil": True})

    def test_etki_push_ve_tek_ebeveyn_tam(self) -> None:
        tam = {"kopru": True, "mobil": True}
        self.yaz("mobile/lib/a.dart", "a")
        self.git("add", "-A")
        self.git("commit", "-q", "-m", "tek")
        self.assertEqual(self.etki(), tam)
        self.dal(lambda: self.yaz("mobile/lib/b.dart", "b"))
        for olay in ("push", None, ""):
            self.assertEqual(self.etki(olay), tam)

    def test_etki_push_on_is_ve_kapi_ayni(self) -> None:
        """IT-367-2 (3): push olayında ön işin yerel git kararı ile kapının
        API verisinden kararı (`main_gruplari`) aynıdır; belirsizlik tamdır."""
        tam = {"kopru", "mobil"}
        durumlar = (
            ("mobil", lambda: self.yaz("mobile/lib/a.dart", "a"), {}, {"mobil"}),
            ("köprü", lambda: self.yaz("bridge/src/a.cs", "a"), {}, {"kopru"}),
            ("belge", lambda: self.yaz("docs/teknik/a.md", "b"), {}, set()),
            ("github", lambda: self.yaz(".github/ci/x.py", "x"), {}, tam),
            ("ortak", lambda: (self.yaz("mobile/lib/a.dart", "a"), self.yaz("README.md", "r")), {}, tam),
            ("gün değişti", lambda: self.yaz("docs/teknik/a.md", "b"), {"GIT_COMMITTER_DATE": "2026-12-04T00:00:01Z"}, tam),
        )
        for ad, islem, ortam, beklenen in durumlar:
            with self.subTest(ad=ad):
                self.setUp()
                self.env = {**self.env, "GIT_COMMITTER_DATE": "2026-12-03T23:59:59Z", "GIT_AUTHOR_DATE": "2026-12-03T10:00:00Z"}
                self.git("commit", "-q", "--amend", "--no-edit")
                self.git("checkout", "-q", "-b", "is")
                islem()
                self.git("add", "-A")
                self.git("commit", "-q", "-m", "is")
                self.git("checkout", "-q", "main")
                self.env = {**self.env, **ortam}
                self.git("merge", "-q", "--no-ff", "-m", "birlesim", "is")
                t, e1, e2 = self.git("rev-list", "--parents", "-n", "1", "HEAD").split()

                def commit(sha: str) -> dict:
                    return {"sha": sha, "parents": [{"sha": x} for x in self.git("rev-list", "--parents", "-n", "1", sha).split()[1:]],
                            "commit": {"committer": {"date": self.git("show", "-s", "--format=%cI", sha).strip()}}}

                adlar = [y for y in self.git("diff", "--no-renames", "--name-only", "-z", e1, t).split("\0") if y]
                api = SahteApi({f"commits/{t}": commit(t), f"commits/{e1}": commit(e1),
                                f"compare/{e1}...{t}": {"files": [{"filename": y, "status": "modified"} for y in adlar]}})
                ayar = {**GERCEK_AYAR, "etki_main": True}
                kapi_karari = kapi.main_gruplari(api, HARITA, kapi.etki_coz(ayar), t, {})[0]
                with mock.patch.dict(os.environ, self.env, clear=True):
                    on_is = kapi.etki_ciktisi(HARITA, ayar, "push", self.kok, "1")[0]
                    yeniden = kapi.etki_ciktisi(HARITA, ayar, "push", self.kok, "2")[0]
                    kapali = kapi.etki_ciktisi(HARITA, {**ayar, "etki_main": False}, "push", self.kok, "1")[0]
                self.assertEqual({k for k, v in on_is.items() if v}, kapi_karari)
                self.assertEqual(kapi_karari, beklenen)
                self.assertEqual(yeniden, {"kopru": True, "mobil": True})
                self.assertEqual(kapali, {"kopru": True, "mobil": True})

    def test_etki_kapali_ayar(self) -> None:
        self.dal(lambda: self.yaz("mobile/lib/a.dart", "a"))
        with mock.patch.dict(os.environ, self.env, clear=True):
            self.assertEqual(kapi.etki_ciktisi(HARITA, {**GERCEK_AYAR, "etki": None}, "pull_request", self.kok)[0], {})

    def test_etki_komutu(self) -> None:
        self.dal(lambda: self.yaz("mobile/lib/a.dart", "a"))

        def komut(dizin: pathlib.Path, olay: str) -> str:
            return subprocess.run(
                [sys.executable, str(BURASI / "kapi.py"), "etki"], cwd=dizin,
                env={**self.env, "OLAY": olay, "GITHUB_STEP_SUMMARY": ""},
                check=True, capture_output=True, text=True,
            ).stdout

        self.assertEqual(komut(self.kok, "pull_request"), "kopru=false\nmobil=true\n")
        self.assertEqual(komut(self.kok, "push"), "kopru=true\nmobil=true\n")  # KOSU_DENEME yok: tam
        # git hatası (depo değil): kapalı-hata, tam matris.
        self.assertEqual(komut(pathlib.Path(self._gecici.name), "pull_request"), "kopru=true\nmobil=true\n")

    def test_komut_tek_satir_yazar(self) -> None:
        self.dal(lambda: self.yaz("docs/teknik/a.md", "b"))

        def komut(dizin: pathlib.Path, deneme: str) -> str:
            return subprocess.run(
                [sys.executable, str(BURASI / "kapi.py"), "on-kontrol"], cwd=dizin,
                env={**self.env, "OLAY": "push", "KOSU_DENEME": deneme, "GITHUB_STEP_SUMMARY": ""},
                check=True, capture_output=True, text=True,
            ).stdout

        # Issue #340: komut ayar.json `on_kontrol_atlama` tam true değilse
        # koşullar tutsa da atla=false yazar.
        acik = GERCEK_AYAR.get("on_kontrol_atlama") is True
        self.assertEqual(komut(self.kok, "1"), "atla=true\n" if acik else "atla=false\n")
        self.assertEqual(komut(self.kok, "2"), "atla=false\n")
        self.assertEqual(komut(pathlib.Path(self._gecici.name), "1"), "atla=false\n")


if __name__ == "__main__":
    unittest.main(verbosity=2)
