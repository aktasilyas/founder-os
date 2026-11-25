# Sıradaki rol ve şablon dosyaları (K5)

Bu klasördeki dosyalar K5'in yeni zinciri içindir; mimar yazdı. Çalışan köprü `bridge/roles/` ve `bridge/templates/` altındaki eski dosyaları okumayı sürdürür, böylece K5 yazılırken eski akış bozulmaz.

K5 planının Görev 5'i bu dosyaları içeriklerine dokunmadan yerlerine taşır (`git mv`) ve bu klasörü siler:

| Buradaki dosya | Yeri |
|---|---|
| `roles/sef.md` | `bridge/roles/sef.md` |
| `roles/gelistirici.md` | `bridge/roles/gelistirici.md` |
| `roles/inceleyici.md` | `bridge/roles/inceleyici.md` |
| `templates/proje/AGENTS.md` | `bridge/templates/proje/AGENTS.md` |

Yeni roller (`mimar-plan.md`, `mimar-gorev.md`) doğrudan `bridge/roles/` altındadır; eski akış onları okumaz.
