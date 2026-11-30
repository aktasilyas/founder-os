# AKIŞ-1: olay akışına kaldığı yerden bağlanma

**Kapsam ve yetki.** `risk:dusuk`, Y-027. Yalnız `bridge/tests/FounderOs.Bridge.Tests/Application/EventHubTests.cs` ve `docs/superpowers/reports/2026-12-01-akis-1-kursorden-yeniden-baglanma-rapor.md`. Uygulayan, kurucunun başlatacağı tek Codex Cloud görevi.

**Sonuç.** Mission Control'ün olay görünürlüğü için kopan aboneliğin aynı kalıcı kayıttan imleçle dönebildiğini ve iptalde abonelikten çıktığını sentetik testle kanıtla. Tek süreç içindeki yeni `EventHub` örneği, yeniden bağlantıyı temsil eder. Cihaz, SSE uç noktası ve süreç yeniden başlatma bu paketin kapsamı dışındadır.

## Kabul matrisi

Mevcut `TempDb`, `EventHub` ve depo ekleme yollarını kullan. İmleci ilk aboneliğin gerçekten tükettiği olaydan al. İlk abonelik kapandıktan sonra depoya olay yaz, yayın çağrısı yapma ve aynı geçici veritabanı ile yeni `EventHub` örneği üzerinden yeniden abone ol.

| Yol | Beklenen |
|---|---|
| İş aboneliği | `Seq` imlecindeki olay tekrar gelmez. Abonesiz yazılan iki olay `Seq` sırasıyla tam birer kez gelir |
| Proje aboneliği | Projenin iki işine yazılan olaylar `GlobalId` sırasıyla tam birer kez gelir. Araya diğer projenin olayı girer ve akışta görünmez. İmleçteki olay gelmez |
| İş ve proje iptali | Depo yeniden okuması bitip canlı okuma beklerken token iptali, bekleyen okumayı sonlandırır. İlgili örnekte abone sayısı sıfıra döner |

Testi zamanlamaya bağlama. Okumayı enumerator ve iptal belirteciyle eşleştir, yalnız testin takılmasını önlemek için son süre kullan. Mevcut sıcak replay ve proje ayrımı testlerini koru. Üretim ve ortak sözleşme dosyaları değişmez. Matris kodla çelişirse sapmayı raporla ve dur.

## Teslim

`bridge/` içinde `dotnet restore --locked-mode`, `dotnet build -warnaserror --no-restore`, `dotnet format --verify-no-changes --no-restore`, `dotnet test FounderOs.Bridge.sln --no-build --no-restore`. Önce `EventHubTests` odaklı koşusu, sonra tam koşu. Rapor, SHA'ları, ortamı ve geçti/başarısız/atlandı sayılarını içerir. Bir düzeltme turu. Taslak teslim PR'ı, Claude CTO'nun ayrı kopyada aynı SHA doğrulaması ve Y-027 şart 6.

[EventHub](https://github.com/aktasilyas/founder-os/blob/a88aa5f6ded1d416cea927c26ba83b00bae04686/bridge/src/FounderOs.Bridge/Application/EventHub.cs) · [K-048, Mission Control görünürlüğü](https://github.com/aktasilyas/founder-os/blob/a88aa5f6ded1d416cea927c26ba83b00bae04686/docs/superpowers/specs/2026-11-30-iki-kuyruk-ve-autonomy-ready-design.md)

[Uygulama issue'su #178](https://github.com/aktasilyas/founder-os/issues/178)
