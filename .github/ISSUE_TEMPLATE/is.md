---
name: İş (plan ya da dilim)
about: Bir plan ya da dilim için dizin, tartışma ve karar kaydı
title: "[KIMLIK] Başlık"
labels: ["durum:taslak"]
---

**[Mimar]** Görev içeriği plan dosyasındadır; bu issue dizin, tartışma ve karar kaydıdır.

## Kimlik

| | |
|---|---|
| Kimlik | |
| Sorumlu rol | |
| Öncelik | |
| Risk sınıfı | `risk:dusuk` / `risk:orta` / `risk:yuksek` / `risk:guvenlik` |
| Bağımlılıklar | |
| Dal | `is/<no>-<ad>` |
| Rapor | `docs/superpowers/reports/<plan-dosya-adı>-rapor.md` |

## Onay bağı

Onaydan önce boş kalabilir. Biri depodakiyle tutmuyorsa onay geçersizdir.

| | |
|---|---|
| Plan | |
| Plan blob SHA | |
| Onaylanan commit | |
| Taban SHA (kod) | |
| Kapsam | |
| Onay | kim, nerede, ne zaman; `KARARLAR.md` satırı |

## Kabul kriterleri

-

## İnceleme geçmişi

| Tur | Kim | Bağlantı | İncelenen commit |
|---|---|---|---|

<!--
Kurallar (docs/superpowers/specs/2026-11-26-ai-ekip-is-akisi-design.md):
- Her yorum rol satırıyla başlar: [Mimar], [Denetçi · ChatGPT], [Uygulayan].
- İnceleme sonucu: ACCEPT, PARTIAL_ACCEPT, CHALLENGE, COUNTER_PROPOSAL, NEEDS_EVIDENCE, ESCALATE. En çok iki tur.
- risk:guvenlik etiketi ve inceleme zorunluluğu ajan tarafından kaldırılamaz.
- Uygulayıcıyı kurucu başlatır, PR'ı kurucu birleştirir.
- Sır, adres, kullanıcı klasörü yolu yazılmaz.
-->
