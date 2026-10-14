# Glutensiz Tarifler - Kurulum

Canlı site: https://glutensiz-tarifler-tr.web.app

## 1. Projeyi Android Studio'da Aç

1. Android Studio'yu aç → **Open** → bu klasörü (`glutensiz_tarifler`) seç
2. "Pub get" kendiliğinden başlamazsa terminalden:
   ```
   flutter pub get
   ```

## 2. Çalıştır

Android Studio'da telefonunu bağla (ya da emülatör aç) ve yeşil **Run** (▶) butonuna bas.
Ya da terminalden:
```
flutter run
```

## 3. Tarifler nereden geliyor?

Tarifler `web/tarifler.json` dosyasındadır. Bu dosya siteyle birlikte yayınlanır ve
uygulama (web, Android, diğerleri) her açılışta şu adresten okur:

    https://glutensiz-tarifler-tr.web.app/tarifler.json

(Eskiden GitHub'daki `Glutensiz-` reposundan okunuyordu; repolar gizlendiği için
veri siteye taşındı.)

## 4. Tarif ekleme / düzenleme

1. `web/tarifler.json` dosyasını aç, aynı formatta tarif ekle (`id` benzersiz olsun)
2. Siteyi yeniden yayınla:
   ```
   flutter build web
   firebase deploy --only hosting
   ```

Uygulamayı yeniden kurmaya gerek yok: açılışta (ya da yenile ↻ düğmesiyle) yeni
dosyayı çeker.

## Tarif Formatı

```json
{
  "id": 4,
  "baslik": "Tarif Adı",
  "kategori": "Ana Yemek",
  "etiketler": ["glutensiz", "kolay"],
  "sure": "30 dk",
  "porsiyon": 4,
  "malzemeler": ["malzeme 1", "malzeme 2"],
  "adimlar": ["adım 1", "adım 2"],
  "resim": "https://... (isteğe bağlı)"
}
```

**Not:** `etiketler` listesine `"glutensiz"` eklersen, o tarif "Sadece Glutensiz"
filtresinde görünür ve yeşil bir onay işareti alır.

## Çevrimdışı kullanım

Ana ekranın sağ üstündeki indirme (⬇) düğmesi tüm tarifleri cihaza kaydeder.
İnternet yokken uygulama bu kopyayı gösterir; internet varken kopya her açılışta
kendiliğinden güncellenir. Fotoğraflar için internet gerekir.

## Sorun Giderme

- **"Tarifler yüklenemedi":** İnternet bağlantısını ve
  https://glutensiz-tarifler-tr.web.app/tarifler.json adresinin açıldığını kontrol et.
- **JSON hata veriyorsa:** [jsonlint.com](https://jsonlint.com) üzerinden dosyayı
  yapıştırıp format hatası olup olmadığını kontrol edebilirsin.
