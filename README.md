# Hipertermi sıcaklık kontrolü (KON 307E dönem projesi)

Isıtıcı gücüyle (W) tümörü 37 °C'den 42 °C'ye çıkarıp orada tutan, sağlıklı dokuyu da 41 °C'nin altında bırakan bir kontrol sistemi. Bu repoda sistem modeli ve açık çevrim analizi var; kontrolcü henüz tasarlanmadı.

- **Giriş:** ısıtıcı gücü P (W)
- **Çıkışlar:** T1 tümör sıcaklığı (kontrol edilen), T3 yağ sıcaklığı (izlenen)

## Dosyalar

| Dosya | İçerik |
|---|---|
| `config.m` | Bütün parametreler, kaynakları ve performans hedefleri (`spec`) |
| `hyperthermia_plant.slx` | Simscape modeli |
| `analysis.m` | Durum uzayı, transfer fonksiyonları, root-locus, Bode, Nyquist |
| `grid_check.m` | Üç düğümlü modelin ayrıntılı 2D çözümle karşılaştırması |
| `report/` | Raporun model ve analiz bölümleri (Word ve PDF) |

## Çalıştırma

MATLAB R2026b, Simulink, Simscape ve Control System Toolbox gerekir. Daha eski sürümler `.slx` dosyasını açamayabilir.

Dosyaları aynı klasörde tutun ve `analysis.m`'yi **Run** ile baştan sona çalıştırın. `CHECK OK` yazısı, doğrusal modelin Simscape ile uyuştuğunu gösterir.

## Kontrolcü tasarımı

Simulink modelinde `Step` bloğunun yerine kontrolcü gelecek. Hedefler:

| Hedef | Değer |
|---|---|
| 41 °C'ye ulaşma | ≤ 120 s |
| Yerleşme (±0,1 °C) | ≤ 300 s |
| Aşım | ≤ %5 |
| Kalıcı hata (gürültüsüz) | 0 |
| Gürültü altında ortalama hata | ≤ 0,27 °C |
| Güçte 0,02 W düşüşte sapma | ≤ 0,25 °C |
| Sağlıklı doku (T2, T3) | ≤ 41 °C |
| Isıtıcı gücü | 0-1 W |
| Faz payı / kazanç payı | ≥ 60° / ≥ 10 dB |

`config.m`'de "our choice" yazan değerleri tasarıma başlamadan önce birlikte değiştirebiliriz. Kaynağı olan değerler sabit kalmalı.

Kontrolcüden sonra yapılacaklar: ±%10 parametre değişimi, bozucu etki ve ölçüm gürültüsü testleri. Yönerge en az bir MATLAB Function bloğu da istiyor.

## Kaynaklar

Makalelerin PDF'leri telif nedeniyle repoda yok. Künyeleri ve DOI'leri raporun sonunda.
