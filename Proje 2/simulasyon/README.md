# MECE 401 – Laboratuvar Projesi 2: Rastgele Al-Yerleştir Simülasyonu

Düz MATLAB ile yazılmıştır, ek toolbox gerektirmez.

## Çalıştırma

MATLAB'da bu klasörü açın (R2026b ile denendi):

```matlab
main          % rastgele başlangıç
main(6)       % aynı tohum = aynı başlangıç ve aynı hareketler
```

| Kontrol | Görevi |
|---|---|
| **START** | Programı başlatır. STOP'tan sonra aynı sahneden devam eder. |
| **STOP** (veya S / Esc) | O anki işlemi bitirir, sonra programı durdurur. |
| **NEW SCENE** | Yeni rastgele başlangıç kurar. |
| **Machine speed** | 0.25x – 5x. Robot hareket ederken de değiştirilebilir. |

Demo için: `main(6)` kule 5'e ulaşarak (12 işlem), `main(8)` Sektör B 7 parçayla (10 işlem),
`main(19)` Sektör A 6 parçayla (17 işlem) biter.

Başlangıcı elle vermek için `config.m` içinde `initialA` ve `initialB` doldurulur.
Testler: `cd tests`, ardından `run_tests`.

## Program akışı

1. Sahne kurulur. Robot programı bu bilgiyi doğrudan almaz.
2. İki sanal kamera görüntü üretir. Üst kamera paleti, yan kamera kuleleri görür.
3. Görüntü işleme dolu yuvaları ve kule yüksekliklerini bulur.
4. Bitiş koşulları, ardından STOP isteği kontrol edilir.
5. `randomInt(n)` ile işlem (1/2), yuva ve kule seçilir.
6. Robot parçayı taşır, durum güncellenir ve 4. adıma dönülür.

## Proje maddesi → kod

| Madde | Dosya |
|---|---|
| İşlem 1 / İşlem 2 ve alt seçimlerin rastgeleliği | `src/selectMove.m` |
| 1…n rastgele tam sayı üreteci | `src/randomInt.m` |
| Bitiş koşulları (B = 7, kule = 5, A = 6) | `src/checkTermination.m` |
| Stop kesmesi | `src/stopFlag.m`, `src/runApp.m` (`onStop`, `onKey`) |
| Kamera görüntüsü | `src/cameraCapture.m` |
| Kameradan durum algılama | `src/cameraDetect.m`, `src/connectedBlobs.m` |
| Robot kinematiği | `src/forwardKin.m`, `src/inverseKin.m` |
| Hareket planı (VAL3 `movej` / `movel` karşılığı) | `src/planTransfer.m`, `src/moveJ.m` |
| Ana döngü | `src/runProgram.m` |
| START / STOP / NEW SCENE, hız | `src/runApp.m`, `src/playPlan.m` |
| Canlı kamera panelleri | `src/viewCameras.m` |
| 3B görselleştirme | `src/view*.m` |

## Metinde verilmeyen, bizim seçtiğimiz şeyler

- **Robot:** 6 eksenli Stäubli TX60 boyutları (VAL3 Stäubli'nin dilidir). Gövde çizimi basitleştirilmiştir.
- **Ölçüler:** parça çapı 30 mm, yüksekliği 30 mm, palet 2 × 4 yuva. Numaralar yılan şeklinde: alt sıra 1‑2‑3‑4, üst sıra 8‑7‑6‑5 (4'ün üstü 5).
- **Canlı kamera:** paneller hareket boyunca yenilenir, etiketler o anki görüntüden algılanır. Program ise metindeki gibi yalnızca START anındaki algılamayı kullanır. Görüntüde robot gövdesi çizilmez, tutucu çizilir.
- **İmkânsız seçim:** palet veya kuleler boşsa yalnızca yapılabilir işlem seçilir. Boş kuleden parça alınmaz.
- **Rastgele başlangıç:** toplam 7–9 parça ve her bitiş koşuluna en az 2 adım uzakta.
- **Sınırın üstünde başlangıç:** örneğin palette 8 parça varsa program hareket etmeden biter.
- **5'ten az parça:** hiçbir bitiş koşuluna ulaşılamaz. Program uyarır, yalnızca STOP ile biter.
