# Founder OS köprüsü

Windows bilgisayarda çalışan küçük bir .NET servisi. Bir fikir metni alır, kuyruğa koyar, `claude -p` ile araştırma koşusunu başlatır, olayları canlı akıtır (SSE), sonucu dosyaya yazar ve senin kararını bekler. Ajan kuralları: `AGENTS.md`. Tasarım: `../docs/superpowers/specs/2026-11-25-ajan-takimi-ilk-dilim-design.md`.

## Gerekenler

- .NET 8 çalışma zamanı ve bir .NET SDK (8 ya da 9).
- Claude Code CLI kurulu ve **abonelikle giriş yapılmış**: bir PowerShell penceresinde `claude auth login`, ardından `claude auth status` → `"loggedIn": true`. Köprü API anahtarı kullanmaz; çocuk süreçten `ANTHROPIC_*` değişkenleri çıkarılır.

## Ortam değişkenleri

| Değişken | Zorunlu | Varsayılan | Not |
|---|---|---|---|
| `Bridge__Token` | evet | — | En az 32 karakter. İstekler `Authorization: Bearer <değer>` taşır. Repoya ve günlüklere yazılmaz. |
| `Bridge__ProjectsRoot` | evet | — | Proje klasörlerinin kökü, ör. `C:\FounderOS\projeler`. Her iş `<kök>\<projectId>` içinde koşar. |
| `Bridge__DbPath` | hayır | `%LOCALAPPDATA%\FounderOS\bridge.db` | SQLite dosyası. |
| `Bridge__ClaudePath` | hayır | `claude` | PATH'te `claude.exe`, sonra `claude.cmd` aranır; npm sarmalayıcısıysa yanındaki `claude.exe` kullanılır. |
| `Bridge__Urls` | hayır | `http://127.0.0.1:5080` | Birden çok adres `;` ile. |
| `Bridge__RolesDir` | hayır | repo içindeki `bridge/roles` | `degismez-kurallar.md` ve `arastirmaci.md` buradan okunur. |

Belirteci bir kez üretip kullanıcı ortamına yazmak (değeri ekrana basmadan):

```powershell
$c='ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789'.ToCharArray(); $r=[Security.Cryptography.RandomNumberGenerator]::Create(); $b=New-Object byte[] 1; $s=''; while($s.Length -lt 48){$r.GetBytes($b); if($b[0] -lt 248){$s+=$c[$b[0]%62]}}; [Environment]::SetEnvironmentVariable('Bridge__Token',$s,'User')
```

```powershell
[Environment]::SetEnvironmentVariable('Bridge__ProjectsRoot','C:\FounderOS\projeler','User')
```

Yeni açılan pencereler bu değerleri görür. Ayarlar eksik ya da geçersizse servis açılmaz ve nedenini Türkçe yazar.

## Çalıştırma

`bridge/` içinde:

```powershell
dotnet run --project src/FounderOs.Bridge
```

Geliştirme komutları: `dotnet format --verify-no-changes`, `dotnet build -warnaserror`, `dotnet test`.

## curl ile kullanım

PowerShell'de belirteci bir değişkene al (`curl.exe` yaz; `curl` PowerShell'de başka bir komuttur):

```powershell
$T = [Environment]::GetEnvironmentVariable('Bridge__Token','User'); $B = 'http://127.0.0.1:5080/api/jobs'
```

Sağlık (belirteçsiz):

```powershell
curl.exe http://127.0.0.1:5080/api/health
```

İş gönder (gövdeyi UTF-8 dosyadan vermek Türkçe karakterleri korur):

```powershell
'{"projectId":"deneme","stage":"research","input":"Serbest çalışanlar için fatura ve tahsilat takibi yapan mobil uygulama"}' | Out-File -Encoding utf8 is.json; curl.exe -X POST $B -H "Authorization: Bearer $T" -H "Content-Type: application/json; charset=utf-8" --data-binary "@is.json"
```

Canlı akışı izle (`<id>` yukarıdaki yanıttaki `id`):

```powershell
curl.exe -N "$B/<id>/events" -H "Authorization: Bearer $T"
```

Kopan bağlantıyı kaldığı yerden sürdür (son görülen `id: n` değeriyle):

```powershell
curl.exe -N "$B/<id>/events" -H "Authorization: Bearer $T" -H "Last-Event-ID: 10"
```

İşi ve listeyi oku:

```powershell
curl.exe "$B/<id>" -H "Authorization: Bearer $T"
```

```powershell
curl.exe "$B`?projectId=deneme" -H "Authorization: Bearer $T"
```

Karar ver (ret için `note` zorunlu):

```powershell
curl.exe -X POST "$B/<id>/decision" -H "Authorization: Bearer $T" -H "Content-Type: application/json" -d '{\"approve\":true,\"note\":\"devam\"}'
```

İptal (`queued` ya da `running` iş):

```powershell
curl.exe -X POST "$B/<id>/cancel" -H "Authorization: Bearer $T"
```

## Uçlar

| Uç | Ne yapar |
|---|---|
| `GET /api/health` | belirteçsiz; `{"status":"ok"}` |
| `POST /api/jobs` | `{"projectId","stage":"research","input"}` → `201` + iş; hatalarda `400 {"error":"…"}` |
| `GET /api/jobs?projectId=` | iş listesi, yeni → eski |
| `GET /api/jobs/{id}` | iş (`result`, `error`, `decisionNote` dahil) |
| `GET /api/jobs/{id}/events` | SSE: `id: <seq>`, `event: <tür>`, `data: {"jobId","seq","ts","agent","type","text"}`; `Last-Event-ID`; 15 sn'de bir `: ping` |
| `POST /api/jobs/{id}/decision` | `{"approve":true|false,"note":"…"}`; iş `waitingGate` değilse `409` |
| `POST /api/jobs/{id}/cancel` | `queued`/`running` → `cancelled`; değilse `409` |

İş durumları: `queued` → `running` → `waitingGate` → `approved`/`rejected`; ayrıca `failed`, `cancelled`. Olay türleri: `status`, `message`, `tool`, `gate`, `result`, `error`. Ajan adları: `kopru` (köprü), `sef` (ana koşu), alt ajan adı (ör. `web-fetch`), `kullanici` (karar ve iptal).

Araştırma sonucu `<ProjectsRoot>\<projectId>\cikti\arastirma-<id>.md` dosyasına yazılır. Aynı anda tek koşu çalışır; bir koşu en çok 30 dakika sürer. Köprü koşu sırasında kapanırsa, yeniden açılışta o iş "Köprü yeniden başladı, koşu yarıda kaldı." hatasıyla `failed` olur ve sıradaki işler kuyruğa geri girer.

## Telefondan erişim (Tailscale)

1. Bilgisayara ve telefona Tailscale kur, ikisinde de aynı hesapla giriş yap.
2. Bilgisayarın Tailscale adresini öğren: `tailscale ip -4`.
3. Köprüyü o adreste de dinlet:

```powershell
[Environment]::SetEnvironmentVariable('Bridge__Urls','http://127.0.0.1:5080;http://<tailscale-ip>:5080','User')
```

4. Köprüyü yeni bir pencerede yeniden başlat. Windows Güvenlik Duvarı izin sorarsa yalnız **Özel** ağa izin ver.
5. Telefon tarayıcısından `http://<tailscale-ip>:5080/api/health` aç; `{"status":"ok"}` görmelisin.
