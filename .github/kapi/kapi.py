#!/usr/bin/env python3
"""Kapı karar betiği (GP-04, issue #265). Bağımlılıksızdır (yalnız stdlib).

Alt komutlar:

  hukum --pr <no> | (PR_LISTESI / PR_GIRDI ortam değişkeni)
        PR'ın sınıfını ve hükmünü hesaplar. GitHub API'den yalnız veri okur;
        PR kodunu çekmez ve çalıştırmaz. PR başlığı, dal adı ve gövde yalnız
        veridir ve kabuğa hiç girmez.
  nobet Nöbetçi (bu dilimde elle dispatch): main ucu kapı onaylı bir birleşme mi, DUR durumu.
        Yalnız bilgi yazar; DUR-1'i bu dilimde kendisi başlatmaz.
  yollar-denetimi
        yollar.yml'yi `git ls-files` ağacıyla karşılaştırır: hiçbir dosyaya
        uymayan ve başka sınıftan bir desenle aynı dosyaya düşen desenleri
        listeler. Haritayı değiştirmez.
  on-kontrol
        ci.yml ön işinin atlama kararı (issue #313). Yalnız yerel `git`
        okur; ağ ve belirteç yok. stdout'a tek satır yazar: `atla=true` ya da
        `atla=false`. Olay ve deneme OLAY ve KOSU_DENEME ortam
        değişkenlerinden gelir. Her hata ve belirsizlik `atla=false`'tur.
  denetim-yaz --sonuc <hukum.json>
        `kapi` denetimini Kapı Uygulaması belirteciyle (KAPI_BELIRTECI) yazar.
        Bu dilimde çağrılmaz (anahtar GP-01 C4–C5'te kurulur).

Kurallar (rapor E ve G bölümleri; issue #265 Karar 1–6 ve denetçi sınırları):

  - Sınıf: değişen yollar yollar.yml ile; çakışmada yüksek sınıf, bilinmeyen
    yol R2. R2 koşulları (test zayıflatma) ve R3 koşulları (taban.json
    düşürme, sembolik bağ ve alt modül girişi, risk:r3 etiketi) ayrıca.
  - Boyut: üretilmiş, test ve R0 dosyaları hariç 400'den çok satır ya da
    25'ten çok dosya "böl" (kırmızı). Yalnız taşıma sayılmaz.
  - ci: koşu API'den doğrulanır (iş akışı kimliği ve yolu, olay, head_sha,
    depo, deneme, altı işin tümü, koşuyu yazan uygulama). Koşunun sınadığı
    içerik zamana değil içeriğe bağlanır: koşunun gerçek checkout SHA'sı
    (ci.yml `run-name`, kayıtta `display_title`) güncel birleşim SHA'sına
    birebir eşit olmalı (aşağıda Birleşim de gerekli). main'in güncel
    ucundaki push koşusu yeşil olmalı; olayın taşıdığı taban alanı kaynak
    alınmaz (Karar 4).
  - Birleşim: PR'ın birleşim commit'inin ebeveynleri (güncel main, HEAD)
    olmalıdır; mergeable kesin true olmalıdır; HEAD güncel main ucunu içermeli
    (compare: geride 0) ve birleşim ağacı HEAD ağacına eşit olmalıdır.
  - Test tabanı (dinamik; GP-04b, issue #276): etkin taban her ortam için
    max(main'deki taban.json, main ucunun doğrulanmış yeşil push koşusunun
    `sayim-ozet` notu). PR'ın sayımı yalnız doğrulanmış PR koşusunun `sayim`
    işindeki tek `sayim-ozet` notundan okunur; etkin tabanın altındaysa
    kırmızı (`sayim-dustu`). main koşusu yok, kırmızı, belirsiz ya da sayımı
    okunamıyorsa kapalı-hata. taban.json'un main sayımının gerisinde kalması
    bilgidir (`taban-geride`), kırmızı değildir.
  - Aynı ağaç kanıtı (issue #312): main ucunun push koşusunda ağır işler
    atlanmışsa yapısal denetimler (deneme, ön iş, iki ebeveyn ve ağaç, fark
    yalnız `esdeger` listesinde, birleşmiş PR, ata, kaynak koşu ve işleri)
    ayrı neden kodlarıyla yazılır. Issue #314: kaynak koşunun M'si, T^2'deki
    kapi denetimi ve kurucu onayı, kaynak sayımı; hepsi tutarsa yol kabul eder.
  - denetim-yaz: yazmadan hemen önce hüküm yeniden hesaplanır; dosyadaki
    hükümle bağlam alanları tutmuyorsa yeşil yazılmaz.
  - Onay: R2 ve R3'te kurucunun güncel HEAD'e son incelemesi APPROVED.
  - Etiketler (DUR, risk:r3, guvenlik:kritik) zaman çizelgesinden okunur:
    ilk `labeled` olayından kurucunun uygulama izi taşımayan `unlabeled`
    olayına kadar yürürlüktedir.
  - Başka kimliğin yazdığı `kapi` ya da `ci` adlı denetim hiç okunmaz; kanıt
    yalnız iş akışı koşusu ve işleridir (fark 3 f). Tek istisna aynı ağaç
    yolunda T^2'nin `kapi` denetimidir: yalnız Kapı Uygulaması kimliğiyle (#314).
  - Her koşu güncel durumu yeniden sorgular; önceki hüküm girdi değildir
    (Karar 3).
  - Eksik ya da belirsiz veri kapalı-hatadır: hüküm kırmızı.
"""
from __future__ import annotations

import argparse
import base64
import datetime as dt
import json
import os
import pathlib
import re
import subprocess
import sys
import urllib.error
import urllib.parse
import urllib.request

KAPI = pathlib.Path(__file__).resolve().parent
SINIFLAR = ("R0", "R1", "R2", "R3")
SHA = re.compile(r"^[0-9a-f]{40}$")


class KapiHatasi(Exception):
    """Eksik ya da belirsiz veri: kapalı-hata."""


# --------------------------------------------------------------------------
# Desen dili ve yol haritası
# --------------------------------------------------------------------------


def _cevir(desen: str) -> str:
    cikti: list[str] = []
    i = 0
    while i < len(desen):
        if desen.startswith("**/", i):
            cikti.append("(?:[^/]+/)*")
            i += 3
        elif desen.startswith("/**", i) and i + 3 == len(desen):
            cikti.append("/.+")
            i += 3
        elif desen.startswith("**", i):
            raise KapiHatasi(f"desen: '**' yalnız '**/' ya da sonda '/**' olabilir: {desen}")
        elif desen[i] == "*":
            cikti.append("[^/]*")
            i += 1
        elif desen[i] == "?":
            cikti.append("[^/]")
            i += 1
        elif desen[i] == "{":
            son = desen.find("}", i)
            if son < 0:
                raise KapiHatasi(f"desen: kapanmayan '{{': {desen}")
            secenekler = desen[i + 1 : son].split(",")
            if any(not s or "{" in s for s in secenekler):
                raise KapiHatasi(f"desen: geçersiz seçenek: {desen}")
            cikti.append("(?:" + "|".join(_cevir(s) for s in secenekler) + ")")
            i = son + 1
        elif desen[i] in "[]}\\":
            raise KapiHatasi(f"desen: desteklenmeyen karakter '{desen[i]}': {desen}")
        else:
            cikti.append(re.escape(desen[i]))
            i += 1
    return "".join(cikti)


def desen_derle(desen: str) -> re.Pattern[str]:
    if not desen or desen.startswith("/") or desen.endswith("/"):
        raise KapiHatasi(f"desen: geçersiz: {desen!r}")
    return re.compile(_cevir(desen))


def ornek_yol(desen: str) -> str:
    """Desene uyan bir örnek yol: '{a,b}' ilk seçenek, '**/' boş, joker 'x'."""
    yol = re.sub(r"\{([^,}]*)[^}]*\}", r"\1", desen).replace("**/", "")
    return yol.replace("/**", "/x").replace("*", "x").replace("?", "x")


YOLLAR_ANAHTARLARI = ("surum", *SINIFLAR, "testler", "altin", "uretilmis", "esdeger")


def yollar_oku(metin: str) -> dict[str, list[str]]:
    """yollar.yml'nin dar alt kümesini okur; tanınmayan satır kapalı-hatadır."""
    veri: dict[str, list[str] | str] = {}
    anahtar: str | None = None
    for no, ham in enumerate(metin.splitlines(), start=1):
        satir = ham.rstrip()
        if not satir.strip() or satir.lstrip().startswith("#"):
            continue
        m = re.fullmatch(r"([A-Za-z0-9_]+):(?: (\S.*))?", satir)
        if m:
            k = m.group(1)
            if k not in YOLLAR_ANAHTARLARI or k in veri:
                raise KapiHatasi(f"yollar.yml:{no}: beklenmeyen ya da yinelenen anahtar: {k}")
            if m.group(2) is not None:
                if k != "surum":
                    raise KapiHatasi(f"yollar.yml:{no}: liste beklenirdi: {k}")
                veri[k] = m.group(2)
                anahtar = None
            else:
                veri[k] = []
                anahtar = k
            continue
        m = re.fullmatch(r'  - "([^"\\]+)"', satir)
        if m and anahtar is not None:
            desen_derle(m.group(1))
            liste = veri[anahtar]
            assert isinstance(liste, list)
            liste.append(m.group(1))
            continue
        raise KapiHatasi(f"yollar.yml:{no}: tanınmayan satır")
    if veri.get("surum") != "1":
        raise KapiHatasi("yollar.yml: surum 1 değil")
    for k in YOLLAR_ANAHTARLARI[1:]:
        if not veri.get(k):
            raise KapiHatasi(f"yollar.yml: boş ya da eksik liste: {k}")
    # Issue #314: esdeger yalnız docs/ altındadır ve R3 ile çakışmaz (örnek yol
    # karşılaştırması: biri ötekinin örnek yoluna uyarsa çakışma).
    r3 = [(desen_derle(d), ornek_yol(d)) for d in veri["R3"]]
    for d in veri["esdeger"]:
        e = desen_derle(d)
        if not d.startswith("docs/") or any(e.fullmatch(o) or r.fullmatch(ornek_yol(d)) for r, o in r3):
            raise KapiHatasi(f"yollar.yml: esdeger yalnız docs/ altında, R3 ile çakışmayan desen taşır: {d}")
    return {k: v for k, v in veri.items() if isinstance(v, list)}


class Harita:
    def __init__(self, listeler: dict[str, list[str]]):
        self.listeler = listeler
        self.derli = {k: [(d, desen_derle(d)) for d in v] for k, v in listeler.items()}

    @classmethod
    def dosyadan(cls, yol: pathlib.Path | None = None) -> "Harita":
        yol = yol or KAPI / "yollar.yml"
        return cls(yollar_oku(yol.read_text(encoding="utf-8")))

    def eslesen(self, grup: str, yol: str) -> list[str]:
        return [d for d, r in self.derli[grup] if r.fullmatch(yol)]

    def uyar(self, grup: str, yol: str) -> bool:
        return bool(self.eslesen(grup, yol))

    def sinif(self, yol: str) -> str:
        for s in reversed(SINIFLAR):
            if self.uyar(s, yol):
                return s
        return "R2"  # listelenmeyen yol


def yuksek(*siniflar: str) -> str:
    return max(siniflar, key=SINIFLAR.index)


# --------------------------------------------------------------------------
# GitHub API
# --------------------------------------------------------------------------


class Api:
    """Yalnız GET. Alt sınıf `_get`'i sağlar; sayfalama burada yapılır."""

    sayfa_boyu = 100
    en_cok_sayfa = 30

    def _get(self, yol: str, params: dict) -> object:
        raise NotImplementedError

    def al(self, yol: str, **params) -> object:
        return self._get(yol, params)

    def sayfali(self, yol: str, anahtar: str | None = None, **params) -> list:
        sonuc: list = []
        for sayfa in range(1, self.en_cok_sayfa + 1):
            yanit = self._get(yol, {**params, "per_page": self.sayfa_boyu, "page": sayfa})
            ogeler = yanit.get(anahtar) if (anahtar and isinstance(yanit, dict)) else yanit
            if not isinstance(ogeler, list):
                raise KapiHatasi(f"{yol}: liste beklenirdi")
            sonuc.extend(ogeler)
            if len(ogeler) < self.sayfa_boyu:
                return sonuc
        raise KapiHatasi(f"{yol}: sayfa sınırı aşıldı")


class GitHubApi(Api):
    def __init__(self, depo: str, belirtec: str, kok: str = "https://api.github.com"):
        if not re.fullmatch(r"[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+", depo or ""):
            raise KapiHatasi("depo adı geçersiz")
        if not belirtec:
            raise KapiHatasi("belirteç yok")
        self.depo, self._belirtec, self.kok = depo, belirtec, kok

    def _istek(self, yontem: str, yol: str, params: dict, govde: dict | None = None) -> object:
        url = f"{self.kok}/repos/{self.depo}/{yol}"
        if params:
            url += "?" + "&".join(f"{k}={urllib.parse.quote(str(v), safe='')}" for k, v in params.items())
        veri = json.dumps(govde).encode() if govde is not None else None
        istek = urllib.request.Request(url, data=veri, method=yontem)
        istek.add_header("Authorization", f"Bearer {self._belirtec}")
        istek.add_header("Accept", "application/vnd.github+json")
        istek.add_header("X-GitHub-Api-Version", "2022-11-28")
        if veri is not None:
            istek.add_header("Content-Type", "application/json")
        try:
            with urllib.request.urlopen(istek, timeout=30) as yanit:
                return json.loads(yanit.read().decode("utf-8"))
        except urllib.error.HTTPError as h:
            raise KapiHatasi(f"API {yontem} {yol}: HTTP {h.code}") from None
        except (urllib.error.URLError, TimeoutError, json.JSONDecodeError) as h:
            raise KapiHatasi(f"API {yontem} {yol}: {type(h).__name__}") from None

    def _get(self, yol: str, params: dict) -> object:
        return self._istek("GET", yol, params)

    def post(self, yol: str, govde: dict) -> object:
        return self._istek("POST", yol, {}, govde)


# --------------------------------------------------------------------------
# Yardımcılar
# --------------------------------------------------------------------------

GUVENLI = re.compile(r"[^A-Za-z0-9 ._/@+=,:()\-#À-ɏ]")


def guvenli(metin: object, uzunluk: int = 200) -> str:
    """PR'dan gelen veriyi çıktıya yazılabilir kılar: denetim karakteri, ters
    tırnak, dikey çizgi, $ ve iş akışı komutu (`::`) kalmaz."""
    s = GUVENLI.sub("?", str(metin))[:uzunluk]
    return s.replace("::", ": :")


def zaman(metin: object) -> dt.datetime:
    if not isinstance(metin, str):
        raise KapiHatasi("zaman alanı yok")
    try:
        return dt.datetime.fromisoformat(metin.replace("Z", "+00:00"))
    except ValueError:
        raise KapiHatasi("zaman alanı okunamadı") from None


def sha_al(nesne: object, *yol: str) -> str:
    for k in yol:
        if not isinstance(nesne, dict):
            raise KapiHatasi(f"alan yok: {'.'.join(yol)}")
        nesne = nesne.get(k)
    if not isinstance(nesne, str) or not SHA.match(nesne):
        raise KapiHatasi(f"SHA geçersiz: {'.'.join(yol)}")
    return nesne


def giris(nesne: object, *yol: str) -> str:
    for k in yol:
        nesne = nesne.get(k) if isinstance(nesne, dict) else None
    return nesne.casefold() if isinstance(nesne, str) else ""


def etiket_etkin(zaman_cizelgesi: list, ad: str, kurucu: str) -> bool:
    """İlk `labeled` olayından kurucunun uygulama izi taşımayan `unlabeled`
    olayına kadar yürürlükte. Başkasının kaldırması etiketi düşürmez."""
    etkin = False
    for olay in zaman_cizelgesi:
        if not isinstance(olay, dict) or giris(olay, "label", "name") != ad.casefold():
            continue
        if olay.get("event") == "labeled":
            etkin = True
        elif olay.get("event") == "unlabeled":
            if giris(olay, "actor", "login") == kurucu and not olay.get("performed_via_github_app"):
                etkin = False
    return etkin


# Test zayıflatma işaretleri (yalnız patch satırları; içerik çalıştırılmaz).
TEST_BILDIRIMI = re.compile(
    r"^\s*(?:\[(?:[A-Za-z]*Fact|[A-Za-z]*Theory)\b|(?:test|testWidgets|testGoldens)\s*\()"
)
SKIP = re.compile(r"\bSkip\s*=|\bskip\s*:\s*(?!null\b|false\b)\S|@Skip\b|\.skip\(")
DERLEME_OZNITELIGI = re.compile(r"ModuleInitializer|\[\s*assembly\s*:")


def patch_satirlari(patch: str) -> tuple[list[str], list[str]]:
    eklenen, silinen = [], []
    for s in patch.splitlines():
        if s.startswith("+++") or s.startswith("---"):
            continue
        if s.startswith("+"):
            eklenen.append(s[1:])
        elif s.startswith("-"):
            silinen.append(s[1:])
    return eklenen, silinen


# --------------------------------------------------------------------------
# Hüküm
# --------------------------------------------------------------------------


class Sonuc:
    def __init__(self, pr: int):
        self.pr = pr
        self.sinif = "R2"
        self.sinif_nedenleri: list[dict] = []
        self.nedenler: list[dict] = []
        self.bilgiler: list[dict] = []
        self.baglam: dict = {}
        self.dur1_istenir = False

    def kirmizi(self, kod: str, metin: str) -> None:
        self.nedenler.append({"kod": kod, "metin": metin})

    def bilgi(self, kod: str, metin: str) -> None:
        self.bilgiler.append({"kod": kod, "metin": metin})

    def yukselt(self, sinif: str, kod: str, metin: str) -> None:
        self.sinif_nedenleri.append({"kod": kod, "sinif": sinif, "metin": metin})

    def sozluk(self) -> dict:
        return {
            "pr": self.pr,
            "hukum": "kirmizi" if self.nedenler else "yesil",
            "sinif": self.sinif,
            "nedenler": self.nedenler,
            "sinif_nedenleri": self.sinif_nedenleri,
            "bilgiler": self.bilgiler,
            "baglam": self.baglam,
            "dur1_istenir": self.dur1_istenir,
        }


def ayar_oku(yol: pathlib.Path | None = None) -> dict:
    ayar = json.loads((yol or KAPI / "ayar.json").read_text(encoding="utf-8"))
    for k in ("ana_dal", "kurucu", "ci_is_akisi", "ci_uygulamasi", "beklenen_isler", "boyut", "etiketler"):
        if k not in ayar:
            raise KapiHatasi(f"ayar.json: {k} yok")
    return ayar


def karar(api: Api, depo: str, pr_no: int, harita: Harita, ayar: dict) -> dict:
    s = Sonuc(pr_no)
    try:
        _karar(api, depo, pr_no, harita, ayar, s)
    except KapiHatasi as h:
        s.kirmizi("kapali-hata", f"kapalı-hata: {h}")
    except Exception as h:  # noqa: BLE001 — her beklenmeyen durum kırmızıdır
        s.kirmizi("kapali-hata", f"kapalı-hata (beklenmeyen): {type(h).__name__}")
    return s.sozluk()


def _karar(api: Api, depo: str, n: int, harita: Harita, ayar: dict, s: Sonuc) -> None:
    kurucu = ayar["kurucu"].casefold()
    etiket = ayar["etiketler"]

    # 1. PR, HEAD ve main (her koşuda yeniden sorgulanır; olay alanı kaynak değil).
    pr = api.al(f"pulls/{n}")
    if not isinstance(pr, dict) or pr.get("number") != n:
        raise KapiHatasi("PR okunamadı")
    head = sha_al(pr, "head", "sha")
    ana = sha_al(api.al(f"git/ref/heads/{ayar['ana_dal']}"), "object", "sha")
    s.baglam.update({"head_sha": head, "ana_sha": ana})
    if pr.get("state") != "open":
        s.kirmizi("pr-kapali", "PR açık değil")
    if giris(pr, "base", "ref") != ayar["ana_dal"].casefold():
        s.kirmizi("pr-taban-dali", f"PR'ın hedefi {ayar['ana_dal']} değil")
    if giris(pr, "head", "repo", "full_name") != depo.casefold():
        s.kirmizi("pr-catal", "PR başka depodan (çatal)")
    if pr.get("draft") is not False:
        s.kirmizi("pr-taslak", "PR taslak (ya da taslak alanı belirsiz)")

    # 2. Birleşim bağlamı: birleşim ref'i güncel main ve HEAD'den kurulmuş olmalı.
    if pr.get("mergeable") is not True:
        s.kirmizi("birlesim-belirsiz", "birleşebilirlik kesin değil (mergeable true değil)")
    birlesim = pr.get("merge_commit_sha")
    if isinstance(birlesim, str) and SHA.match(birlesim):
        birlesim_commit = api.al(f"commits/{birlesim}") or {}
        ebeveynler = [sha_al(p, "sha") for p in birlesim_commit.get("parents", [])]
        s.baglam.update({"birlesim_sha": birlesim, "birlesim_ebeveynleri": ebeveynler})
        if ebeveynler != [ana, head]:
            s.kirmizi("birlesim-eski", "birleşim ref'inin ebeveynleri (güncel main, HEAD) değil; main hareket etti")
        birlesim_bagi(api, ana, head, birlesim_commit, s)
    else:
        s.kirmizi("birlesim-yok", "birleşim ref'i yok")

    # 3. Dosyalar (sayfalı) ve sınıf.
    dosyalar = api.sayfali(f"pulls/{n}/files")
    if pr.get("changed_files") != len(dosyalar):
        s.kirmizi("dosya-listesi-eksik", f"dosya listesi eksik: {len(dosyalar)} / {pr.get('changed_files')}")
    sinif_hesapla(api, dosyalar, harita, ana, head, s)

    zc = api.sayfali(f"issues/{n}/timeline")
    pr_etiketleri = {giris(e, "name") for e in pr.get("labels") or []}
    if etiket_etkin(zc, etiket["r3"], kurucu) or etiket["r3"].casefold() in pr_etiketleri:
        s.yukselt("R3", "etiket-r3", f"{etiket['r3']} etiketi yürürlükte")
    s.sinif = yuksek("R0", *(n_["sinif"] for n_ in s.sinif_nedenleri))

    boyut_denetle(dosyalar, harita, ayar, s)

    # 4. ci koşusu (R0 dahil her sınıfta: main yeşil ve koşu bu bağlamda).
    ci_dogrula(api, depo, head, ana, harita, ayar, s, dosyalar)

    # 5. Kurucu onayı (R2 ve R3).
    if s.sinif in ("R2", "R3"):
        if giris(pr, "user", "login") == kurucu:
            s.kirmizi("onay-kurucu-yazar", "kurucunun açtığı R2/R3 PR'ı onaylanamaz: makine hesabından yeniden aç")
        incelemeler = api.sayfali(f"pulls/{n}/reviews")
        if not kurucu_onayi(incelemeler, kurucu, head):
            s.kirmizi("onay-yok", f"{s.sinif}: kurucunun güncel HEAD'e onaylayan incelemesi yok")

    # 5b. İş bağı (issue #352): kurucu onayı olmadan birleşebilen PR tek bir
    # çalışan işe bağlıdır ve yalnız o işin izinli kapsamına dokunur.
    if s.sinif in ("R0", "R1") and ayar.get("is_bagi") is not False:
        if kurucu_onayi(api.sayfali(f"pulls/{n}/reviews"), kurucu, head):
            s.bilgi("is-bagi-muaf", "kurucu güncel HEAD'i onayladı: iş bağı aranmadı")
        else:
            is_bagi_denetle(api, n, pr, dosyalar, ayar, s)

    # 6. Tuzak teli: kurucu adına ajan uygulaması izi.
    if ayar.get("tuzak_teli"):
        konu = api.al(f"issues/{n}")
        izli = giris(pr, "user", "login") == kurucu and bool((konu or {}).get("performed_via_github_app"))
        izli = izli or any(
            giris(o, "actor", "login") == kurucu and o.get("performed_via_github_app")
            for o in zc
            if isinstance(o, dict)
        )
        if izli:
            s.kirmizi("tuzak-teli", "kurucu adına ajan uygulaması izi: DUR-1 istenir")
            s.dur1_istenir = True

    # 7. DUR-1 (Kontrol issue'su) ve dondurma.
    kontrol = ayar.get("kontrol_issue")
    if not isinstance(kontrol, int):
        s.kirmizi("dur-okunamadi", "kapalı-hata: Kontrol issue'su tanımsız, DUR okunamadı")
    elif etiket_etkin(api.sayfali(f"issues/{kontrol}/timeline"), etiket["dur"], kurucu):
        s.kirmizi("dur-etkin", "DUR-1 yürürlükte (asenkron istek; zorlayıcı durdurma DUR-2 dal kilididir)")

    if s.sinif != "R3":
        acik = api.sayfali("issues", state="open", labels=etiket["dondurma"])
        if any(etiket["dondurma"].casefold() in {giris(e, "name") for e in (k.get("labels") or [])} for k in acik):
            s.kirmizi("dondurma", f"açık {etiket['dondurma']} issue'su var: dondurma")


IS_BAGI = re.compile(r"(?im)^[ \t]*closes[ \t]+#(\d{1,9})[ \t]*\r?$")
KAPSAM_BOLUMU = re.compile(r"(?ms)^##[ \t]*İzinli dosya kapsamı[ \t]*\r?$(.*?)(?=^##[ \t]|\Z)")


def is_bagi_denetle(api: Api, n: int, pr: dict, dosyalar: list, ayar: dict, s: Sonuc) -> None:
    """Issue #352. Her belirsizlik kırmızıdır. Commit yazarı denetlenmez
    (bulut oturumu commit'leri sağlayıcı kimliğiyle atılır)."""
    makine = ayar.get("makine_kullanicisi")
    if not isinstance(makine, str) or not makine or giris(pr, "user", "login") != makine.casefold():
        s.kirmizi("is-yazar", "onaysız birleşecek PR'ı makine hesabı açmamış")
    govde = pr.get("body") if isinstance(pr.get("body"), str) else ""
    nolar = sorted(set(IS_BAGI.findall(govde)))
    if len(nolar) != 1:
        s.kirmizi("is-bagi-yok", f"PR gövdesinde tam bir 'Closes #N' satırı olmalı (bulunan: {len(nolar)})")
        return
    no = int(nolar[0])
    s.baglam["is_no"] = no
    if not giris(pr, "head", "ref").startswith(f"is/{no}-"):
        s.kirmizi("is-dal-adi", f"dal adı is/{no}- ile başlamıyor")
    for o in api.sayfali("pulls", state="open"):
        if not isinstance(o, dict) or o.get("number") == n:
            continue
        if o.get("draft") is not True and giris(o, "head", "ref").startswith("is/"):
            s.kirmizi("baska-etkin-pr", f"başka etkin iş PR'ı açık: #{guvenli(o.get('number'))}")
    konu = api.al(f"issues/{no}")
    if not isinstance(konu, dict) or konu.get("number") != no or konu.get("pull_request") or konu.get("state") != "open":
        s.kirmizi("is-okunamadi", f"#{no} açık bir issue değil")
        return
    calisiyor = ayar["etiketler"].get("calisiyor")
    etiketler = {giris(e, "name") for e in konu.get("labels") or []}
    if not isinstance(calisiyor, str) or not calisiyor or calisiyor.casefold() not in etiketler:
        s.kirmizi("is-durumu", f"#{no} çalışıyor durumunda değil")
    bolum = KAPSAM_BOLUMU.search(konu.get("body") if isinstance(konu.get("body"), str) else "")
    desenler = re.findall(r"`([^`\r\n]+)`", bolum.group(1)) if bolum else []
    if not desenler:
        s.kirmizi("is-kapsam-yok", f"#{no} gövdesinde izinli dosya kapsamı okunamadı")
        return
    try:
        derli = [desen_derle(d.strip()) for d in desenler]
    except KapiHatasi as h:
        s.kirmizi("is-kapsam-yok", f"#{no} kapsam deseni geçersiz: {guvenli(h)}")
        return
    for d in dosyalar:
        yollar = [d.get("filename")] if isinstance(d, dict) else [None]
        if isinstance(d, dict) and d.get("previous_filename") is not None:
            yollar.append(d.get("previous_filename"))
        for yol in yollar:
            if not isinstance(yol, str) or not any(r.fullmatch(yol) for r in derli):
                s.kirmizi("kapsam-disi", f"işin izinli kapsamı dışında yol: {guvenli(yol)}")


def sinif_hesapla(api: Api, dosyalar: list, harita: Harita, ana: str, head: str, s: Sonuc) -> None:
    eklenen_test = silinen_test = 0
    r3_dosyalar, oteki = [], []
    for d in dosyalar:
        ad = d.get("filename") if isinstance(d, dict) else None
        if not isinstance(ad, str) or not ad:
            raise KapiHatasi("dosya adı yok")
        adlar = [ad]
        if isinstance(d.get("previous_filename"), str):
            adlar.append(d["previous_filename"])
        durum = d.get("status")
        dosya_sinifi = yuksek(*(harita.sinif(a) for a in adlar))
        for a in adlar:
            if not any(harita.uyar(k, a) for k in SINIFLAR):
                s.yukselt("R2", "bilinmeyen-yol", f"listelenmeyen yol: {guvenli(a)}")
        s.yukselt(dosya_sinifi, "yol", guvenli(ad))
        (r3_dosyalar if dosya_sinifi == "R3" else oteki).append(guvenli(ad))

        test_mi = any(harita.uyar("testler", a) for a in adlar)
        patch = d.get("patch")
        eklenen, silinen = patch_satirlari(patch) if isinstance(patch, str) else ([], [])
        if test_mi:
            if durum == "removed":
                s.yukselt("R2", "test-silindi", f"test dosyası silindi: {guvenli(ad)}")
            elif durum == "renamed":
                s.yukselt("R2", "test-adlandirma", f"test dosyası yeniden adlandırıldı: {guvenli(ad)}")
            elif durum != "added" and (d.get("deletions") or 0) > 0:
                s.yukselt("R2", "test-silinen-satir", f"var olan testte silinen satır: {guvenli(ad)}")
            if not isinstance(patch, str) and durum != "removed" and (d.get("changes") or 0) > 0:
                s.yukselt("R2", "patch-yok", f"test farkı okunamadı: {guvenli(ad)}")
            if any(SKIP.search(x) for x in eklenen):
                s.yukselt("R2", "test-skip", f"eklenen Skip: {guvenli(ad)}")
            if any(DERLEME_OZNITELIGI.search(x) for x in eklenen):
                s.yukselt("R2", "test-derleme-ozniteligi", f"ModuleInitializer ya da derleme düzeyi öznitelik: {guvenli(ad)}")
            eklenen_test += sum(1 for x in eklenen if TEST_BILDIRIMI.search(x))
            silinen_test += sum(1 for x in silinen if TEST_BILDIRIMI.search(x))
        if any(harita.uyar("altin", a) for a in adlar) and durum != "added":
            s.yukselt("R2", "altin-degisti", f"altın görsel değişti ya da silindi: {guvenli(ad)}")
        if ".github/kapi/taban.json" in adlar:
            taban_denetle(api, ana, head, s)

    if silinen_test > eklenen_test:
        s.yukselt("R2", "test-sayisi", f"düşen test sayısı: -{silinen_test} +{eklenen_test}")
    ozel_giris_denetle(api, ana, head, s)
    if r3_dosyalar and oteki:
        s.bilgi("ayir", "R3 dosyaları: " + ", ".join(r3_dosyalar) + " | R3 dışı: " + ", ".join(oteki))


def taban_oku(api: Api, sha: str) -> dict | None:
    try:
        yanit = api.al("contents/.github/kapi/taban.json", ref=sha)
    except KapiHatasi:
        return None
    try:
        return json.loads(base64.b64decode(yanit["content"]).decode("utf-8"))
    except Exception:  # noqa: BLE001
        return None


def taban_denetle(api: Api, ana: str, head: str, s: Sonuc) -> None:
    eski, yeni = taban_oku(api, ana), taban_oku(api, head)
    if eski is None:
        raise KapiHatasi("main'deki taban.json okunamadı")
    for ortam, deger in eski.items():
        if not isinstance(deger, dict) or "gecen_en_az" not in deger:
            continue
        yeni_deger = (yeni or {}).get(ortam)
        if not isinstance(yeni_deger, dict) or not isinstance(yeni_deger.get("gecen_en_az"), int) or (
            yeni_deger["gecen_en_az"] < deger["gecen_en_az"]
        ):
            s.yukselt("R3", "taban-dusurme", f"taban.json düşürme: {guvenli(ortam)}")


def ozel_girisler(api: Api, sha: str) -> dict:
    agac = api.al(f"git/trees/{sha}", recursive=1)
    if not isinstance(agac, dict) or agac.get("truncated") is not False or not isinstance(agac.get("tree"), list):
        raise KapiHatasi("ağaç eksik ya da kesik")
    return {
        g.get("path"): (g.get("mode"), g.get("sha"))
        for g in agac["tree"]
        if isinstance(g, dict) and g.get("mode") in ("120000", "160000")
    }


def ozel_giris_denetle(api: Api, ana: str, head: str, s: Sonuc) -> None:
    eski, yeni = ozel_girisler(api, ana), ozel_girisler(api, head)
    for yol, deger in yeni.items():
        if eski.get(yol) != deger:
            s.yukselt("R3", "ozel-giris", f"yeni ya da değişen sembolik bağ/alt modül: {guvenli(yol)}")


def boyut_denetle(dosyalar: list, harita: Harita, ayar: dict, s: Sonuc) -> None:
    satir = sayi = 0
    for d in dosyalar:
        adlar = [d["filename"]] + ([d["previous_filename"]] if isinstance(d.get("previous_filename"), str) else [])
        if d.get("status") == "renamed" and (d.get("changes") or 0) == 0:
            continue  # yalnız taşıma
        if any(harita.uyar(k, a) for k in ("testler", "uretilmis") for a in adlar):
            continue
        if all(harita.sinif(a) == "R0" for a in adlar):
            continue
        sayi += 1
        satir += (d.get("additions") or 0) + (d.get("deletions") or 0)
    s.baglam["boyut"] = {"satir": satir, "dosya": sayi}
    if satir > ayar["boyut"]["satir"] or sayi > ayar["boyut"]["dosya"]:
        s.kirmizi("boyut-bol", f"böl: {satir} ürün satırı, {sayi} dosya (eşik {ayar['boyut']['satir']} / {ayar['boyut']['dosya']})")


def etki_coz(ayar: dict) -> dict | None:
    """ayar.json `etki` (issue #367). None: etki matrisi kapalı (tam matris).
    Biçim: {grup: {desenler, isler, ortamlar}}; her liste dolu ve metin,
    işler `beklenen_isler` içinde ve gruplar arasında ayrık olmalı. Bozuk
    biçim kapalı-hatadır."""
    etki = ayar.get("etki")
    if etki is None:
        return None
    if not isinstance(etki, dict) or not etki:
        raise KapiHatasi("ayar.json: etki sözlük değil ya da boş")
    gorulen: set[str] = set()
    for grup, g in etki.items():
        if not isinstance(g, dict) or set(g) != {"desenler", "isler", "ortamlar"}:
            raise KapiHatasi(f"ayar.json: etki grubu biçimi beklenen değil: {guvenli(grup)}")
        for alan in ("desenler", "isler", "ortamlar"):
            if not isinstance(g[alan], list) or not g[alan] or not all(isinstance(x, str) and x for x in g[alan]):
                raise KapiHatasi(f"ayar.json: etki {guvenli(grup)}.{alan} dolu metin listesi değil")
        for d in g["desenler"]:
            desen_derle(d)
        isler = set(g["isler"])
        if not isler <= set(ayar["beklenen_isler"]) or "sayim" in isler or isler & gorulen:
            raise KapiHatasi(f"ayar.json: etki {guvenli(grup)}.isler beklenen işlerin ayrık alt kümesi değil")
        gorulen |= isler
    return etki


def etki_gruplari(harita: Harita, etki: dict, adlar: list[str]) -> tuple[set[str] | None, str]:
    """Değişen yolların (yeniden adlandırmada iki ad) gerektirdiği gruplar.
    None: tam matris. `.github/` ve R3 yolu, tam bir gruba düşmeyen ya da
    listelenmeyen her yol ve boş liste tam matristir; `esdeger` yolu iş
    gerektirmez."""
    if not adlar:
        return None, "değişen yol yok"
    gruplar: set[str] = set()
    for a in adlar:
        if a.startswith(".github/") or harita.uyar("R3", a):
            return None, f".github ya da R3 yolu: {guvenli(a)}"
        if harita.uyar("esdeger", a):
            continue
        uyan = [k for k, g in etki.items() if any(desen_derle(d).fullmatch(a) for d in g["desenler"])]
        if len(uyan) != 1:
            return None, f"tek gruba düşmeyen yol: {guvenli(a)}"
        gruplar.add(uyan[0])
    return gruplar, "gruplar: " + (", ".join(sorted(gruplar)) or "yok (yalnız eşdeğer belge)")


def gerekli_hesapla(harita: Harita, ayar: dict, adlar: list[str]) -> tuple[set[str], set[str] | None, str]:
    """Issue #367: (gerekli işler, gerekli sayım ortamları ya da None=hepsi,
    açıklama). Yetki bu hesaptadır; PR'ın kendi ci.yml koşulu yalnız
    eniyilemedir. Gruba bağlı olmayan beklenen iş her zaman gereklidir;
    `sayim` en az bir grup gerekliyse gereklidir."""
    beklenen = set(ayar["beklenen_isler"])
    etki = etki_coz(ayar)
    if etki is None:
        return beklenen, None, "etki matrisi kapalı: tam matris"
    gruplar, neden = etki_gruplari(harita, etki, adlar)
    if gruplar is None:
        return beklenen, None, f"tam matris ({neden})"
    grup_isleri = {i for g in etki.values() for i in g["isler"]}
    gerekli = {i for k in gruplar for i in etki[k]["isler"]} | (beklenen - grup_isleri - {"sayim"})
    if gruplar and "sayim" in beklenen:
        gerekli.add("sayim")
    return gerekli, {o for k in gruplar for o in etki[k]["ortamlar"]}, neden


def dosya_adlari(dosyalar: list) -> list[str]:
    adlar: list[str] = []
    for d in dosyalar:
        ad = d.get("filename") if isinstance(d, dict) else None
        if not isinstance(ad, str) or not ad:
            raise KapiHatasi("dosya adı yok")
        adlar.append(ad)
        if isinstance(d.get("previous_filename"), str):
            adlar.append(d["previous_filename"])
    return adlar


def ci_dogrula(api: Api, depo: str, head: str, ana: str, harita: Harita, ayar: dict, s: Sonuc,
               dosyalar: list | None = None) -> None:
    yol = ayar["ci_is_akisi"]
    akislar = [w for w in api.sayfali("actions/workflows", anahtar="workflows") if isinstance(w, dict) and w.get("path") == yol]
    if len(akislar) != 1 or not isinstance(akislar[0].get("id"), int):
        s.kirmizi("ci-akis-yok", f"{yol} iş akışı tek ve belirli değil")
        return
    wid = akislar[0]["id"]
    kosular = [
        r
        for r in api.sayfali(f"actions/workflows/{wid}/runs", anahtar="workflow_runs", head_sha=head, event="pull_request")
        if isinstance(r, dict)
        and r.get("head_sha") == head
        and r.get("event") == "pull_request"
        and r.get("workflow_id") == wid
        and r.get("path") == yol
        and giris(r, "head_repository", "full_name") == depo.casefold()
    ]
    if not kosular:
        s.kirmizi("ci-kosu-yok", "HEAD için pull_request ci koşusu yok")
        return
    kosu = max(kosular, key=lambda r: (zaman(r.get("created_at")), r.get("id") or 0))
    deneme = kosu.get("run_attempt")
    s.baglam.update({"is_akisi_kimligi": wid, "is_akisi_yolu": yol, "kosu_kimligi": kosu.get("id"), "kosu_denemesi": deneme})
    if kosu.get("status") != "completed":
        s.kirmizi("ci-suruyor", "ci koşusu bitmedi")
        return
    if kosu.get("conclusion") != "success":
        s.kirmizi("ci-basarisiz", f"ci sonucu: {guvenli(kosu.get('conclusion'))}")

    # Düzeltme turu 1 eki, madde 1: koşunun gerçek checkout SHA'sı. ci.yml
    # `run-name: ci ${{ github.sha }}` yazar; pull_request olayında github.sha
    # birleşim ref'inin son commit'idir ve yeniden koşmada aynı kalır. REST
    # workflow-run şeması `display_title`'ı "run-name ayarlıysa onun değeri"
    # diye tanımlar. Alan yoksa ya da biçimi tam tutmuyorsa (run-name yoksa
    # alan PR başlığıdır) kapalı-hata; başka SHA taşıyorsa kırmızı. Ağaç ve
    # ata denetimleri (birlesim_bagi) gerekli koşul olarak sürer.
    baslik = kosu.get("display_title")
    m = KOSU_BASLIGI.fullmatch(baslik) if isinstance(baslik, str) else None
    birlesim = s.baglam.get("birlesim_sha")
    if not m:
        s.kirmizi("ci-checkout-yok", "kapalı-hata: koşunun checkout SHA'sı okunamadı (display_title 'ci <sha>' değil)")
    else:
        s.baglam["kosu_checkout_sha"] = m.group(1)
        esit = isinstance(birlesim, str) and m.group(1) == birlesim
        # Issue #318 madde 3: GitHub bekleyen PR'ın deneme birleşim commit'ini
        # içerik değişmeden yeniden üretebilir (aynı ebeveynler ve ağaç, başka
        # SHA). Checkout commit'inin ebeveynleri tam (güncel main, HEAD) ve
        # ağacı güncel birleşim ağacına eşitse koşu aynı içeriği sınamıştır.
        # Commit ya da birleşim ağacı okunamazsa ci-checkout-farkli sürer.
        birlesim_agaci = s.baglam.get("birlesim_agaci")
        if not esit and isinstance(birlesim, str) and isinstance(birlesim_agaci, str):
            try:
                c = api.al(f"commits/{m.group(1)}")
                c_ebeveyn, c_agac = [sha_al(p, "sha") for p in c["parents"]], sha_al(c, "commit", "tree", "sha")
            except (KapiHatasi, KeyError, TypeError):
                pass
            else:
                if c_ebeveyn == [ana, head] and c_agac == birlesim_agaci:
                    esit = True
                    s.baglam["kosu_checkout_yeniden_uretilmis"] = {"kosu": m.group(1), "birlesim": birlesim}
        if not esit:
            s.kirmizi("ci-checkout-farkli", "koşunun checkout SHA'sı güncel birleşim SHA'sı değil: koşu yenilenmeli")

    # Koşunun sınadığı içerik zamandan değil içerikten bağlanır (birlesim_bagi):
    # HEAD güncel main'i içeriyor ve birleşim ağacı HEAD ağacına eşitse, HEAD'e
    # ait her pull_request koşusu aynı ağacı sınamıştır. Burada main'in güncel
    # ucundaki push koşusu doğrulanır ve sayımı okunur (dinamik taban).
    main_sayim = main_kosusu(api, depo, wid, yol, ana, harita, ayar, s)

    if not isinstance(deneme, int) or deneme < 1:
        s.kirmizi("ci-is-eksik", "koşu denemesi belirsiz")
        return
    isler = api.sayfali(f"actions/runs/{kosu['id']}/attempts/{deneme}/jobs", anahtar="jobs")
    durum = {}
    for i in isler:
        if isinstance(i, dict) and isinstance(i.get("name"), str):
            durum.setdefault(i["name"], []).append(i.get("conclusion"))
    s.baglam["isler"] = {k: v for k, v in durum.items()}
    # Issue #367: gerekli iş kümesi, sınıfın hesaplandığı aynı dosya listesinden
    # çıkar. Gerekli iş tekil ve yeşil olmalı; gerekli olmayan iş atlanmış
    # olabilir ama koşup düşmüşse kırmızıdır. Atlanan iş yeşil sayılmaz:
    # hükümde "gerekli değil" diye adlandırılır.
    gerekli, gerekli_ortamlar, etki_notu = gerekli_hesapla(harita, ayar, dosya_adlari(dosyalar or []))
    s.baglam["gerekli_isler"] = sorted(gerekli)
    gereksiz = sorted(set(ayar["beklenen_isler"]) - gerekli)
    if gereksiz:
        s.bilgi("etki", f"{etki_notu}; gerekli değil: {', '.join(gereksiz)}")
    for ad in ayar["beklenen_isler"]:
        if ad not in gerekli:
            if any(c not in ("success", "skipped") for c in durum.get(ad, [])):
                s.kirmizi("ci-is-basarisiz", f"iş yeşil değil: {ad}")
            continue
        if ad not in durum:
            s.kirmizi("ci-is-eksik", f"beklenen iş yok: {ad}")
        elif len(durum[ad]) != 1:
            s.kirmizi("ci-is-yinelenen", f"iş tekil değil: {ad} ({len(durum[ad])})")
        elif any(c != "success" for c in durum[ad]):
            s.kirmizi("ci-is-basarisiz", f"iş yeşil değil: {ad}")
    for ad, sonuclar in durum.items():
        if ad not in ayar["beklenen_isler"] and any(c not in ("success", "skipped") for c in sonuclar):
            s.kirmizi("ci-is-basarisiz", f"iş yeşil değil: {guvenli(ad)}")

    suit = api.al(f"check-suites/{kosu.get('check_suite_id')}")
    uygulama = giris(suit, "app", "slug")
    s.baglam["kosu_uygulamasi"] = uygulama
    if uygulama != ayar["ci_uygulamasi"].casefold():
        s.kirmizi("ci-uygulama", f"koşuyu yazan uygulama beklenen değil: {guvenli(uygulama)}")

    # GP-04b (issue #276) madde 6: PR'ın sayımı yalnız yukarıda doğrulanan
    # koşunun (iş akışı, olay, HEAD, birleşim SHA'sı, deneme, uygulama) `sayim`
    # işinin tek `sayim-ozet` notundan okunur; PR gövdesi, başlığı ya da başka
    # işin notu kaynak değildir.
    if "sayim" in ayar["beklenen_isler"] and "sayim" not in gerekli:
        # Hiçbir test ortamı gerekli değil (yalnız eşdeğer belge): PR sayımı
        # aranmaz. main ucunun sayımı yukarıda yine doğrulanmıştır.
        s.baglam["pr_sayimi"] = "gerekli değil"
        return
    try:
        pr_sayim = sayim_notu(api, isler)
    except KapiHatasi as h:
        s.kirmizi("pr-sayim-yok", f"kapalı-hata: PR koşusunun sayımı okunamadı: {h}")
        return
    s.baglam["pr_sayimi"] = {guvenli(k): v for k, v in pr_sayim.items()}
    if main_sayim is not None:
        dinamik_taban(api, ana, main_sayim, pr_sayim, s, gerekli_ortamlar)


def birlesim_bagi(api: Api, ana: str, head: str, birlesim_commit: object, s: Sonuc) -> None:
    """Düzeltme turu 1, madde 1 (fark 2). Koşu kaydı sınadığı birleşim SHA'sını
    taşımaz; bu yüzden bağ içerikten kurulur: HEAD güncel main ucunu içerir
    (compare: geride 0) ve güncel birleşim commit'inin ağacı HEAD'in ağacına
    eşittir. Varsayımlar: main yalnız ileri gider; PR'ın hedef dalı değişmez.
    O zaman HEAD'e ait her pull_request koşusu bu ağacı sınamıştır."""
    kar = api.al(f"compare/{ana}...{head}")
    geride = kar.get("behind_by") if isinstance(kar, dict) else None
    if not isinstance(geride, int) or isinstance(geride, bool):
        raise KapiHatasi("compare: behind_by okunamadı")
    s.baglam["main_gerisinde"] = geride
    if geride != 0:
        s.kirmizi("head-main-gerisinde", f"HEAD güncel main'in {geride} commit gerisinde: dal main ile güncellenmeli")
    birlesim_agaci = sha_al(birlesim_commit, "commit", "tree", "sha")
    head_agaci = sha_al(api.al(f"commits/{head}"), "commit", "tree", "sha")
    s.baglam.update({"birlesim_agaci": birlesim_agaci, "head_agaci": head_agaci})
    if birlesim_agaci != head_agaci:
        s.kirmizi("birlesim-agaci-farkli", "birleşim ağacı HEAD ağacından farklı: koşunun sınadığı içerik HEAD'e bağlanamıyor")


SAYIM_BASLIGI = "sayim-ozet"
KOSU_BASLIGI = re.compile(r"ci ([0-9a-f]{40})")


def main_kosusu(api: Api, depo: str, wid: int, yol: str, ana: str, harita: Harita, ayar: dict, s: Sonuc) -> dict | None:
    """main'in güncel ucundaki güvenilir push koşusunu doğrular ve `sayim`
    notunu döner. PR koşusuyla aynı kimlik denetimleri: iş akışı kimliği ve
    yolu, olay, dal, depo, checkout SHA'sı (`display_title` = `ci <ana>`),
    koşuyu yazan uygulama. Koşu yoksa, kırmızıysa, belirsizse ya da sayımı
    okunamıyorsa kırmızı (kapalı-hata) ve None; eski koşuya düşülmez."""
    itmeler = [
        r
        for r in api.sayfali(f"actions/workflows/{wid}/runs", anahtar="workflow_runs", event="push", branch=ayar["ana_dal"], head_sha=ana)
        if isinstance(r, dict)
        and r.get("head_sha") == ana
        and r.get("event") == "push"
        and r.get("head_branch") == ayar["ana_dal"]
        and r.get("workflow_id") == wid
        and r.get("path") == yol
        and giris(r, "head_repository", "full_name") == depo.casefold()
    ]
    if not itmeler:
        s.kirmizi("main-ci-yok", "kapalı-hata: main'in güncel ucu için push ci koşusu yok")
        return None
    son = max(itmeler, key=lambda r: (zaman(r.get("created_at")), r.get("id") or 0))
    if son.get("status") != "completed" or son.get("conclusion") != "success":
        s.kirmizi("main-kirmizi", "main'in güncel ucundaki ci yeşil değil (ya da bitmedi)")
        return None
    deneme = son.get("run_attempt")
    if not isinstance(son.get("id"), int) or not isinstance(deneme, int) or isinstance(deneme, bool) or deneme < 1:
        s.kirmizi("main-ci-belirsiz", "kapalı-hata: main push koşusunun kimliği ya da denemesi belirsiz")
        return None
    s.baglam["main_kosu_kimligi"] = son["id"]
    s.baglam["main_kosu_denemesi"] = deneme
    if son.get("display_title") != f"ci {ana}":
        s.kirmizi("main-ci-belirsiz", "kapalı-hata: main push koşusunun checkout SHA'sı main'in ucu değil")
        return None
    if giris(api.al(f"check-suites/{son.get('check_suite_id')}"), "app", "slug") != ayar["ci_uygulamasi"].casefold():
        s.kirmizi("main-ci-belirsiz", "kapalı-hata: main push koşusunu yazan uygulama beklenen değil")
        return None
    isler = api.sayfali(f"actions/runs/{son['id']}/attempts/{deneme}/jobs", anahtar="jobs")
    # GP-04b düzeltme turu 1, madde 8 (a): main koşusunda beklenen her iş
    # (PR koşusuyla aynı liste) tekil ve yeşil olmalı; eksik, yinelenen ya da
    # atlanmış (skipped) iş kapalı-hatadır ve sayım okunmaz.
    durum: dict[str, list] = {}
    for i in isler:
        if isinstance(i, dict) and isinstance(i.get("name"), str):
            durum.setdefault(i["name"], []).append(i.get("conclusion"))
    if ayar.get("etki_main") is True and etki_coz(ayar) is not None:
        try:
            return etki_main(api, depo, wid, yol, ana, isler, durum, harita, ayar, s)
        except KapiHatasi as h:
            s.kirmizi("main-capa-kirmizi", f"kapalı-hata: main'in etki kanıtı kurulamadı: {h}")
            return None
    agir = [durum.get(ad) for ad in ayar["beklenen_isler"]]
    if all(d == ["skipped"] for d in agir):
        return ayni_agac(api, depo, wid, yol, ana, son, durum, harita, ayar, s)
    if ["skipped"] in agir and ["success"] in agir:
        s.kirmizi("ayni-agac-karma", "kapalı-hata: main push koşusunda ağır işlerin bir kısmı atlanmış, bir kısmı koşmuş")
    is_hatasi = False
    for ad in ayar["beklenen_isler"]:
        sonuclar = durum.get(ad, [])
        if len(sonuclar) != 1:
            s.kirmizi("main-ci-is-eksik", f"kapalı-hata: main push koşusunda {guvenli(ad)} işi tek değil ({len(sonuclar)})")
            is_hatasi = True
        elif sonuclar[0] != "success":
            s.kirmizi("main-ci-is-basarisiz", f"kapalı-hata: main push koşusunda {guvenli(ad)} yeşil değil: {guvenli(sonuclar[0])}")
            is_hatasi = True
    if is_hatasi:
        return None
    try:
        sayim = sayim_notu(api, isler)
    except KapiHatasi as h:
        s.kirmizi("taban-sayim-yok", f"kapalı-hata: main'in push koşusunun sayımı okunamadı: {h}")
        return None
    s.baglam.update({"main_yolu": "tam", "main_sayimi": {guvenli(k): v for k, v in sayim.items()}})
    return sayim


FARK_SINIRI = 300


def main_gruplari(api: Api, harita: Harita, etki: dict, sha: str, bellek: dict) -> tuple[set[str], str | None]:
    """Issue #367 ikinci adım: main commit'i C'nin itme koşusunda gerekli
    gruplar ve C'nin birinci ebeveyni. Bütün gruplar gereklidir: C tam iki
    ebeveynli değilse; C ile birinci ebeveyninin commit tarihi (UTC günü)
    farklıysa (günün ilk birleşmesi; bu yalnız commit günü güvencesidir,
    güvenilir saat değildir: tazeliğin sert sınırı `etki_main_adim`dir);
    C^1..C farkı eksik okunmuşsa ya da tam matris isteyen yol taşıyorsa.
    Aksi durumda yalnız farkın dokunduğu gruplar. `etki_ciktisi` aynı kuralı
    yerel git ile uygular; ikisi ayrışırsa hüküm buradakidir."""
    if sha in bellek:
        return bellek[sha]
    hepsi = set(etki)
    c = api.al(f"commits/{sha}")
    if not isinstance(c, dict) or c.get("sha") != sha:
        raise KapiHatasi("main commit'i okunamadı")
    ebeveyn = [sha_al(e, "sha") for e in c.get("parents") or []]
    ilk = ebeveyn[0] if ebeveyn else None
    if len(ebeveyn) != 2:
        sonuc = hepsi
    else:
        e = api.al(f"commits/{ilk}")
        if not isinstance(e, dict) or e.get("sha") != ilk:
            raise KapiHatasi("main commit'inin birinci ebeveyni okunamadı")
        gun = [zaman(((x.get("commit") or {}).get("committer") or {}).get("date")).astimezone(dt.timezone.utc).date()
               for x in (c, e)]
        fark = api.al(f"compare/{ilk}...{sha}")
        dosyalar = fark.get("files") if isinstance(fark, dict) else None
        if gun[0] != gun[1] or not isinstance(dosyalar, list) or len(dosyalar) >= FARK_SINIRI:
            sonuc = hepsi
        else:
            gruplar, _ = etki_gruplari(harita, etki, dosya_adlari(dosyalar))
            sonuc = hepsi if gruplar is None else gruplar
    bellek[sha] = (sonuc, ilk)
    return bellek[sha]


def itme_kosusu(api: Api, depo: str, wid: int, yol: str, sha: str, ayar: dict) -> list:
    """main commit'i `sha`nın güvenilir, bitmiş ve yeşil itme koşusunun
    işleri; main_kosusu ile aynı kimlik denetimleri. Tutmayan her koşul
    KapiHatasi'dır."""
    itmeler = [
        r
        for r in api.sayfali(f"actions/workflows/{wid}/runs", anahtar="workflow_runs", event="push", branch=ayar["ana_dal"], head_sha=sha)
        if isinstance(r, dict) and r.get("head_sha") == sha and r.get("event") == "push"
        and r.get("head_branch") == ayar["ana_dal"] and r.get("workflow_id") == wid and r.get("path") == yol
        and giris(r, "head_repository", "full_name") == depo.casefold()
    ]
    if not itmeler:
        raise KapiHatasi("çapa commit'i için push ci koşusu yok")
    son = max(itmeler, key=lambda r: (zaman(r.get("created_at")), r.get("id") or 0))
    deneme = son.get("run_attempt")
    if son.get("status") != "completed" or son.get("conclusion") != "success":
        raise KapiHatasi("çapa koşusu yeşil değil (ya da bitmedi)")
    if not isinstance(son.get("id"), int) or not isinstance(deneme, int) or isinstance(deneme, bool) or deneme < 1:
        raise KapiHatasi("çapa koşusunun kimliği ya da denemesi belirsiz")
    if son.get("display_title") != f"ci {sha}":
        raise KapiHatasi("çapa koşusunun checkout SHA'sı çapa commit'i değil")
    if giris(api.al(f"check-suites/{son.get('check_suite_id')}"), "app", "slug") != ayar["ci_uygulamasi"].casefold():
        raise KapiHatasi("çapa koşusunu yazan uygulama beklenen değil")
    return api.sayfali(f"actions/runs/{son['id']}/attempts/{deneme}/jobs", anahtar="jobs")


def etki_main(api: Api, depo: str, wid: int, yol: str, ana: str, isler: list, durum: dict, harita: Harita,
              ayar: dict, s: Sonuc) -> dict | None:
    """Issue #367 ikinci adım: main ucu T'nin itme koşusu etki matrisiyle
    daralmış olabilir. T'de gerekli işler tekil ve yeşil olmalı; gerekli
    olmayan iş atlanmış olabilir, koşup düşmüşse kırmızı. Her grubun sayımı
    çapadan okunur: birinci ebeveyn zincirinde o grubun gerekli olduğu en
    yakın commit (T dahil), en çok `etki_main_adim` adım geride; grubun
    işleri T'de koşup geçmişse çapa T'dir. Eksik ortam sayımı taşınmaz:
    `dinamik_taban` taban.json'daki her ortamı zorunlu tutar. Aradaki her
    commit'te grubun gerekli olmadığı (girdileri değişmedi) aynı kuralla
    doğrulanır; çapa koşusu kimlik denetimlerinden geçer. PR koşusundan
    kanıt taşınmaz. Kurulamayan her kanıt kapalı-hatadır."""
    etki = etki_coz(ayar)
    sinir = ayar.get("etki_main_adim")
    if not isinstance(sinir, int) or isinstance(sinir, bool) or not 1 <= sinir <= 100:
        raise KapiHatasi("ayar.json: etki_main_adim 1–100 arası tamsayı değil")
    bellek: dict = {}
    gruplar_t, _ = main_gruplari(api, harita, etki, ana, bellek)
    grup_isi = {i: k for k, g in etki.items() for i in g["isler"]}
    hata = False
    on_is = ayar.get("on_is")
    if not isinstance(on_is, str):
        raise KapiHatasi("ayar.json: on_is yok")
    for ad in [on_is, *ayar["beklenen_isler"]]:
        sonuclar = durum.get(ad, [])
        gerekli = grup_isi[ad] in gruplar_t if ad in grup_isi else (ad != "sayim" or bool(gruplar_t))
        if len(sonuclar) != 1:
            s.kirmizi("main-ci-is-eksik", f"kapalı-hata: main push koşusunda {guvenli(ad)} işi tek değil ({len(sonuclar)})")
            hata = True
        elif not gerekli:
            if sonuclar[0] not in ("success", "skipped"):
                s.kirmizi("main-ci-is-basarisiz", f"kapalı-hata: main push koşusunda {guvenli(ad)} yeşil değil")
                hata = True
        elif sonuclar[0] != "success":
            s.kirmizi("main-ci-is-basarisiz", f"kapalı-hata: main push koşusunda {guvenli(ad)} yeşil değil: {guvenli(sonuclar[0])}")
            hata = True
    if hata:
        return None
    sayim: dict[str, int] = {}
    capalar: dict[str, dict] = {}
    for k, g in etki.items():
        sha, adim, capa_isleri = ana, 0, isler
        # Grubun işleri T'de koşup geçtiyse (gerekli olmasa da: yeniden
        # koşu ya da ön işin temkinli kararı) kanıt T'dir; eski çapa aranmaz.
        kostu = all(durum.get(ad) == ["success"] for ad in g["isler"]) and durum.get("sayim") == ["success"]
        while not kostu and k not in main_gruplari(api, harita, etki, sha, bellek)[0]:
            sha, adim = main_gruplari(api, harita, etki, sha, bellek)[1], adim + 1
            if adim > sinir or sha is None:
                s.kirmizi("main-capa-yok", f"kapalı-hata: {guvenli(k)} grubunun main'de koştuğu commit {sinir} adımda bulunamadı")
                return None
        if sha != ana:
            capa_isleri = itme_kosusu(api, depo, wid, yol, sha, ayar)
            capa_durumu: dict[str, list] = {}
            for i in capa_isleri:
                if isinstance(i, dict) and isinstance(i.get("name"), str):
                    capa_durumu.setdefault(i["name"], []).append(i.get("conclusion"))
            if any(capa_durumu.get(ad) != ["success"] for ad in [on_is, *g["isler"]]):
                raise KapiHatasi(f"çapa koşusunda ön iş ya da {guvenli(k)} işleri tekil ve yeşil değil")
        notu = sayim_notu(api, capa_isleri)
        for o in g["ortamlar"]:
            if o in notu:
                sayim[o] = notu[o]
        capalar[guvenli(k)] = {"sha": sha, "adim": adim}
    s.baglam.update({"main_yolu": "etki", "main_capalari": capalar, "main_sayimi": {guvenli(k): v for k, v in sayim.items()}})
    return sayim


def ayni_agac(api: Api, depo: str, wid: int, yol: str, ana: str, kosu: dict, durum: dict, harita: Harita,
              ayar: dict, s: Sonuc) -> dict | None:
    """Issue #312 ve #314, madde 1–10. main ucu T'nin push koşusunda ağır
    işlerin tümü atlanmışsa kanıt, aynı ağacı sınamış PR koşusudur. Yol yalnız
    hiçbir denetim kırmızı yazmadıysa kabul eder ve kaynak koşunun sayımını
    main sayımı olarak döner; aksi hâlde None (kapalı-hata)."""
    once = len(s.nedenler)
    try:
        sayim = _ayni_agac(api, depo, wid, yol, ana, kosu, durum, harita, ayar, s)
    except KapiHatasi as h:
        s.kirmizi("ayni-agac-api", f"kapalı-hata: aynı ağaç kanıtı okunamadı: {guvenli(h)}")
        return None
    if sayim is None or len(s.nedenler) != once:
        return None
    s.baglam.update({"main_yolu": "ayni-agac", "main_sayimi": {guvenli(k): v for k, v in sayim.items()}})
    return sayim


def _ayni_agac(api: Api, depo: str, wid: int, yol: str, ana: str, kosu: dict, durum: dict, harita: Harita,
               ayar: dict, s: Sonuc) -> dict | None:
    beklenen = ayar["beklenen_isler"]
    # 1. Yalnız ilk deneme: yeniden koşturma altı işi gerçekten koşturmalıdır.
    if kosu.get("run_attempt") != 1:
        s.kirmizi("ayni-agac-deneme", "ağır işleri atlanmış main koşusunun denemesi 1 değil")
    # 2. Ön iş tekil ve yeşil; beklenen dışı hiçbir iş kırmızı değil.
    on_is = ayar.get("on_is")
    if not isinstance(on_is, str) or durum.get(on_is) != ["success"]:
        s.kirmizi("ayni-agac-on-is", f"ön iş tekil ve yeşil değil: {guvenli(on_is)}")
    for ad, sonuclar in durum.items():
        if ad not in beklenen and ad != on_is and any(c not in ("success", "skipped") for c in sonuclar):
            s.kirmizi("ayni-agac-yabanci-is", f"beklenen dışı iş yeşil değil: {guvenli(ad)}")
    # 3. T tam iki ebeveynli ve tree(T) == tree(T^2).
    t = api.al(f"commits/{ana}")
    ebeveyn = t.get("parents") if isinstance(t, dict) else None
    if not isinstance(ebeveyn, list):
        raise KapiHatasi("main ucunun ebeveynleri okunamadı")
    if len(ebeveyn) != 2:
        s.kirmizi("ayni-agac-ebeveyn", f"main ucu tam iki ebeveynli bir birleşme değil ({len(ebeveyn)})")
        return
    p1, p2 = sha_al(ebeveyn[0], "sha"), sha_al(ebeveyn[1], "sha")
    s.baglam["ayni_agac"] = {"t1": p1, "t2": p2}
    t_agaci = sha_al(t, "commit", "tree", "sha")
    if t_agaci != sha_al(api.al(f"commits/{p2}"), "commit", "tree", "sha"):
        s.kirmizi("ayni-agac-agac", "tree(T) != tree(T^2)")
    # 4. compare/T^1...T eksiksiz; her ad (eski ad dahil) esdeger listesinde.
    fark = api.al(f"compare/{p1}...{ana}")
    dosyalar = fark.get("files") if isinstance(fark, dict) else None
    if not isinstance(dosyalar, list) or len(dosyalar) >= FARK_SINIRI:
        s.kirmizi("ayni-agac-fark-eksik", "kapalı-hata: T^1...T dosya listesi yok ya da sınıra dayandı")
        dosyalar = None
    for d in dosyalar or []:
        if not isinstance(d, dict):
            raise KapiHatasi("fark: dosya kaydı nesne değil")
        adlar = [d.get("filename")] + ([d["previous_filename"]] if "previous_filename" in d else [])
        for a in adlar:
            if not isinstance(a, str) or not a:
                raise KapiHatasi("fark: dosya adı yok")
            if a.startswith(".github/"):
                s.kirmizi("ayni-agac-github", f"farkta .github yolu: {guvenli(a)}")
            elif not harita.uyar("esdeger", a):
                s.kirmizi("ayni-agac-liste-disi", f"farkta eşdeğerlik listesi dışı yol: {guvenli(a)}")
            # Issue #318 madde 1: eşdeğerlik listesi içinde de R3 yolu kabul edilmez.
            if harita.uyar("R3", a):
                s.kirmizi("ayni-agac-r3", f"farkta R3 yolu: {guvenli(a)}")
    # 5. commits/T/pulls tek birleşmiş PR: hedef main, birleşim T, HEAD T^2, çatal değil.
    prler = api.sayfali(f"commits/{ana}/pulls")
    pr_no = birlesme = None
    if len(prler) != 1 or not isinstance(prler[0], dict):
        s.kirmizi("ayni-agac-pr-yok", f"main ucu tek bir PR birleşmesine bağlanamıyor ({len(prler)})")
    else:
        pr = prler[0]
        if not pr.get("merged_at") or pr.get("merge_commit_sha") != ana:
            s.kirmizi("ayni-agac-pr-bag", "PR birleşmiş değil ya da birleşim commit'i T değil")
        if giris(pr, "base", "ref") != ayar["ana_dal"].casefold():
            s.kirmizi("ayni-agac-pr-hedef", "birleşen PR'ın hedef dalı main değil")
        if giris(pr, "head", "sha") != p2:
            s.kirmizi("ayni-agac-pr-head", "birleşen PR'ın head.sha değeri T^2 değil")
        if giris(pr, "head", "repo", "full_name") != depo.casefold():
            s.kirmizi("ayni-agac-pr-catal", "birleşen PR başka depodan (çatal)")
        if not isinstance(pr.get("number"), int) or isinstance(pr.get("number"), bool):
            raise KapiHatasi("birleşen PR numarası yok")
        pr_no = s.baglam["ayni_agac"]["kaynak_pr"] = pr["number"]
        # Issue #318 madde 2: birleşme anı. Okunamazsa kapalı-hata.
        try:
            birlesme = zaman(pr.get("merged_at"))
        except KapiHatasi:
            s.kirmizi("ayni-agac-zaman-yok", "kapalı-hata: birleşen PR'ın merged_at değeri okunamadı")
        tam = api.al(f"pulls/{pr_no}")
        if dosyalar is not None and (not isinstance(tam, dict) or tam.get("changed_files") != len(dosyalar)):
            s.kirmizi("ayni-agac-fark-eksik", "kapalı-hata: T^1...T dosya sayısı PR'ın dosya sayısını tutmuyor")
    # 6. İçerik: T^2 T^1'i içerir (compare: geride 0).
    kar = api.al(f"compare/{p1}...{p2}")
    geride = kar.get("behind_by") if isinstance(kar, dict) else None
    if not isinstance(geride, int) or isinstance(geride, bool):
        raise KapiHatasi("compare T^1...T^2: behind_by okunamadı")
    if geride != 0:
        s.kirmizi("ayni-agac-geride", f"T^2, T^1'i içermiyor ({geride} geride)")
    # 9. Birleşme anındaki bağ: T^2'de Kapı Uygulaması'nın en yeni kapi
    # denetimi yeşil (başka uygulamanınki sayılmaz) ve kurucunun T^2'ye onayı.
    uygulama = ayar.get("kapi_uygulama_kimligi")
    kapilar = [
        c
        for c in api.sayfali(f"commits/{p2}/check-runs", anahtar="check_runs", check_name="kapi")
        if isinstance(c, dict) and c.get("name") == "kapi" and c.get("head_sha") == p2
        and isinstance(uygulama, int) and isinstance(c.get("app"), dict) and c["app"].get("id") == uygulama
    ]
    if not kapilar:
        s.kirmizi("ayni-agac-kapi-yok", "T^2'de Kapı Uygulaması'nın kapi denetimi yok")
    elif max(kapilar, key=lambda c: (zaman(c.get("started_at")), c.get("id") or 0)).get("conclusion") != "success":
        s.kirmizi("ayni-agac-kapi-kirmizi", "T^2'deki en yeni kapi denetimi yeşil değil")
    # Issue #318 madde 2: birleşmeden önce bitmiş en az bir yeşil kapi denetimi.
    if kapilar and birlesme is not None:
        try:
            once = [zaman(c.get("completed_at")) <= birlesme for c in kapilar if c.get("conclusion") == "success"]
        except (KapiHatasi, TypeError):
            s.kirmizi("ayni-agac-zaman-yok", "kapalı-hata: T^2'deki yeşil kapi denetiminin completed_at değeri okunamadı")
        else:
            if not any(once):
                s.kirmizi("ayni-agac-kapi-zaman", "T^2'de birleşmeden önce tamamlanmış yeşil kapi denetimi yok")
    if pr_no is not None:
        incelemeler = api.sayfali(f"pulls/{pr_no}/reviews")
        if not kurucu_onayi(incelemeler, ayar["kurucu"].casefold(), p2):
            s.kirmizi("ayni-agac-onay-yok", "kurucunun T^2'ye onaylayan incelemesi yok")
        elif birlesme is not None:
            # Issue #318 madde 2: kurucunun son belirleyici (onaylayan) incelemesi birleşmeden önce.
            son = [i for i in incelemeler if isinstance(i, dict) and giris(i, "user", "login") == ayar["kurucu"].casefold()
                   and i.get("state") in ("APPROVED", "CHANGES_REQUESTED", "DISMISSED")][-1]
            try:
                if zaman(son.get("submitted_at")) > birlesme:
                    s.kirmizi("ayni-agac-onay-zaman", "kurucunun T^2'ye onayı birleşmeden sonra yazılmış")
            except (KapiHatasi, TypeError):
                s.kirmizi("ayni-agac-zaman-yok", "kapalı-hata: kurucu onayının submitted_at değeri okunamadı")
    # 7. Kaynak koşu: T^2'nin en yeni pull_request koşusu; daha eski yeşile düşülmez.
    # T^2'ye ait olup süzgecin bir koşuluna uymayan koşu kendi koduyla kırmızıdır.
    kaynaklar = []
    for r in api.sayfali(f"actions/workflows/{wid}/runs", anahtar="workflow_runs", head_sha=p2, event="pull_request"):
        if not isinstance(r, dict) or r.get("head_sha") != p2:
            continue
        uyum = {"olay": r.get("event") == "pull_request", "akis": r.get("workflow_id") == wid,
                "yol": r.get("path") == yol, "depo": giris(r, "head_repository", "full_name") == depo.casefold()}
        for kod in [k for k, v in uyum.items() if not v]:
            s.kirmizi(f"ayni-agac-kaynak-{kod}", f"T^2 koşusu süzgece uymuyor ({kod}): {guvenli(r.get('id'))}")
        if all(uyum.values()):
            kaynaklar.append(r)
    if not kaynaklar:
        s.kirmizi("ayni-agac-kaynak-yok", "T^2 için pull_request ci koşusu yok")
        return
    k = max(kaynaklar, key=lambda r: (zaman(r.get("created_at")), r.get("id") or 0))
    if k.get("status") != "completed":
        s.kirmizi("ayni-agac-kaynak-suruyor", "T^2'nin en yeni ci koşusu bitmedi")
        return
    if k.get("conclusion") != "success":
        s.kirmizi("ayni-agac-kaynak-kirmizi", f"T^2'nin en yeni ci koşusu yeşil değil: {guvenli(k.get('conclusion'))}")
        return
    deneme = k.get("run_attempt")
    if not isinstance(k.get("id"), int) or not isinstance(deneme, int) or isinstance(deneme, bool) or deneme < 1:
        raise KapiHatasi("kaynak koşunun kimliği ya da denemesi belirsiz")
    s.baglam["ayni_agac"].update({"kaynak_kosu": k["id"], "kaynak_deneme": deneme})
    # 6 (ek). Koşunun checkout SHA'sı M: ebeveynleri tam (T^1, T^2), ağacı tree(T).
    m = KOSU_BASLIGI.fullmatch(k["display_title"]) if isinstance(k.get("display_title"), str) else None
    if not m:
        s.kirmizi("ayni-agac-baslik", "kapalı-hata: kaynak koşunun display_title'ı 'ci <sha>' değil")
    else:
        s.baglam["ayni_agac"]["kaynak_m"] = m.group(1)
        try:
            mc = api.al(f"commits/{m.group(1)}")
            m_ebeveyn, m_agac = [sha_al(p, "sha") for p in mc["parents"]], sha_al(mc, "commit", "tree", "sha")
        except (KapiHatasi, KeyError, TypeError):
            s.kirmizi("ayni-agac-m-yok", "kapalı-hata: kaynak koşunun birleşim commit'i M okunamadı")
        else:
            if m_ebeveyn != [p1, p2]:
                s.kirmizi("ayni-agac-m-ebeveyn", "M'nin ebeveynleri (T^1, T^2) değil")
            if m_agac != t_agaci:
                s.kirmizi("ayni-agac-m-agac", "tree(M) != tree(T)")
    if giris(api.al(f"check-suites/{k.get('check_suite_id')}"), "app", "slug") != ayar["ci_uygulamasi"].casefold():
        s.kirmizi("ayni-agac-kaynak-uygulama", "kaynak koşuyu yazan uygulama beklenen değil")
    try:
        isler = api.sayfali(f"actions/runs/{k['id']}/attempts/{deneme}/jobs", anahtar="jobs")
    except KapiHatasi:
        s.kirmizi("ayni-agac-kaynak-yok", "kaynak koşunun işleri okunamadı (süresi dolmuş olabilir)")
        return
    # 8. Kaynak koşuda altı beklenen iş tekil ve yeşil.
    kdurum: dict[str, list] = {}
    for i in isler:
        if isinstance(i, dict) and isinstance(i.get("name"), str):
            kdurum.setdefault(i["name"], []).append(i.get("conclusion"))
    for ad in beklenen:
        sonuclar = kdurum.get(ad, [])
        if not sonuclar:
            s.kirmizi("ayni-agac-kaynak-is-eksik", f"kaynak koşuda iş yok: {guvenli(ad)}")
        elif len(sonuclar) > 1:
            s.kirmizi("ayni-agac-kaynak-is-yinelenen", f"kaynak koşuda iş tekil değil: {guvenli(ad)}")
        elif sonuclar[0] != "success":
            s.kirmizi("ayni-agac-kaynak-is-basarisiz", f"kaynak koşuda iş yeşil değil: {guvenli(ad)}")
    # 10. Taban: kaynak koşunun sayim-ozet notu; taban.json'daki her ortam bulunur.
    try:
        sayim = sayim_notu(api, isler)
    except KapiHatasi as h:
        s.kirmizi("ayni-agac-sayim-yok", f"kapalı-hata: kaynak koşunun sayımı okunamadı: {guvenli(h)}")
        return None
    taban = taban_oku(api, ana)
    eksik = [o for o, d in (taban or {}).items() if isinstance(d, dict) and "gecen_en_az" in d and o not in sayim]
    if taban is None or eksik:
        s.kirmizi("ayni-agac-sayim-eksik", f"kapalı-hata: kaynak sayımında ortam eksik: {guvenli(', '.join(eksik))}")
        return None
    return sayim


def tekil_anahtarli(ciftler: list) -> dict:
    """GP-04b düzeltme turu 1, madde 8 (b): yinelenen JSON anahtarı (ör. iki
    `mobil`) sessizce sonuncuyla örtülmez; reddedilir."""
    sonuc: dict = {}
    for k, v in ciftler:
        if k in sonuc:
            raise ValueError(f"yinelenen anahtar: {k}")
        sonuc[k] = v
    return sonuc


def sayim_notu(api: Api, isler: list) -> dict:
    """Doğrulanmış bir ci koşusunun (denemesinin) `sayim` işinin tek
    `sayim-ozet` notu: {ortam: geçen}. İş tek ve yeşil olmalı, not tam bir
    tane olmalı (ikinci not, örneğin başka çıktıdan sızan, kapalı-hata), ileti
    yalnız negatif olmayan tamsayı değerli bir JSON nesnesi olmalı."""
    sayim_isleri = [i for i in isler if isinstance(i, dict) and i.get("name") == "sayim"]
    if len(sayim_isleri) != 1:
        raise KapiHatasi(f"sayim işi tek değil ({len(sayim_isleri)})")
    if sayim_isleri[0].get("conclusion") != "success":
        raise KapiHatasi("sayim işi yeşil değil")
    m = re.search(r"/check-runs/([0-9]+)$", str(sayim_isleri[0].get("check_run_url") or ""))
    if not m:
        raise KapiHatasi("sayim işinin denetim kaydı yok")
    notlar = [
        n
        for n in api.sayfali(f"check-runs/{m.group(1)}/annotations")
        if isinstance(n, dict) and n.get("title") == SAYIM_BASLIGI
    ]
    if len(notlar) != 1:
        raise KapiHatasi(f"sayim-ozet notu tek değil ({len(notlar)})")
    if notlar[0].get("annotation_level") != "notice":
        raise KapiHatasi("sayim-ozet notu notice değil")
    try:
        sayim = json.loads(str(notlar[0].get("message")), object_pairs_hook=tekil_anahtarli)
    except ValueError as h:  # JSONDecodeError da ValueError'dır
        raise KapiHatasi(f"sayim-ozet iletisi tekil anahtarlı JSON değil: {guvenli(h)}") from None
    if not isinstance(sayim, dict) or not all(
        isinstance(k, str) and isinstance(v, int) and not isinstance(v, bool) and v >= 0 for k, v in sayim.items()
    ):
        raise KapiHatasi("sayim-ozet iletisi {ortam: geçen} biçiminde değil")
    return sayim


def dinamik_taban(api: Api, ana: str, main_sayim: dict, pr_sayim: dict, s: Sonuc,
                  gerekli_ortamlar: set[str] | None = None) -> None:
    """GP-04b (issue #276) madde 6, denetçi 7372425661 yön (c). Her ortam için
    etkin taban = max(main'deki taban.json, main ucunun doğrulanmış yeşil push
    koşusundaki sayım). PR'ın aynı ortam sayımı bunun altındaysa yeşil yok
    (`sayim-dustu`). taban.json'un main sayımının gerisinde kalması artık
    kırmızı değil, bilgidir (`taban-geride`): etkin taban zaten sayımı izler;
    #230 gibi test ekleyen bir birleşme öteki PR'ları kırmızı yapmaz.
    Sayımı düşen PR için otomatik istisna yoktur. Issue #367: `gerekli_ortamlar`
    verilmişse PR sayımı yalnız o ortamlarda zorunludur; gerekli olmayan ortam
    PR sayımında varsa yine tabanla karşılaştırılır. main sayımı her ortamda
    zorunlu kalır."""
    taban = taban_oku(api, ana)
    if taban is None:
        raise KapiHatasi("main'deki taban.json okunamadı")
    ortamlar = {o: d for o, d in taban.items() if isinstance(d, dict) and "gecen_en_az" in d}
    if not ortamlar:
        raise KapiHatasi("main'deki taban.json'da ortam yok")
    etkin: dict[str, int] = {}
    for ortam, deger in ortamlar.items():
        alt = deger["gecen_en_az"]
        if not isinstance(alt, int) or isinstance(alt, bool):
            raise KapiHatasi(f"taban.json {guvenli(ortam)} tamsayı değil")
        ana_sayi, pr_sayi = main_sayim.get(ortam), pr_sayim.get(ortam)
        if ana_sayi is None:
            s.kirmizi("taban-sayim-yok", f"kapalı-hata: main sayımında {guvenli(ortam)} yok")
            continue
        if pr_sayi is None:
            if gerekli_ortamlar is None or ortam in gerekli_ortamlar:
                s.kirmizi("pr-sayim-yok", f"kapalı-hata: PR sayımında {guvenli(ortam)} yok")
            continue
        etkin[guvenli(ortam)] = max(alt, ana_sayi)
        if ana_sayi > alt:
            s.bilgi("taban-geride", f"taban.json {guvenli(ortam)} {alt}, main'in güvenilir sayımı {ana_sayi}: etkin taban {ana_sayi}")
        if pr_sayi < max(alt, ana_sayi):
            s.kirmizi(
                "sayim-dustu",
                f"{guvenli(ortam)}: PR'ın geçen test sayısı {pr_sayi} < etkin taban {max(alt, ana_sayi)} "
                f"(taban.json {alt}, main {ana_sayi})",
            )
    s.baglam["etkin_taban"] = etkin


def kurucu_onayi(incelemeler: list, kurucu: str, head: str) -> bool:
    son = None
    for i in incelemeler:
        if isinstance(i, dict) and giris(i, "user", "login") == kurucu and i.get("state") in (
            "APPROVED",
            "CHANGES_REQUESTED",
            "DISMISSED",
        ):
            son = i
    return bool(son) and son.get("state") == "APPROVED" and son.get("commit_id") == head


# --------------------------------------------------------------------------
# Nöbet
# --------------------------------------------------------------------------


def nobet(api: Api, ayar: dict) -> dict:
    sonuc = {"dur1_istenir": False, "nedenler": [], "bilgiler": []}

    def dur(kod: str, metin: str) -> None:
        sonuc["dur1_istenir"] = True
        sonuc["nedenler"].append({"kod": kod, "metin": metin})

    kurucu = ayar["kurucu"].casefold()
    try:
        ana = sha_al(api.al(f"git/ref/heads/{ayar['ana_dal']}"), "object", "sha")
        sonuc["ana_sha"] = ana
        prler = [
            p
            for p in (api.al(f"commits/{ana}/pulls") or [])
            if isinstance(p, dict) and p.get("merged_at") and p.get("merge_commit_sha") == ana
        ]
        if len(prler) != 1:
            dur("kapisiz-birlesme", "main ucu bir PR birleşmesi değil (doğrudan itme?)")
        else:
            uygulama = ayar.get("kapi_uygulama_kimligi")
            if not isinstance(uygulama, int):
                dur("uygulama-tanimsiz", "kapalı-hata: Kapı Uygulaması kimliği tanımsız; birleşmenin kapı onayı doğrulanamaz")
            else:
                phead = sha_al(prler[0], "head", "sha")
                denetimler = api.sayfali(f"commits/{phead}/check-runs", anahtar="check_runs", check_name="kapi")
                if not any(
                    isinstance(c, dict)
                    and c.get("name") == "kapi"
                    and c.get("head_sha") == phead
                    and c.get("conclusion") == "success"
                    and (c.get("app") or {}).get("id") == uygulama
                    for c in denetimler
                ):
                    dur("kapisiz-birlesme", f"PR #{prler[0].get('number')} Kapı Uygulaması'nın yeşil kapi denetimi olmadan birleşti")
    except KapiHatasi as h:
        dur("kapali-hata", f"kapalı-hata: {h}")

    kontrol = ayar.get("kontrol_issue")
    if not isinstance(kontrol, int):
        sonuc["bilgiler"].append({"kod": "kontrol-tanimsiz", "metin": "Kontrol issue'su tanımsız; DUR okunmadı"})
    else:
        try:
            etkin = etiket_etkin(api.sayfali(f"issues/{kontrol}/timeline"), ayar["etiketler"]["dur"], kurucu)
            sonuc["dur1_yururlukte"] = etkin
        except KapiHatasi as h:
            sonuc["bilgiler"].append({"kod": "dur-okunamadi", "metin": f"DUR okunamadı: {h}"})
    return sonuc


# --------------------------------------------------------------------------
# Yol haritası denetimi (ağaçla karşılaştırma)
# --------------------------------------------------------------------------


def yollar_denetimi(harita: Harita, dosyalar: list[str]) -> dict:
    eslesme = {(k, d): [f for f in dosyalar if r.fullmatch(f)] for k in SINIFLAR for d, r in harita.derli[k]}
    bos = [f"{k} {d}" for (k, d), f in eslesme.items() if not f]
    cakisan = []
    for (k, d), f in eslesme.items():
        diger = sorted(
            {f"{k2} {d2}" for (k2, d2), f2 in eslesme.items() if k2 != k and set(f) & set(f2)}
        )
        if diger:
            cakisan.append({"desen": f"{k} {d}", "oteki_sinif": diger})
    erisilemez = []
    for (k, d), f in eslesme.items():
        if f and all(harita.sinif(x) != k for x in f):
            erisilemez.append(f"{k} {d}")
    siniflar = {s: 0 for s in (*SINIFLAR,)}
    listelenmeyen = 0
    for f in dosyalar:
        siniflar[harita.sinif(f)] += 1
        if not any(harita.uyar(k, f) for k in SINIFLAR):
            listelenmeyen += 1
    return {
        "dosya": len(dosyalar),
        "sinif_dagilimi": siniflar,
        "listelenmeyen_dosya": listelenmeyen,
        "hicbir_dosyaya_uymayan": bos,
        "iki_sinifa_dusen": cakisan,
        "erisilemeyen": erisilemez,
    }


# --------------------------------------------------------------------------
# Ön kontrol: main push koşusunda ağır işlerin atlanması (issue #313)
# --------------------------------------------------------------------------


def _git(kok: pathlib.Path | None, *arg: str) -> str:
    return subprocess.run(["git", *arg], cwd=kok, check=True, capture_output=True).stdout.decode("utf-8")


def on_kontrol(harita: Harita, olay: object, deneme: object, kok: pathlib.Path | None = None) -> tuple[bool, str]:
    """Atlama kararı ve nedeni. Bu yalnız eniyilemedir: yetki main'deki
    kapi.py'nin aynı ağaç kanıtındadır (ayni_agac). Koşulların hepsi tutmalı:
    olay push, deneme 1, HEAD tam iki ebeveynli, tree(HEAD) == tree(HEAD^2),
    HEAD^1..HEAD farkında (yeniden adlandırma iki ad) her yol `esdeger`'e
    uyar, hiçbiri .github/ altında ya da R3 değil. Aksi her durum False."""
    if olay != "push":
        return False, "olay push değil"
    if deneme != "1":
        return False, "deneme 1 değil"
    try:
        ebeveyn = _git(kok, "rev-list", "--parents", "-n", "1", "HEAD").split()
        if len(ebeveyn) != 3 or not all(SHA.fullmatch(x) for x in ebeveyn):
            return False, f"HEAD tam iki ebeveynli değil ({len(ebeveyn) - 1})"
        agac = _git(kok, "rev-parse", "HEAD^{tree}").strip()
        agac2 = _git(kok, "rev-parse", "HEAD^2^{tree}").strip()
        if not SHA.fullmatch(agac) or agac != agac2:
            return False, "tree(HEAD) != tree(HEAD^2)"
        fark = _git(kok, "diff", "--no-renames", "--name-only", "-z", "HEAD^1", "HEAD")
    except (OSError, subprocess.CalledProcessError, UnicodeDecodeError) as h:
        return False, f"git hatası: {guvenli(h)}"
    yollar = [y for y in fark.split("\0") if y]
    if not yollar:
        return False, "fark boş"
    for y in yollar:
        if y.startswith(".github/"):
            return False, f"farkta .github yolu: {guvenli(y)}"
        if harita.uyar("R3", y):
            return False, f"farkta R3 yolu: {guvenli(y)}"
        if not harita.uyar("esdeger", y):
            return False, f"farkta eşdeğerlik listesi dışı yol: {guvenli(y)}"
    return True, f"{len(yollar)} yol eşdeğerlik listesinde"


def etki_ciktisi(harita: Harita, ayar: dict, olay: object, kok: pathlib.Path | None = None,
                 deneme: object = None) -> tuple[dict[str, bool], str]:
    """ci.yml ön işinin grup kararı (issue #367): {grup: koşsun mu}. Yalnız
    eniyilemedir; yetki `gerekli_hesapla`'yı (PR) ve `main_gruplari`'nı
    (main) API verisiyle koşturan main'deki hükümdedir. pull_request olayında
    HEAD (birleşim ref'i) tam iki ebeveynliyken daralır. push olayında yalnız
    `etki_main` tam true, deneme 1, HEAD iki ebeveynli, commit günü (UTC)
    birinci ebeveyninkiyle aynı ve fark sınırın altındayken daralır; yeniden
    koşu (deneme 2+) her zaman tamdır. Fark HEAD^1..HEAD'dir. Aksi her durum
    tam matris."""
    etki = etki_coz(ayar)
    if etki is None:
        return {}, "etki matrisi kapalı"
    hepsi = {k: True for k in etki}
    if olay == "push":
        if ayar.get("etki_main") is not True:
            return hepsi, "main daraltması kapalı"
        if deneme != "1":
            return hepsi, "deneme 1 değil"
    elif olay != "pull_request":
        return hepsi, "olay pull_request ya da push değil"
    ebeveyn = _git(kok, "rev-list", "--parents", "-n", "1", "HEAD").split()
    if len(ebeveyn) != 3 or not all(SHA.fullmatch(x) for x in ebeveyn):
        return hepsi, "HEAD tam iki ebeveynli değil"
    yollar = [y for y in _git(kok, "diff", "--no-renames", "--name-only", "-z", "HEAD^1", "HEAD").split("\0") if y]
    if olay == "push":
        gun = [dt.datetime.fromtimestamp(int(_git(kok, "show", "-s", "--format=%ct", x)), dt.timezone.utc).date()
               for x in ("HEAD", "HEAD^1")]
        if gun[0] != gun[1]:
            return hepsi, "günün ilk birleşmesi"
        if len(yollar) >= FARK_SINIRI:
            return hepsi, "fark sınırın üstünde"
    gruplar, neden = etki_gruplari(harita, etki, yollar)
    if gruplar is None:
        return hepsi, neden
    return {k: k in gruplar for k in etki}, neden


# --------------------------------------------------------------------------
# Komut satırı
# --------------------------------------------------------------------------


def ozet_yaz(satirlar: list[str]) -> None:
    hedef = os.environ.get("GITHUB_STEP_SUMMARY")
    if hedef:
        with open(hedef, "a", encoding="utf-8") as f:
            f.write("\n".join(satirlar) + "\n")


def hukum_ozeti(h: dict) -> list[str]:
    s = [f"## kapi: PR #{h['pr']}", "", "| Alan | Değer |", "|---|---|"]
    s.append(f"| Hüküm | **{h['hukum']}** |")
    s.append(f"| Sınıf | {h['sinif']} |")
    for k, v in h["baglam"].items():
        s.append(f"| {guvenli(k)} | {guvenli(json.dumps(v, ensure_ascii=False), 400)} |")
    s += ["", "### Kırmızı nedenleri", ""]
    s += [f"- {n['kod']}: {guvenli(n['metin'], 400)}" for n in h["nedenler"]] or ["- yok"]
    s += ["", "### Sınıfı belirleyenler", ""]
    s += [f"- {n['sinif']} {n['kod']}: {guvenli(n['metin'], 400)}" for n in h["sinif_nedenleri"]][:200]
    s += ["", "### Bilgi", ""]
    s += [f"- {n['kod']}: {guvenli(n['metin'], 2000)}" for n in h["bilgiler"]] or ["- yok"]
    return s


# Yeşil yazmadan önce yeniden okunan hükmün dosyadakiyle aynı olması gereken alanlar.
YENIDEN_DOGRULANAN = (
    "head_sha",
    "ana_sha",
    "birlesim_sha",
    "birlesim_ebeveynleri",
    "birlesim_agaci",
    "kosu_kimligi",
    "kosu_denemesi",
    "kosu_checkout_sha",
)


def denetim_govdesi(api: Api, depo: str, hk: object, harita: Harita, ayar: dict) -> dict | None:
    """Düzeltme turu 1, madde 2. Yazmadan hemen önce hüküm yeniden hesaplanır
    (HEAD, main, birleşim, onay, DUR, PR durumu). Dosyadaki hüküm yeşil değilse,
    yeniden hesaplanan yeşil değilse ya da bağlam alanlarından biri eksik ya da
    farklıysa yeşil yazılmaz. Denetim dosyadaki HEAD'e yazılır."""
    if not isinstance(hk, dict) or not isinstance(hk.get("baglam"), dict):
        return None
    head = hk["baglam"].get("head_sha")
    pr_no = hk.get("pr")
    if not isinstance(head, str) or not SHA.match(head) or not isinstance(pr_no, int):
        return None
    taze = karar(api, depo, pr_no, harita, ayar)
    farklar = []
    if hk.get("hukum") != "yesil":
        farklar.append("dosyadaki hüküm yeşil değil")
    if taze["hukum"] != "yesil":
        farklar.append("yeniden hesaplanan hüküm yeşil değil")
    for alan in YENIDEN_DOGRULANAN:
        if hk["baglam"].get(alan) is None or hk["baglam"].get(alan) != taze["baglam"].get(alan):
            farklar.append(f"{alan} eksik ya da hükümden sonra değişti")
    sonuc = dict(taze)
    if farklar:
        sonuc["hukum"] = "kirmizi"
        sonuc["nedenler"] = list(taze["nedenler"]) + [{"kod": "yeniden-dogrulama", "metin": f} for f in farklar]
    metin = "\n".join(hukum_ozeti(sonuc))[:60000]
    return {
        "name": "kapi",
        "head_sha": head,
        "status": "completed",
        "conclusion": "failure" if farklar else "success",
        "output": {"title": f"{sonuc['hukum']} ({sonuc['sinif']})", "summary": metin},
    }


def pr_listesi(arg: str | None) -> list[int]:
    if arg is not None:
        ham = [arg]
    else:
        ham = []
        liste = os.environ.get("PR_LISTESI", "").strip()
        if liste and liste != "null":
            try:
                ham = [str(x) for x in json.loads(liste)]
            except json.JSONDecodeError:
                raise KapiHatasi("PR_LISTESI okunamadı") from None
        girdi = os.environ.get("PR_GIRDI", "").strip()
        if girdi:
            ham.append(girdi)
    sonuc = []
    for x in ham:
        if not re.fullmatch(r"[1-9][0-9]{0,6}", x):
            raise KapiHatasi("PR numarası geçersiz")
        sonuc.append(int(x))
    return sorted(set(sonuc))


def api_olustur(belirtec_degiskeni: str = "GH_TOKEN") -> tuple[GitHubApi, str]:
    depo = os.environ.get("GITHUB_REPOSITORY", "")
    return GitHubApi(depo, os.environ.get(belirtec_degiskeni, "")), depo


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(prog="kapi.py")
    alt = ap.add_subparsers(dest="komut", required=True)
    h = alt.add_parser("hukum")
    h.add_argument("--pr")
    h.add_argument("--cikti")
    alt.add_parser("nobet")
    alt.add_parser("yollar-denetimi")
    alt.add_parser("on-kontrol")
    alt.add_parser("etki")
    d = alt.add_parser("denetim-yaz")
    d.add_argument("--sonuc", required=True)
    a = ap.parse_args(argv)

    if a.komut == "yollar-denetimi":
        harita = Harita.dosyadan()
        cikti = subprocess.run(["git", "ls-files", "-z"], check=True, capture_output=True).stdout
        dosyalar = [x for x in cikti.decode("utf-8").split("\0") if x]
        rapor = yollar_denetimi(harita, dosyalar)
        print(json.dumps(rapor, ensure_ascii=True, indent=2).replace("::", ": :"))
        ozet_yaz(["## Yol haritası denetimi", "", "```json", json.dumps(rapor, ensure_ascii=False, indent=2), "```"])
        return 0

    if a.komut == "on-kontrol":
        # Çıktı yalnız tek satırdır; her hata atla=false (tam matris).
        # Atlama yalnız ayar.json `on_kontrol_atlama` tam `true` iken açıktır
        # (issue #340); yokluğu ve başka her değer kapalıdır.
        try:
            if ayar_oku().get("on_kontrol_atlama") is not True:
                atla, neden = False, "atlama ayarı kapalı (on_kontrol_atlama)"
            else:
                atla, neden = on_kontrol(Harita.dosyadan(), os.environ.get("OLAY"), os.environ.get("KOSU_DENEME"))
        except Exception as h:  # noqa: BLE001 - kapalı-hata: tam matris
            atla, neden = False, f"kapalı-hata: {guvenli(h)}"
        print(f"atla={'true' if atla else 'false'}")
        print(f"on-kontrol: {neden}", file=sys.stderr)
        ozet_yaz(["## on-kontrol", "", f"atla: **{'true' if atla else 'false'}** ({guvenli(neden)})"])
        return 0

    if a.komut == "etki":
        # Grup başına tek satır (`kopru=true`); her hata tam matristir.
        gruplar = ("kopru", "mobil")
        try:
            karar_, neden = etki_ciktisi(Harita.dosyadan(), ayar_oku(), os.environ.get("OLAY"),
                                         deneme=os.environ.get("KOSU_DENEME"))
        except Exception as h:  # noqa: BLE001 - kapalı-hata: tam matris
            karar_, neden = {}, f"kapalı-hata: {guvenli(h)}"
        for g in gruplar:
            print(f"{g}={'false' if karar_.get(g) is False else 'true'}")
        print(f"etki: {neden}", file=sys.stderr)
        ozet_yaz(["## etki", "", *[f"- {g}: **{'atlanır' if karar_.get(g) is False else 'koşar'}**" for g in gruplar],
                  "", guvenli(neden)])
        return 0

    ayar = ayar_oku()
    if a.komut == "nobet":
        api, _ = api_olustur()
        sonuc = nobet(api, ayar)
        print(f"DUR-1 istenir: {'evet' if sonuc['dur1_istenir'] else 'hayır'}")
        for n in sonuc["nedenler"] + sonuc["bilgiler"]:
            print(f"- {n['kod']}: {guvenli(n['metin'])}")
        ozet_yaz(
            ["## nobet", "", f"DUR-1 istenir: **{'evet' if sonuc['dur1_istenir'] else 'hayır'}** (bu dilimde yalnız yazılır, etiket konmaz)", ""]
            + [f"- {n['kod']}: {guvenli(n['metin'])}" for n in sonuc["nedenler"] + sonuc["bilgiler"]]
        )
        return 0

    if a.komut == "hukum":
        harita = Harita.dosyadan()
        api, depo = api_olustur()
        try:
            prler = pr_listesi(a.pr)
        except KapiHatasi as hata:
            print(f"kapalı-hata: {hata}")
            ozet_yaz(["## kapi", "", f"kapalı-hata: {guvenli(hata)}"])
            return 1
        if not prler:
            print("Hüküm verilecek PR yok (çatal PR'ı ya da PR'sız koşu).")
            ozet_yaz(["## kapi", "", "Hüküm verilecek PR yok."])
            # GP-05b (issue #280): PR'sız koşuda denetim-yaz boş listeyi okur
            # ve hiçbir şey yazmaz; dosyanın yokluğu kapalı-hata kalır.
            if a.cikti:
                pathlib.Path(a.cikti).write_text("[]", encoding="utf-8")
            return 0
        hukumler = [karar(api, depo, n, harita, ayar) for n in prler]
        for hk in hukumler:
            print(f"PR #{hk['pr']}: {hk['hukum']} ({hk['sinif']})")
            for n in hk["nedenler"]:
                print(f"  - {n['kod']}: {guvenli(n['metin'])}")
            ozet_yaz(hukum_ozeti(hk))
        if a.cikti:
            pathlib.Path(a.cikti).write_text(json.dumps(hukumler, ensure_ascii=False, indent=2), encoding="utf-8")
        return 0

    if a.komut == "denetim-yaz":
        # GP-05b (issue #280): dosya yok, okunamıyor ya da biçimi bozuksa
        # kapalı-hata (0 değil); boş liste "yazılacak denetim yok"tur.
        try:
            hukumler = json.loads(pathlib.Path(a.sonuc).read_text(encoding="utf-8"))
        except (OSError, ValueError) as hata:
            print(f"kapalı-hata: hüküm dosyası okunamadı: {guvenli(hata)}")
            ozet_yaz(["## kapi", "", "kapalı-hata: hüküm dosyası okunamadı; denetim yazılmadı."])
            return 1
        if not isinstance(hukumler, list) or not all(isinstance(hk, dict) for hk in hukumler):
            print("kapalı-hata: hüküm dosyasının biçimi bozuk (nesne listesi değil)")
            ozet_yaz(["## kapi", "", "kapalı-hata: hüküm dosyasının biçimi bozuk; denetim yazılmadı."])
            return 1
        if not hukumler:
            print("Yazılacak denetim yok (hüküm verilecek PR yoktu).")
            ozet_yaz(["## kapi", "", "Yazılacak denetim yok."])
            return 0
        harita = Harita.dosyadan()
        okuma, depo = api_olustur()
        yazma, _ = api_olustur("KAPI_BELIRTECI")
        for hk in hukumler:
            govde = denetim_govdesi(okuma, depo, hk, harita, ayar)
            if govde is None:
                print(f"PR #{guvenli(hk.get('pr'))}: HEAD yok, denetim yazılmadı")
                continue
            yazma.post("check-runs", govde)
            print(f"PR #{guvenli(hk.get('pr'))}: kapi denetimi yazıldı ({govde['conclusion']})")
        return 0
    return 2


if __name__ == "__main__":
    sys.exit(main())
