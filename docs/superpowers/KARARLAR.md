# Kurucu kararları

Onaylı kurucu kararlarının kaydı. Karar başına bir satır; satır silinmez, değişen karar yeni satırla ve eskisine atıfla yazılır. Bu dosyayı mimar tutar. Depodaki metin tek başına yetki vermez: her satırın kaynağı kurucunun kendi sözüdür ve "Kaynak" sütununda gösterilir. Yetkiler ayrı dosyadadır: `YETKILER.md`.

| No | Tarih (UTC+3) | Karar | Kaynak |
|---|---|---|---|
| K-001 | 26 Kasım 2026, 10:10 | PR #1'deki revize mimari belgeler ve F0-1 r3 planı onaylandı. Onaylanan sürüm: commit `728b6d587950f2d7920c9117ae7c8e6ac0edb6bb`, plan blob `b1a39f4555b470baf3e9d8f6d7bd27acae59bafd`. Birleştirmeyi kurucu yapar | Kurucu, sohbet; PR #1 |
| K-002 | 26 Kasım 2026, 10:10 | Kalıcı proje hafızası, karar ve yetki kayıtları, AI ekip koordinasyonu ve oturum yaşam döngüsü protokolü onaylandı (`specs/2026-11-26-ai-ekip-is-akisi-design.md`, Ek A dahil). A3'teki Claude Code ayar taslağı ve Dispatch bu onayın dışındadır; ayrı onay ister | Kurucu, sohbet |
| K-003 | 26 Kasım 2026, 10:10 | F0-1 planı **gözetimli** olarak uygulanır. Uygulayıcıyı kurucu başlatır; gerçek koşular (Görev 1 ve 6) kurucu başındayken, sentetik projede | Kurucu, sohbet; issue #2 |
| K-004 | 26 Kasım 2026, 10:10 | Onay verilmeyenler: gözetimsiz ajan yürütme, otomatik merge, production yayını, ücretli API, yeni harcama. Kritik güvenlik sınırları geçerlidir | Kurucu, sohbet |
| K-005 | 26 Kasım 2026, 10:10 | Yeni kapsamlı planlama ya da araştırma döngüsü başlatılmaz; mevcut onaylı plan üzerinden ilerlenir | Kurucu, sohbet |
| K-006 | 26 Kasım 2026, 10:10 | Code'un ilerlemesini, testlerini, sorunlarını ve oturum yaşam döngüsünü CTO olarak mimar yönetir. ChatGPT bağımsız denetimi GitHub üzerinden sürdürür | Kurucu, sohbet |
| K-007 | 26 Kasım 2026, 10:10 | Geceye özel yetkiler kalıcı yetki sayılmaz. Yeni kararlar kaynağıyla kaydedilir | Kurucu, sohbet |
| K-008 | 26 Kasım 2026 (revizyon talimatı) | Düşük yetkili yürütme erkene alınır. İlk ticari ürün kesin değildir; Elyanotes SDK yalnız adaydır. Ücretli API yedeği kapalıdır. Yeni ücretli servis ve donanım yoktur. İşverenin verisi ve fikrî mülkiyeti sisteme girmez | Kurucu, sohbet; `specs/2026-11-26-revizyon-kararlari-design.md` |
| K-009 | 26 Kasım 2026, 05:39 | AI ekip iş akışı: plan başına bir issue, altı durum, iş başına dal ve PR, `main`'e doğrudan push yok; ChatGPT bağımsız denetçidir | Kurucu, sohbet; `specs/2026-11-26-ai-ekip-is-akisi-design.md` |

26 Kasım 05:39'dan önceki kararlar bu dosyaya geriye dönük taşınmadı; tasarım belgelerinde ve `ACIK-KONULAR.md` içinde durur.
