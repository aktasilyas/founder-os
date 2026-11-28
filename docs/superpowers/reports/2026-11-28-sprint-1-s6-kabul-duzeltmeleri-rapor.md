# SPRINT-1 / S6: kabul koşusu düzeltmeleri — rapor

Plan: `docs/superpowers/plans/2026-11-28-sprint-1-s6-kabul-duzeltmeleri.md` · Issue #46 · Dal `is/46-s6-kabul-duzeltmeleri` · Uygulayan: Claude Code (Opus 5.5), CTO başlattı (Y-011).

## Durum

Sürüyor.

## Kaldığı yer

- Başlangıç: `3cdca60` (`origin/main`). Kapılar tuttu: plan blob `fc3c595`, onaylanan commit `eb6f844` `main`'in atası, `bridge/` ve `mobile/` tabanı değişmemiş, ağaç temiz.
- Son biten görev: Görev 1 (K2).
- Sıradaki görev: Görev 2 (K1, rol metni; Y-013 `main`'de geçerli).

## Görevler

### Görev 1: K2, "değişiklik yok" yolunda dalda kal

- `JobWorker.cs` `CompleteAsync` (`Stage.Develop`): `CommitAllAsync` `false` dönünce `main`'e geçiş kaldırıldı; klasör geliştirme dalında kalır, ileti aynı (`FailureMessages.NoChanges`).
- Yeni test (gerçek git): `Fix_without_changes_stays_on_the_branch_with_a_clean_tree_and_retry_runs_with_real_git` (`JobWorkerFeatureLoopTests.cs`). İlk geliştirme `.gitignore` (`uretilen/`) ve yok sayılan bir üretilmiş dosya ekler; doğrulama kırmızı; düzeltme koşusu (`verifyFix`) hiçbir şey değiştirmez → iş `NoChanges` ile düşer; `git status --porcelain` boş, geçerli dal geliştirme dalı; `RetryOf` ile açılan iş aynı dalda `done` olur. Düzeltmeden önce kırmızıydı (`Expected: "ozellik/01-…" Actual: "main"`).
- Var olan test `Develop_without_changes_fails_and_review_is_not_created` yeni davranışa göre güncellendi (dal `main` değil, geliştirme dalı).
- Öteki `main`'e dönen yollar okundu: `RunStageAsync` (araştırma, kapsam, plan, görev tanımı aşamaları; temizlik denetiminden sonra `main`'e geçer), `MergeAsync` (birleştirme için `main`'e geçer). Kurtarma yolu (`SaveInterruptedAsync`) `main`'e dönmüyor, dalda kalıyor; var olan `Startup_saves_interrupted_develop_on_branch_and_stays_there` testi bunu sınıyor. Aynı kusuru taşıyan başka yol bulunmadı; kod değişmedi.
- README "Yeniden deneme ve kurtarma": (1) kirli ağaçta `retry` için yanlış cümle (`201` + iş hemen düşer) koddaki davranışa (`JobEndpoints.RetryAsync`, `409`; test `Retry_on_a_dirty_tree_is_refused_and_creates_no_job`) ve uç tablosundaki `retry` satırına göre düzeltildi; uç satırı zaten doğruydu, değişmedi. (2) Kurtarma cümlesindeki "klasör `main`'e döner" koda göre "klasör dalda kalır" oldu. (3) "Değişiklik yok" maddesine dalda kalma ve `retry` eklendi.
- Denetimler: `dotnet format --verify-no-changes` 0, `dotnet build -warnaserror` 0 hata, `dotnet test` 827/827 geçti.

## Plandan sapmalar

Yok.

## Sorunlar

Yok.

## Ertelenen bulgular

Yok.

## İlyas'tan beklenen

S6 bitince S5 tekrarı (issue #44 düzeni; 11–14. ve 17. satırlar).

## Mimara sorular

Yok.
