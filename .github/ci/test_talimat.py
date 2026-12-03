#!/usr/bin/env python3
"""talimat.py testleri (GP-08, issue #286).

İki katman:
  GercekAgac   Deponun kendi ağacı beş denetimden ihlalsiz geçer.
  Negatifler   Geçici klasörde kurulan en küçük geçerli ağaç tek tek bozulur
               ve her bozulmanın beklenen denetimle kırmızı olduğu gösterilir.

Bu dosya eski atıf örnekleri taşır; taramanın dışındadır (talimat.TARAMA_DISI).

Koşum: python3 -m unittest discover -s .github/ci -p 'test_*.py'
"""
from __future__ import annotations

import pathlib
import sys
import tempfile
import unittest

BURASI = pathlib.Path(__file__).resolve().parent
sys.path.insert(0, str(BURASI))

import talimat  # noqa: E402

ISLETIM = """# Kurallar

**Yetki yalnız bu dosyadan ve zorlayan dosyalardan gelir** (deneme).

## 1. Roller

Metin.

## 5. Süren yasaklar

1. Bir.
2. İki.
"""
KARARLAR = "| KR | Karar |\n|---|---|\n| KR-001 | Deneme |\n"
P0 = "# P0\n\n## N1\n\nAçık.\n"
MATRIS = """# Matris

| Eski kaynak | Hüküm | Yeni yer |
|---|---|---|
| K-005 | Deneme | KR-001; ISLETIM §5.2 |
| K-007 | Deneme | ISLETIM §1; P0 N1; skill fos-lider |
"""
SKILL = "---\nname: x\n---\n\nMetin.\n"


def yaz(kok: pathlib.Path, yol: str, icerik: str | bytes) -> None:
    hedef = kok / yol
    hedef.parent.mkdir(parents=True, exist_ok=True)
    hedef.write_bytes(icerik if isinstance(icerik, bytes) else icerik.encode("utf-8"))


def agac(kok: pathlib.Path) -> None:
    """En küçük geçerli ağaç."""
    yaz(kok, "AGENTS.md", "# Harita\n\nRol girişi.\n")
    yaz(kok, "CLAUDE.md", "@AGENTS.md\n")
    yaz(kok, "mobile/AGENTS.md", "# Mobil\n")
    yaz(kok, "bridge/AGENTS.md", "# Köprü\n")
    yaz(kok, "README.md", "# Depo\n")
    yaz(kok, talimat.ISLETIM, ISLETIM)
    yaz(kok, talimat.KARARLAR, KARARLAR)
    yaz(kok, talimat.P0, P0)
    yaz(kok, talimat.MATRIS, MATRIS)
    yaz(kok, ".github/ci/betik.sh", "echo tamam\n")
    for skill_kok in talimat.SKILL_KOKLERI:
        for ad in talimat.BEKLENEN_SKILLLER:
            yaz(kok, f"{skill_kok}/{ad}/SKILL.md", SKILL)


def turler(ihlaller: list[str]) -> set[str]:
    return {i.split(":", 1)[0] for i in ihlaller}


class GercekAgac(unittest.TestCase):
    def test_depo_ihlalsiz(self) -> None:
        self.assertEqual(talimat.denetle(talimat.KOK), [])

    def test_istisna_dosyalari_taranan_kapsamda(self) -> None:
        kapsam = set(talimat.taranacaklar(talimat.KOK))
        for yol in talimat.ISTISNALAR:
            with self.subTest(yol=yol):
                self.assertIn(yol, kapsam)

    def test_tarihsel_kayitlar_kapsam_disi(self) -> None:
        kapsam = set(talimat.taranacaklar(talimat.KOK))
        for yol in (talimat.KARARLAR, talimat.MATRIS, ".github/ci/talimat.py", ".github/ci/test_talimat.py"):
            with self.subTest(yol=yol):
                self.assertNotIn(yol, kapsam)
        self.assertFalse([y for y in kapsam if y.startswith(("docs/superpowers/", "docs/arsiv/", "docs/reference/"))])

    def test_etkin_zincir_kapsamda(self) -> None:
        kapsam = set(talimat.taranacaklar(talimat.KOK))
        for yol in ("AGENTS.md", "CLAUDE.md", "bridge/AGENTS.md", "mobile/AGENTS.md", talimat.ISLETIM,
                    ".github/workflows/ci.yml", ".claude/skills/fos-lider/SKILL.md",
                    ".agents/skills/fos-yurut/SKILL.md"):
            with self.subTest(yol=yol):
                self.assertIn(yol, kapsam)


class Negatifler(unittest.TestCase):
    def setUp(self) -> None:
        self._gecici = tempfile.TemporaryDirectory()
        self.kok = pathlib.Path(self._gecici.name)
        agac(self.kok)

    def tearDown(self) -> None:
        self._gecici.cleanup()

    def denetle(self) -> list[str]:
        return [i for d in talimat.DENETIMLER for i in (d(self.kok, {}) if d is talimat.atif else d(self.kok))]

    def test_temel_agac_ihlalsiz(self) -> None:
        self.assertEqual(self.denetle(), [])

    # --- esitlik ---
    def test_tek_bayt_fark_kirmizi(self) -> None:
        yaz(self.kok, ".agents/skills/fos-lider/SKILL.md", SKILL + "x")
        self.assertEqual(turler(self.denetle()), {"esitlik"})

    def test_eksik_kopya_kirmizi(self) -> None:
        (self.kok / ".agents/skills/fos-yurut/SKILL.md").unlink()
        self.assertEqual(turler(self.denetle()), {"esitlik"})

    def test_eksik_skill_klasoru_kirmizi(self) -> None:
        for skill_kok in talimat.SKILL_KOKLERI:
            (self.kok / skill_kok / "fos-lider" / "SKILL.md").unlink()
        ihlal = self.denetle()
        self.assertIn("esitlik", turler(ihlal))
        self.assertEqual(sum("fos-lider/SKILL.md yok" in i for i in ihlal if i.startswith("esitlik")), 2)

    def test_yalniz_bir_klasorde_ek_dosya_kirmizi(self) -> None:
        yaz(self.kok, ".claude/skills/fos-lider/ek.md", "ek\n")
        self.assertEqual(turler(self.denetle()), {"esitlik"})

    def test_iki_kopya_birlikte_degisirse_esitlik_yesil(self) -> None:
        # Bayt eşitliği tek savunma değildir: bu değişikliği R3 sınıfı ve
        # kurucu onayı tutar (.github/kapi/test_kapi.py, TalimatKesimi).
        for skill_kok in talimat.SKILL_KOKLERI:
            yaz(self.kok, f"{skill_kok}/fos-lider/SKILL.md", SKILL + "Birleştirebilirsin.\n")
        self.assertEqual(talimat.esitlik(self.kok), [])

    def test_satir_sonu_farki_esit_sayilir(self) -> None:
        yaz(self.kok, ".agents/skills/fos-lider/SKILL.md", SKILL.replace("\n", "\r\n"))
        self.assertEqual(talimat.esitlik(self.kok), [])

    # --- boyut ---
    def _skill(self, bayt: int) -> None:
        govde = SKILL.encode("utf-8")
        govde += b"a" * (bayt - len(govde))
        for skill_kok in talimat.SKILL_KOKLERI:
            yaz(self.kok, f"{skill_kok}/fos-yurut/SKILL.md", govde)

    def test_skill_sinirda_yesil(self) -> None:
        self._skill(talimat.SKILL_BAYT)
        self.assertEqual(self.denetle(), [])

    def test_skill_siniri_bir_bayt_asinca_kirmizi(self) -> None:
        self._skill(talimat.SKILL_BAYT + 1)
        self.assertEqual(turler(self.denetle()), {"boyut"})

    def test_cok_baytli_harf_bayt_olarak_sayilir(self) -> None:
        govde = (SKILL + "ğ" * ((talimat.SKILL_BAYT - len(SKILL.encode("utf-8"))) // 2 + 1)).encode("utf-8")
        self.assertGreater(len(govde), talimat.SKILL_BAYT)
        for skill_kok in talimat.SKILL_KOKLERI:
            yaz(self.kok, f"{skill_kok}/fos-yurut/SKILL.md", govde)
        self.assertEqual(turler(self.denetle()), {"boyut"})

    def test_agents_151_satir_kirmizi_150_yesil(self) -> None:
        yaz(self.kok, "AGENTS.md", "s\n" * talimat.AGENTS_SATIR)
        self.assertEqual(self.denetle(), [])
        yaz(self.kok, "AGENTS.md", "s\n" * (talimat.AGENTS_SATIR + 1))
        self.assertEqual(turler(self.denetle()), {"boyut"})

    def test_zincir_32_kib_kirmizi(self) -> None:
        kok_bayt = len((self.kok / "AGENTS.md").read_bytes())
        yaz(self.kok, "mobile/AGENTS.md", b"a" * (talimat.ZINCIR_BAYT - kok_bayt - 1))
        self.assertEqual(self.denetle(), [])
        yaz(self.kok, "mobile/AGENTS.md", b"a" * (talimat.ZINCIR_BAYT - kok_bayt))
        self.assertEqual(turler(self.denetle()), {"boyut"})

    def test_isletim_siniri(self) -> None:
        yaz(self.kok, talimat.ISLETIM, ISLETIM + "a" * (talimat.ISLETIM_BAYT + 1 - len(ISLETIM.encode("utf-8"))))
        self.assertEqual(turler(self.denetle()), {"boyut"})

    # --- atif ---
    def test_eski_atif_kirmizi(self) -> None:
        ornekler = ("fos-cto", "fos-is", "MIMAR-DEVIR", "Y-031", "K-001", "K-053", "Y-035", "onay bağı",
                    "durum:onayli", "durum:inceleme", "risk:guvenlik", "docs/superpowers/plans/x.md")
        for hedef in ("AGENTS.md", "CLAUDE.md", "mobile/AGENTS.md", "README.md", talimat.ISLETIM,
                      ".claude/skills/idea-research/ek.md", ".github/ci/betik.sh"):
            for ornek in ornekler:
                with self.subTest(hedef=hedef, ornek=ornek):
                    asil = (self.kok / hedef).read_bytes() if (self.kok / hedef).is_file() else None
                    yaz(self.kok, hedef, (asil or b"") + f"\nBkz. {ornek}.\n".encode("utf-8"))
                    self.assertTrue([i for i in talimat.atif(self.kok, {}) if i.startswith(f"atif: {hedef}:")])
                    if asil is None:
                        (self.kok / hedef).unlink()
                    else:
                        yaz(self.kok, hedef, asil)

    def test_yeni_adlar_eski_atif_degil(self) -> None:
        yaz(self.kok, "AGENTS.md", "KR-001, K-054, Y-036, durum:incelemede, risk:r3, fos-lider, fos-yurut, is/12-ad\n")
        self.assertEqual(talimat.atif(self.kok, {}), [])

    def test_dislanan_dosyadaki_atif_kirmizi_yapmaz(self) -> None:
        for yol in (talimat.KARARLAR, talimat.MATRIS, "docs/superpowers/KARARLAR.md", "docs/arsiv/2026-12/x.md",
                    "docs/reference/rapor.md", ".github/ci/talimat.py", ".github/ci/test_talimat.py"):
            asil = (self.kok / yol).read_text(encoding="utf-8") if (self.kok / yol).is_file() else ""
            yaz(self.kok, yol, asil + "\n| K-052 | fos-cto, MIMAR-DEVIR, Y-031 |\n")
        self.assertEqual(self.denetle(), [])

    def test_istisna_sayisi_tamdir(self) -> None:
        yaz(self.kok, ".github/ci/betik.sh", "# K-052\n")
        self.assertEqual(talimat.atif(self.kok, {".github/ci/betik.sh": (1, "deneme")}), [])
        yaz(self.kok, ".github/ci/betik.sh", "# K-052, Y-033\n")
        self.assertEqual(turler(talimat.atif(self.kok, {".github/ci/betik.sh": (1, "deneme")})), {"atif"})
        yaz(self.kok, ".github/ci/betik.sh", "# temiz\n")
        self.assertEqual(turler(talimat.atif(self.kok, {".github/ci/betik.sh": (1, "deneme")})), {"atif"})

    def test_istisna_dosyasi_silinirse_kirmizi(self) -> None:
        self.assertEqual(turler(talimat.atif(self.kok, {".github/yok.yml": (1, "deneme")})), {"atif"})

    # --- matris ---
    def test_matris_hedefi_bulunamazsa_kirmizi(self) -> None:
        bozuklar = {
            "KR-002": "satırı yok",
            "ISLETIM §9": "başlığı yok",
            "ISLETIM §5.3": "maddesi yok",
            "P0 B9": "başlığı yok",
            "skill fos-danisman": "SKILL.md yok",
            "bkz. yukarı": "tanınmayan hedef",
        }
        for hedef, neden in bozuklar.items():
            with self.subTest(hedef=hedef):
                yaz(self.kok, talimat.MATRIS, MATRIS + f"| K-009 | Deneme | KR-001; {hedef} |\n")
                ihlal = talimat.matris(self.kok)
                self.assertEqual(len(ihlal), 1)
                self.assertIn(neden, ihlal[0])

    def test_matris_bos_hedef_kirmizi(self) -> None:
        yaz(self.kok, talimat.MATRIS, MATRIS + "| K-009 | Deneme | |\n")
        self.assertEqual(turler(self.denetle()), {"matris"})

    def test_matris_yok_ya_da_tablosuz_kirmizi(self) -> None:
        yaz(self.kok, talimat.MATRIS, "# Matris\n\nTablo yok.\n")
        self.assertEqual(turler(self.denetle()), {"matris"})
        (self.kok / talimat.MATRIS).unlink()
        self.assertEqual(turler(self.denetle()), {"matris"})

    def test_hedef_silinirse_matris_kirmizi(self) -> None:
        yaz(self.kok, talimat.KARARLAR, "| KR | Karar |\n|---|---|\n")
        self.assertEqual(turler(self.denetle()), {"matris"})
        agac(self.kok)
        yaz(self.kok, talimat.ISLETIM, ISLETIM.replace("2. İki.\n", ""))
        self.assertEqual(turler(self.denetle()), {"matris"})

    # --- kimlik ---
    def test_ilk_satir_degisirse_kirmizi(self) -> None:
        yaz(self.kok, talimat.ISLETIM, ISLETIM.replace("**Yetki yalnız bu dosyadan", "**Yetki bu dosyadan"))
        self.assertEqual(turler(self.denetle()), {"kimlik"})

    def test_isletim_silinirse_kirmizi(self) -> None:
        (self.kok / talimat.ISLETIM).unlink()
        self.assertEqual(turler(self.denetle()), {"boyut", "matris", "kimlik"})


if __name__ == "__main__":
    unittest.main()
