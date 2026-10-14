import 'dart:math';

import '../models/recipe.dart';

/// Asistanın bir soruya verdiği cevap: metin, dokunulabilir tarifler ve
/// sohbeti sürdürmek için hazır öneri soruları.
class AsistanCevabi {
  final String metin;
  final List<Recipe> tarifler;
  final List<String> oneriler;

  /// Tarif dönüştürüldüyse (ör. yumurtasız, 4 kişilik) yeni malzeme listesi.
  final List<String>? yeniMalzemeler;

  const AsistanCevabi(
    this.metin, {
    this.tarifler = const [],
    this.oneriler = const [],
    this.yeniMalzemeler,
  });
}

/// İnternet ya da ücretli yapay zekâ gerektirmeyen, tamamen cihazda çalışan
/// tarif asistanı. Soruyu Türkçe anahtar kelimelerle niyetlere ayırır ve
/// tarif verisinin kendisinden cevap üretir.
class TarifAsistani {
  final List<Recipe> tarifler;
  final Random _rastgele;

  TarifAsistani(this.tarifler, {Random? rastgele})
      : _rastgele = rastgele ?? Random();

  // ---------------------------------------------------------------- metin

  /// Türkçe küçük harf + noktalama temizliği.
  static String kucult(String s) => s
      .replaceAll('İ', 'i')
      .replaceAll('I', 'ı')
      .toLowerCase()
      .replaceAll(RegExp(r"[^\wçğıöşüâîû/.,½¼¾ ]", unicode: true), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  /// Türkçe harfleri sadeleştirir: "sut" yazan da "süt" bulsun.
  static String sadelestir(String s) => kucult(s)
      .replaceAll('ç', 'c')
      .replaceAll('ğ', 'g')
      .replaceAll('ı', 'i')
      .replaceAll('ö', 'o')
      .replaceAll('ş', 's')
      .replaceAll('ü', 'u')
      .replaceAll('â', 'a')
      .replaceAll('î', 'i')
      .replaceAll('û', 'u');

  /// Kalıplardan biri metinde geçiyor mu? Metnin başına/sonuna boşluk eklenir ki
  /// "süt " gibi kelime sonu kalıpları cümle sonunda da eşleşsin.
  static bool _icerir(String sade, List<String> kaliplar) {
    final h = ' $sade ';
    return kaliplar.any((k) => h.contains(_kalip(k)));
  }

  /// Sondaki boşluk anlamlıdır ("bal " ≠ "balık"), sadeleştirirken korunur.
  static String _kalip(String k) => sadelestir(k) + (k.endsWith(' ') ? ' ' : '');

  /// Kelime başında eşleşme: "et" "ceviz"in içinde değil, "et suyu"nda bulunur.
  static bool _kelimeVar(String sade, String kelime) => ' $sade'.contains(' ${sadelestir(kelime)}');

  // ------------------------------------------------------------- ana giriş

  AsistanCevabi cevapla(String soru, {Recipe? baglam}) {
    final sade = sadelestir(soru);
    if (sade.isEmpty) return _yardim();

    final adiGecen = _tarifBul(sade);
    final tarif = adiGecen ?? baglam;

    if (_icerir(sade, ['tesekkur', 'sagol', 'eyvallah', 'harika', 'super'])) {
      return const AsistanCevabi('Rica ederim, afiyet olsun! 🌾 Başka bir şey sorabilirsin.',
          oneriler: ['Bana bir tatlı öner', '20 dakikada ne yapabilirim?']);
    }
    if (_icerir(sade, ['merhaba', 'selam', 'yardim', 'neler yapabilirsin', 'ne sorabilirim'])) {
      return _yardim();
    }

    // 1) Tarifi değiştirme istekleri: "yumurtasız yap", "4 kişilik", "daha az şekerli".
    // İkisi birlikte de istenebilir: "vegan ve 2 kişilik yap".
    if (tarif != null) {
      final porsiyon = _porsiyonIstegi(sade, tarif);
      final donusum = _donusumIstegi(sade, tarif, baslangic: porsiyon?.yeniMalzemeler);
      if (porsiyon != null && donusum != null) {
        return AsistanCevabi('${porsiyon.metin}\n\n${donusum.metin}',
            tarifler: [tarif], yeniMalzemeler: donusum.yeniMalzemeler, oneriler: donusum.oneriler);
      }
      if (donusum != null) return donusum;
      if (porsiyon != null) return porsiyon;
    }

    // 2) "X glutenli mi?"
    if (_icerir(sade, ['glutenli mi', 'glutensiz mi', 'gluten var mi', 'gluten icerir',
        'gluten icer', 'yiyebilir miyim', 'yenir mi', 'colyak', 'guvenli mi'])) {
      final c = _glutenSorusu(sade);
      if (c != null) return c;
    }

    // 3) "X yerine ne kullanabilirim?"
    if (_icerir(sade, ['yerine', 'olmadan', 'yoksa', 'alternatif', 'ikame', 'kullanmadan',
        'bulamadim', 'evde yok', 'kalmadi', 'yerini'])) {
      final c = _ikameSorusu(sade, tarif);
      if (c != null) return c;
    }

    // 4) "Elimde patates ve yumurta var"
    if (_icerir(sade, ['elimde', 'evde ', 'dolapta', 'buzdolabi', 'neler yapabilirim',
        'ile ne yap', 'ile ne pisir', 'kullanarak'])) {
      final c = _eldekilerle(sade);
      if (c != null) return c;
    }

    // 5) Adı geçen tarif hakkında genel soru.
    if (adiGecen != null) return _tarifOzeti(adiGecen);

    // 6) Öneri / süre / kategori / etiket filtreleri.
    final filtre = _filtreliOneri(sade);
    if (filtre != null) return filtre;

    // 7) Bağlam tarifi hakkında süre/porsiyon gibi sorular.
    if (baglam != null && _icerir(sade, ['ne kadar', 'kac dakika', 'sure', 'kac kisilik', 'malzeme'])) {
      return _tarifOzeti(baglam);
    }

    // 8) Son çare: kelimelerle tarif araması.
    final arama = _kelimeAramasi(sade);
    if (arama != null) return arama;

    return AsistanCevabi(
      'Bunu tam anlayamadım 🤔 Şöyle sorabilirsin:',
      oneriler: [
        if (baglam != null) 'Bu tarifi yumurtasız yap',
        if (baglam != null) 'Bunu 2 kişilik yap',
        'Tereyağı yerine ne kullanabilirim?',
        'Bulgur glutenli mi?',
        'Elimde patates ve yumurta var',
      ],
    );
  }

  AsistanCevabi _yardim() => const AsistanCevabi(
        'Merhaba! Ben mutfak asistanın 👩‍🍳 İnternet olmadan da çalışırım. Şunları sorabilirsin:\n'
        '• Bir tarifi yumurtasız, vegan, sütsüz ya da daha az şekerli yapmak\n'
        '• Tarifi istediğin kişi sayısına göre ayarlamak\n'
        '• Bir malzemenin yerine ne kullanılacağı\n'
        '• Bir yiyeceğin glutenli olup olmadığı\n'
        '• Elindeki malzemelerle ne pişirebileceğin',
        oneriler: [
          'Yumurta yerine ne kullanabilirim?',
          'Elimde patates ve soğan var',
          '20 dakikada ne yapabilirim?',
          'Yulaf glutenli mi?',
        ],
      );

  // ---------------------------------------------------------- tarif bulma

  /// Soruda bir tarifin adı geçiyorsa onu döner (en çok kelimesi eşleşen).
  Recipe? _tarifBul(String sade) {
    Recipe? enIyi;
    var enIyiPuan = 0.0;
    for (final t in tarifler) {
      final baslik = sadelestir(t.baslik).replaceAll('glutensiz ', '');
      if (baslik.length > 3 && sade.contains(baslik)) return t;
      final kelimeler = baslik.split(' ').where((k) => k.length > 3).toList();
      if (kelimeler.length < 2) continue;
      final eslesen = kelimeler.where((k) => sade.contains(k)).length;
      final puan = eslesen / kelimeler.length;
      if (eslesen >= 2 && puan > enIyiPuan) {
        enIyi = t;
        enIyiPuan = puan;
      }
    }
    return enIyiPuan >= 0.66 ? enIyi : null;
  }

  AsistanCevabi _tarifOzeti(Recipe t) => AsistanCevabi(
        '${t.baslik}: ${t.sure}, ${t.porsiyon} kişilik, ${t.malzemeler.length} malzeme ve '
        '${t.adimlar.length} adım.${t.etiketler.contains('vegan') ? ' Vegan 🌱' : ''}',
        tarifler: [t],
        oneriler: ['Bunu ${t.porsiyon * 2} kişilik yap', 'Bunu vegan yap', 'Daha az şekerli yap'],
      );

  // ------------------------------------------------------------- porsiyon

  AsistanCevabi? _porsiyonIstegi(String sade, Recipe t) {
    double? carpan;
    final kisi = RegExp(r'(\d+)\s*(kisilik|kisi|porsiyon)').firstMatch(sade);
    if (kisi != null) {
      final hedef = int.parse(kisi.group(1)!);
      if (hedef <= 0 || hedef > 100) return null;
      carpan = hedef / t.porsiyon;
    } else if (_icerir(sade, ['iki kat', '2 kat', 'ikiye katla', 'cift porsiyon'])) {
      carpan = 2;
    } else if (_icerir(sade, ['uc kat', '3 kat'])) {
      carpan = 3;
    } else if (_icerir(sade, ['yarim', 'yariya', 'yarisi', 'yarisini'])) {
      carpan = 0.5;
    }
    if (carpan == null) return null;

    final yeniKisi = (t.porsiyon * carpan).round();
    final yeni = t.malzemeler.map((m) => olcuCarp(m, carpan!)).toList();
    return AsistanCevabi(
      '${t.baslik} tarifini $yeniKisi kişilik olarak ayarladım (×${_sayiYaz(carpan)}). '
      'Pişirme süresi çoğunlukla aynı kalır; büyük kalıpta biraz uzayabilir.',
      tarifler: [t],
      yeniMalzemeler: yeni,
      oneriler: ['Bunu vegan yap', 'Daha az şekerli yap'],
    );
  }

  static final _sayiDeseni = RegExp(r'^(\d+\s+\d+/\d+|\d+/\d+|\d+[.,]\d+|\d+|[½¼¾])(\s*-\s*(\d+[.,]?\d*))?');

  static double? _sayiOku(String s) {
    s = s.trim();
    if (s == '½') return 0.5;
    if (s == '¼') return 0.25;
    if (s == '¾') return 0.75;
    final karma = RegExp(r'^(\d+)\s+(\d+)/(\d+)$').firstMatch(s);
    if (karma != null) {
      return int.parse(karma.group(1)!) + int.parse(karma.group(2)!) / int.parse(karma.group(3)!);
    }
    final kesir = RegExp(r'^(\d+)/(\d+)$').firstMatch(s);
    if (kesir != null) return int.parse(kesir.group(1)!) / int.parse(kesir.group(2)!);
    return double.tryParse(s.replaceAll(',', '.'));
  }

  /// 0.5 → "1/2", 1.5 → "1 1/2", 2 → "2", 2.4 → "2,4".
  static String _sayiYaz(double x) {
    const kesirler = [(0.125, '1/8'), (0.167, '1/6'), (0.25, '1/4'), (0.333, '1/3'), (0.5, '1/2'), (0.667, '2/3'), (0.75, '3/4')];
    final tam = x.floor();
    final kalan = x - tam;
    if (kalan < 0.05) return '$tam';
    if (kalan > 0.95) return '${tam + 1}';
    for (final (deger, yazi) in kesirler) {
      if ((kalan - deger).abs() < 0.04) return tam == 0 ? yazi : '$tam $yazi';
    }
    return x.toStringAsFixed(1).replaceAll('.', ',');
  }

  /// Malzeme satırının başındaki miktarı çarpar: "1/2 su bardağı süt" ×2 → "1 su bardağı süt".
  static String olcuCarp(String malzeme, double carpan) {
    final m = _sayiDeseni.firstMatch(malzeme.trim());
    if (m == null) return malzeme;
    final ilk = _sayiOku(m.group(1)!);
    if (ilk == null) return malzeme;
    var yeni = _sayiYaz(ilk * carpan);
    if (m.group(3) != null) {
      final ikinci = _sayiOku(m.group(3)!);
      if (ikinci != null) yeni = '$yeni-${_sayiYaz(ikinci * carpan)}';
    }
    return yeni + malzeme.trim().substring(m.end);
  }

  // ------------------------------------------------------------ dönüşüm

  AsistanCevabi? _donusumIstegi(String sade, Recipe t, {List<String>? baslangic}) {
    final istenen = <_Donusum>[];
    for (final d in _donusumler) {
      if (_icerir(sade, d.tetikleyiciler)) istenen.add(d);
    }
    if (istenen.isEmpty) return null;

    final notlar = <String>[];
    var malzemeler = List<String>.from(baslangic ?? t.malzemeler);
    for (final d in istenen) {
      var degisti = false;
      malzemeler = malzemeler.map((m) {
        final yeni = d.uygula(m);
        if (yeni != m) degisti = true;
        return yeni;
      }).toList();
      notlar.add(degisti ? '✅ ${d.ad}: ${d.not}' : 'ℹ️ ${d.ad}: bu tarif zaten uygun, değişiklik gerekmedi.');
    }
    return AsistanCevabi(
      '${t.baslik} için istediğin değişiklikleri uyguladım:\n${notlar.join('\n')}',
      tarifler: [t],
      yeniMalzemeler: malzemeler,
      oneriler: ['Bunu ${t.porsiyon * 2} kişilik yap', 'Daha az şekerli yap', 'Bunu sütsüz yap'],
    );
  }

  // --------------------------------------------------------------- ikame

  AsistanCevabi? _ikameSorusu(String sade, Recipe? t) {
    for (final i in _ikameler) {
      if (_icerir(sade, i.anahtarlar)) {
        final kullananlar = tarifler
            .where((r) => r.malzemeler.any((m) => _icerir(sadelestir(m), i.anahtarlar)))
            .length;
        final ek = t != null && t.malzemeler.any((m) => _icerir(sadelestir(m), i.anahtarlar))
            ? '\n\n“${t.baslik}” tarifine uygulamamı istersen: “${i.donusumKomutu ?? 'bunu ${i.ad} olmadan yap'}” yaz.'
            : '';
        return AsistanCevabi(
          '${i.ad[0].toUpperCase()}${i.ad.substring(1)} yerine şunları kullanabilirsin:\n'
          '${i.secenekler.map((s) => '• $s').join('\n')}'
          '${kullananlar > 0 ? '\n\nTariflerimizin $kullananlar tanesinde ${i.ad} geçiyor.' : ''}$ek',
          oneriler: [
            if (t != null && i.donusumKomutu != null) i.donusumKomutu!,
            '${i.ad[0].toUpperCase()}${i.ad.substring(1)} içermeyen tarifler',
          ],
        );
      }
    }
    return null;
  }

  // --------------------------------------------------------------- gluten

  AsistanCevabi? _glutenSorusu(String sade) {
    for (final g in _glutenBilgisi) {
      if (_icerir(sade, g.anahtarlar)) {
        final ikon = switch (g.durum) {
          _Gluten.var_ => '⛔',
          _Gluten.yok => '✅',
          _Gluten.dikkat => '⚠️',
        };
        return AsistanCevabi('$ikon ${g.aciklama}',
            oneriler: ['Glutensiz un karışımı yerine ne kullanabilirim?', 'Bana bir ekmek tarifi öner']);
      }
    }
    return const AsistanCevabi(
      'Bu malzemeyi listemde bulamadım. Genel kural: buğday, arpa, çavdar ve bunlardan yapılanlar '
      '(bulgur, irmik, kuskus, şehriye, galeta unu, malt, bira) glutenlidir. Hazır ürünlerde '
      'paketin üzerindeki “glutensiz” ibaresine bak 🔎',
      oneriler: ['Yulaf glutenli mi?', 'Pirinç glutenli mi?'],
    );
  }

  // ----------------------------------------------------------- eldekiler

  /// Sorudaki malzeme kelimelerini tarif malzemeleriyle eşleştirip
  /// en çok örtüşen tarifleri, eksik malzemeleriyle birlikte döner.
  AsistanCevabi? _eldekilerle(String sade) {
    final eldekiler = <String>[];
    for (final k in _malzemeSozlugu) {
      // "tatlı patates" bulunduysa ayrıca "patates" sayma.
      if (_kelimeVar(sade, k) && !eldekiler.any((e) => sadelestir(e).contains(sadelestir(k)))) {
        eldekiler.add(k);
      }
    }
    if (eldekiler.isEmpty) return null;

    final puanli = <(Recipe, int, List<String>)>[];
    for (final t in tarifler) {
      final malz = t.malzemeler.map(sadelestir).toList();
      final bulunan = eldekiler.where((e) => malz.any((m) => _kelimeVar(m, e))).length;
      if (bulunan == 0) continue;
      final eksik = t.malzemeler
          .where((m) => !eldekiler.any((e) => _kelimeVar(sadelestir(m), e)))
          .where((m) => !_temelMalzeme(m))
          .toList();
      puanli.add((t, bulunan, eksik));
    }
    if (puanli.isEmpty) {
      return AsistanCevabi('${eldekiler.join(', ')} ile eşleşen bir tarif bulamadım 😕',
          oneriler: const ['Bana rastgele bir tarif öner']);
    }
    puanli.sort((a, b) {
      final p = b.$2.compareTo(a.$2);
      return p != 0 ? p : a.$3.length.compareTo(b.$3.length);
    });
    final en = puanli.take(4).toList();
    final ilk = en.first;
    final eksikMetni = ilk.$3.isEmpty
        ? 'Tuz, yağ gibi temel malzemeler dışında başka bir şeye ihtiyacın yok 🎉'
        : 'Bunun için ayrıca ${ilk.$3.take(4).map(_malzemeAdi).join(', ')}${ilk.$3.length > 4 ? ' ve birkaç malzeme daha' : ''} gerekiyor.';
    return AsistanCevabi(
      '${eldekiler.join(', ')} ile yapabileceklerin arasında en uygunu “${ilk.$1.baslik}”. $eksikMetni',
      tarifler: en.map((e) => e.$1).toList(),
      oneriler: const ['Sadece vegan olanlar', '20 dakikada ne yapabilirim?'],
    );
  }

  static bool _temelMalzeme(String m) => _icerir(sadelestir(m),
      ['tuz', 'karabiber', 'su', 'zeytinyag', 'sivi yag', 'buz', 'baharat', 'pul biber', 'kimyon', 'kekik']);

  /// "2 su bardağı pirinç unu" → "pirinç unu"
  static String _malzemeAdi(String m) => m
      .replaceFirst(_sayiDeseni, '')
      .replaceFirst(
          RegExp(r'^\s*(su bardağı|yemek kaşığı|çay kaşığı|tatlı kaşığı|paket|adet|gr|g|kg|ml|litre|tutam|demet|diş|avuç|kase|fincan|bardak|dilim)\s+'),
          '')
      .split('(')
      .first
      .trim();

  // -------------------------------------------------------------- filtre

  AsistanCevabi? _filtreliOneri(String sade) {
    var aday = List<Recipe>.from(tarifler);
    final aciklama = <String>[];

    // Süre: "20 dakikada", "yarım saatte", "hızlı"
    int? dakika;
    final dk = RegExp(r'(\d+)\s*(dk|dakika)').firstMatch(sade);
    if (dk != null) {
      dakika = int.parse(dk.group(1)!);
    } else if (_icerir(sade, ['yarim saat'])) {
      dakika = 30;
    } else if (_icerir(sade, ['1 saat', 'bir saat'])) {
      dakika = 60;
    } else if (_icerir(sade, ['hizli', 'cabuk', 'pratik', 'acele', 'kisa surede'])) {
      dakika = 20;
    }
    if (dakika != null) {
      aday = aday.where((t) => sureDakika(t.sure) <= dakika!).toList();
      aciklama.add('$dakika dakikada hazır');
    }

    // Kategori
    for (final e in _kategoriAnahtarlari.entries) {
      if (_icerir(sade, e.value)) {
        aday = aday.where((t) => t.kategori == e.key).toList();
        aciklama.add(e.key.toLowerCase());
        break;
      }
    }
    // Etiketler
    if (_icerir(sade, ['vegan', 'bitkisel', 'hayvansal urun'])) {
      aday = aday.where((t) => t.etiketler.contains('vegan')).toList();
      aciklama.add('vegan');
    }
    if (_icerir(sade, ['kolay', 'basit', 'yeni basliyorum', 'acemi'])) {
      aday = aday.where((t) => t.etiketler.contains('kolay')).toList();
      aciklama.add('kolay');
    }
    // "X içermeyen"
    for (final i in _ikameler) {
      if (_icerir(sade, ['icermeyen', 'olmayan', 'siz ', 'suz ']) && _icerir(sade, i.anahtarlar)) {
        aday = aday.where((t) => !t.malzemeler.any((m) => _icerir(sadelestir(m), i.anahtarlar))).toList();
        aciklama.add('${i.ad} içermeyen');
      }
    }

    final oneriIstegi = _icerir(sade, ['oner', 'tavsiye', 'ne pisir', 'ne yap', 'ne yiyelim',
        'canim', 'fikir', 'rastgele', 'tarif ver', 'bir tarif', 'tarifler', 'ne yesem', 'ne yapsam']);
    if (aciklama.isEmpty && !oneriIstegi) return null;

    if (aday.isEmpty) {
      return AsistanCevabi('${aciklama.join(', ')} bir tarif bulamadım 😕 Bir filtreyi gevşetmeyi dene.',
          oneriler: const ['Bana rastgele bir tarif öner']);
    }
    aday.shuffle(_rastgele);
    final secilen = aday.take(4).toList();
    final baslik = aciklama.isEmpty ? 'Senin için seçtiklerim' : '${_ilkBuyuk(aciklama.join(', '))} tarifler';
    return AsistanCevabi(
      '$baslik (${aday.length} tarif arasından) 👇',
      tarifler: secilen,
      oneriler: const ['Başka öner', 'Sadece vegan olanlar', '15 dakikada ne yapabilirim?'],
    );
  }

  static String _ilkBuyuk(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

  /// "1 saat 15 dk" → 75
  static int sureDakika(String sure) {
    final s = sadelestir(sure);
    var toplam = 0;
    final saat = RegExp(r'(\d+)\s*saat').firstMatch(s);
    final dk = RegExp(r'(\d+)\s*(dk|dakika)').firstMatch(s);
    if (saat != null) toplam += int.parse(saat.group(1)!) * 60;
    if (dk != null) toplam += int.parse(dk.group(1)!);
    return toplam == 0 ? 999 : toplam;
  }

  // --------------------------------------------------------- serbest arama

  AsistanCevabi? _kelimeAramasi(String sade) {
    final kelimeler = sade.split(' ').where((k) => k.length > 3 && !_dolgu.contains(k)).toList();
    if (kelimeler.isEmpty) return null;
    final puanli = <(Recipe, int)>[];
    for (final t in tarifler) {
      final metin = sadelestir('${t.baslik} ${t.kategori} ${t.malzemeler.join(' ')}');
      final p = kelimeler.where((k) => metin.contains(k.length > 5 ? k.substring(0, k.length - 1) : k)).length;
      if (p > 0) puanli.add((t, p));
    }
    if (puanli.isEmpty) return null;
    puanli.sort((a, b) => b.$2.compareTo(a.$2));
    return AsistanCevabi('Sorunla ilgili bulduğum tarifler 👇',
        tarifler: puanli.take(4).map((e) => e.$1).toList(),
        oneriler: const ['Bana bir tatlı öner', 'Elimde patates ve soğan var']);
  }

  static const _dolgu = {
    'icin', 'nasil', 'neler', 'nedir', 'olur', 'olsun', 'istiyorum', 'lutfen', 'bana', 'bunu',
    'tarif', 'tarifi', 'yapilir', 'yapmak', 'yapabilir', 'miyim', 'misin', 'acaba', 'biraz', 'daha',
  };
}

// ======================================================================
// Bilgi tabanı
// ======================================================================

const _kategoriAnahtarlari = {
  'Tatlı': ['tatli', 'pasta', 'kek', 'sutlac', 'puding'],
  'Atıştırmalık': ['atistirmalik', 'aperatif', 'cerez', 'kraker'],
  'Çorba': ['corba'],
  'Ekmek': ['ekmek', 'pogaca', 'simit', 'bazlama', 'pide'],
  'Kurabiye': ['kurabiye', 'biskuvi'],
  'Kahvaltı': ['kahvalti', 'sabah', 'brunch'],
  'Ana Yemek': ['ana yemek', 'aksam yemegi', 'ogle yemegi', 'yemek'],
  'Salata': ['salata'],
  'İçecek': ['icecek', 'smoothie', 'limonata', 'kokteyl', 'serbet'],
};

/// Eldeki malzemeleri tanımak için sözlük (uzundan kısaya: "kırmızı soğan" önce).
final List<String> _malzemeSozlugu = [
  'tavuk göğsü', 'kırmızı soğan', 'krem peynir', 'kaşar peyniri', 'beyaz peynir', 'bitter çikolata',
  'yulaf ezmesi', 'pirinç unu', 'mısır unu', 'badem unu', 'hindistan cevizi', 'nohut', 'mercimek',
  'patates', 'tatlı patates', 'yumurta', 'soğan', 'sarımsak', 'domates', 'salatalık', 'havuç', 'kabak',
  'patlıcan', 'biber', 'ıspanak', 'brokoli', 'karnabahar', 'mantar', 'pırasa', 'lahana', 'bezelye',
  'tavuk', 'kıyma', 'et', 'ton balığı', 'somon', 'balık', 'karides', 'peynir', 'yoğurt', 'süt',
  'krema', 'tereyağı', 'muz', 'elma', 'çilek', 'limon', 'portakal', 'avokado', 'hurma', 'ceviz',
  'fındık', 'badem', 'fıstık', 'kakao', 'çikolata', 'bal', 'pirinç', 'kinoa', 'karabuğday', 'mısır',
  'fasulye', 'roka', 'marul', 'maydanoz', 'nane', 'dereotu', 'zeytin', 'chia', 'keten tohumu',
]..sort((a, b) => b.length.compareTo(a.length));

class _Ikame {
  final String ad;
  final List<String> anahtarlar;
  final List<String> secenekler;
  final String? donusumKomutu;
  const _Ikame(this.ad, this.anahtarlar, this.secenekler, {this.donusumKomutu});
}

const _ikameler = [
  _Ikame('yumurta', ['yumurta'], [
    '1 yumurta = 1 yemek kaşığı öğütülmüş keten tohumu + 3 yemek kaşığı su (5 dk beklet)',
    '1 yumurta = 1 yemek kaşığı chia tohumu + 3 yemek kaşığı su',
    '1 yumurta = 1/2 ezilmiş olgun muz (tatlılarda)',
    '1 yumurta = 3 yemek kaşığı aquafaba (nohut suyu, köpürtülebilir)',
  ], donusumKomutu: 'Bu tarifi yumurtasız yap'),
  _Ikame('tereyağı', ['tereyag', 'margarin'], [
    'Aynı miktar hindistan cevizi yağı (tatlılarda)',
    'Tereyağının 3/4’ü kadar zeytinyağı ya da sıvı yağ',
    'Yarısı kadar elma püresi + yarısı kadar yağ (kek ve muffinlerde)',
    'Bitkisel (vegan) tereyağı',
  ], donusumKomutu: 'Bu tarifi sütsüz yap'),
  _Ikame('süt', ['sut '], [
    'Aynı miktar badem, yulaf (glutensiz) ya da pirinç sütü',
    'Hindistan cevizi sütü (kremamsı sonuç verir)',
    'Yarı yarıya su + yoğurt (hamur işlerinde)',
  ], donusumKomutu: 'Bu tarifi sütsüz yap'),
  _Ikame('krema', ['krema'], [
    'Hindistan cevizi kreması',
    'Kaju kreması: 1 su bardağı ıslatılmış kaju + 1/2 su bardağı su, blenderdan geçir',
    'Süzme yoğurt (pişmeyen tariflerde)',
  ], donusumKomutu: 'Bu tarifi sütsüz yap'),
  _Ikame('yoğurt', ['yogurt'], [
    'Hindistan cevizi yoğurdu', 'Soya yoğurdu', 'Hamur işlerinde: süt + 1 yemek kaşığı limon suyu',
  ], donusumKomutu: 'Bu tarifi sütsüz yap'),
  _Ikame('şeker', ['seker'], [
    'Bal ya da akçaağaç şurubu: şekerin 3/4’ü kadar, sıvıyı biraz azalt',
    'Hurma ezmesi (lifli ve doğal tatlı)',
    'Hindistan cevizi şekeri (1:1)',
    'Olgun muz ya da elma püresi (kek ve kurabiyelerde)',
  ], donusumKomutu: 'Daha az şekerli yap'),
  _Ikame('glutensiz un karışımı', ['glutensiz un', 'un karisim'], [
    '%40 pirinç unu + %30 mısır nişastası + %30 patates nişastası (karışımın kendisi)',
    'Kek ve kurabiyede yarısını badem unuyla değiştirebilirsin',
    'Ekmekte bağlayıcı şart: her 2 su bardağı una 1 yemek kaşığı psyllium husk',
  ]),
  _Ikame('buğday unu', ['bugday unu', 'normal un', 'beyaz un', 'un '], [
    'Hazır glutensiz un karışımı (1:1)',
    'Pirinç unu + nişasta karışımı',
    'Karabuğday unu (adı yanıltıcı, glutensizdir)',
    'Nohut unu (tuzlu tariflerde)',
  ]),
  _Ikame('psyllium husk', ['psyllium', 'karnıyarık otu', 'karniyarik otu'], [
    'Ksantan gam: psyllium miktarının yarısı kadar',
    'Öğütülmüş keten tohumu ya da chia: 2 katı miktarda',
  ]),
  _Ikame('ksantan gam', ['ksantan', 'xanthan'], [
    'Psyllium husk: 2 katı miktarda', 'Guar gam (1:1)', 'Öğütülmüş chia tohumu (2 katı)',
  ]),
  _Ikame('kabartma tozu', ['kabartma tozu'], [
    '1 tatlı kaşığı kabartma tozu = 1/4 çay kaşığı karbonat + 1/2 çay kaşığı limon suyu ya da sirke',
    'Glutensiz ibareli kabartma tozu kullanmaya dikkat et',
  ]),
  _Ikame('maya', ['maya'], [
    'Hızlı ekmekte: kabartma tozu + karbonat (1 paket mayaya 2 tatlı kaşığı kabartma tozu)',
    'Kuru maya ↔ yaş maya: 1 paket (10 g) kuru maya ≈ 25 g yaş maya',
  ]),
  _Ikame('galeta unu', ['galeta'], [
    'Glutensiz ekmek kırıntısı', 'Mısır unu ya da polenta', 'Öğütülmüş badem ya da fındık',
    'Ezilmiş mısır gevreği (glutensiz olanı)',
  ]),
  _Ikame('bulgur', ['bulgur'], ['Karabuğday', 'Kinoa', 'Pirinç (kısır için kinoa çok iyi olur)']),
  _Ikame('irmik', ['irmik'], ['Mısır irmiği (polenta)', 'Pirinç unu', 'Glutensiz yulaf ezmesi (çekilmiş)']),
  _Ikame('şehriye', ['sehriye'], ['Pirinç şehriyesi', 'Kırık pirinç', 'Glutensiz makarna']),
  _Ikame('soya sosu', ['soya sos'], ['Tamari (glutensiz soya sosu)', 'Hindistan cevizi aminos']),
  _Ikame('peynir', ['peynir', 'kasar', 'parmesan'], [
    'Vegan peynir', 'Besin mayası (nutritional yeast) – peynirli tat verir', 'Kaju peyniri',
  ], donusumKomutu: 'Bu tarifi sütsüz yap'),
  _Ikame('bal', ['bal '], ['Akçaağaç şurubu (1:1)', 'Pekmez', 'Hurma şurubu'], donusumKomutu: 'Bunu vegan yap'),
  _Ikame('mısır nişastası', ['nisasta'], ['Patates nişastası (1:1)', 'Pirinç unu (2 katı)', 'Ararot']),
];

enum _Gluten { var_, yok, dikkat }

class _GlutenBilgi {
  final List<String> anahtarlar;
  final _Gluten durum;
  final String aciklama;
  const _GlutenBilgi(this.anahtarlar, this.durum, this.aciklama);
}

const _glutenBilgisi = [
  _GlutenBilgi(['bulgur'], _Gluten.var_, 'Bulgur buğdaydan yapılır, glutenlidir. Yerine kinoa ya da karabuğday kullanabilirsin.'),
  _GlutenBilgi(['irmik'], _Gluten.var_, 'İrmik buğdaydan yapılır, glutenlidir. Mısır irmiği (polenta) glutensiz bir alternatiftir.'),
  _GlutenBilgi(['kuskus'], _Gluten.var_, 'Kuskus buğday irmiğinden yapılır, glutenlidir. Kinoa güzel bir alternatiftir.'),
  _GlutenBilgi(['sehriye', 'makarna', 'eriste', 'manti'], _Gluten.var_, 'Normal makarna, şehriye, erişte ve mantı buğday unludur. Pirinç, mısır ya da mercimek makarnası seçebilirsin.'),
  _GlutenBilgi(['galeta'], _Gluten.var_, 'Galeta unu ekmekten yapılır, glutenlidir. Mısır unu ya da glutensiz ekmek kırıntısı kullan.'),
  _GlutenBilgi(['arpa', 'malt'], _Gluten.var_, 'Arpa ve malt (malt özü, malt sirkesi dahil) glutenlidir.'),
  _GlutenBilgi(['cavdar'], _Gluten.var_, 'Çavdar glutenlidir.'),
  _GlutenBilgi(['bira'], _Gluten.var_, 'Bira arpa maltından yapılır, glutenlidir. Özel “glutensiz bira” etiketlileri hariç.'),
  _GlutenBilgi(['seitan'], _Gluten.var_, 'Seitan saf buğday glutenidir, kesinlikle uygun değil.'),
  _GlutenBilgi(['soya sos'], _Gluten.dikkat, 'Çoğu soya sosu buğday içerir. “Tamari” ya da “glutensiz” yazanı seç.'),
  _GlutenBilgi(['yulaf'], _Gluten.dikkat, 'Yulafın kendisi glutensizdir ama çoğu zaman buğdayla aynı tesiste işlenip bulaşır. Sadece “glutensiz” sertifikalı yulaf kullan.'),
  _GlutenBilgi(['bulyon', 'hazir sos', 'hazir corba', 'baharat karisim'], _Gluten.dikkat, 'Hazır bulyon, sos ve çorbalarda koyulaştırıcı olarak un olabilir. Etiketi mutlaka kontrol et.'),
  _GlutenBilgi(['cikolata', 'kakao'], _Gluten.dikkat, 'Saf kakao ve sade bitter çikolata genelde glutensizdir; gofretli, bisküvili ya da malt içerenlere dikkat.'),
  _GlutenBilgi(['karabugday'], _Gluten.yok, 'Karabuğday adına rağmen buğday değildir, glutensizdir 👍'),
  _GlutenBilgi(['pirinc'], _Gluten.yok, 'Pirinç ve pirinç unu glutensizdir 👍'),
  _GlutenBilgi(['misir'], _Gluten.yok, 'Mısır, mısır unu ve mısır nişastası glutensizdir 👍'),
  _GlutenBilgi(['kinoa'], _Gluten.yok, 'Kinoa glutensizdir 👍'),
  _GlutenBilgi(['patates'], _Gluten.yok, 'Patates ve patates nişastası glutensizdir 👍'),
  _GlutenBilgi(['nohut', 'mercimek', 'fasulye'], _Gluten.yok, 'Baklagiller ve unları glutensizdir 👍'),
  _GlutenBilgi(['badem', 'findik', 'ceviz', 'hindistan cevizi'], _Gluten.yok, 'Kuruyemişler ve unları glutensizdir 👍'),
  _GlutenBilgi(['psyllium', 'ksantan', 'chia', 'keten'], _Gluten.yok, 'Glutensizdir; glutensiz hamurlarda bağlayıcı olarak kullanılır 👍'),
  _GlutenBilgi(['sut', 'yogurt', 'peynir', 'tereyag', 'yumurta', 'et ', 'tavuk', 'balik'], _Gluten.yok, 'Doğal hâliyle glutensizdir 👍 Hazır/işlenmiş olanlarda etiketi kontrol et.'),
  // Genel "un" en sonda: "pirinç unu", "mısır unu" gibi özel durumlar önce yakalansın.
  _GlutenBilgi(['bugday', 'un '], _Gluten.var_, 'Buğday ve normal un glutenlidir. Glutensiz un karışımı, pirinç unu ya da badem unu kullan.'),
  _GlutenBilgi(['sirke'], _Gluten.dikkat, 'Elma ve üzüm sirkesi glutensizdir; malt sirkesi glutenlidir.'),
];

/// Bir tarife uygulanabilen dönüşüm (yumurtasız, vegan, ...).
class _Donusum {
  final String ad;
  final List<String> tetikleyiciler;
  final String not;
  final String Function(String malzeme) uygula;
  const _Donusum(this.ad, this.tetikleyiciler, this.not, this.uygula);
}

/// Satırın başındaki miktar + ölçü birimi: "2 yemek kaşığı bal" → "2 yemek kaşığı".
String _miktar(String m) =>
    RegExp(r'^\s*[\d/.,½¼¾ -]+(?:(?:su bardağı|yemek kaşığı|çay kaşığı|tatlı kaşığı|paket|adet|gr|g|kg|ml|litre|tutam|kase|fincan|bardak|dilim)(?=\s))?')
        .firstMatch(m)
        ?.group(0)
        ?.trim() ??
    '';

String _degistir(String m, List<String> anahtarlar, String Function(String miktar) yeni) {
  final sade = ' ${TarifAsistani.sadelestir(m)} ';
  if (!anahtarlar.any((a) => sade.contains(a))) return m;
  return yeni(_miktar(m));
}

String _yumurtasiz(String m) {
  final sade = TarifAsistani.sadelestir(m);
  if (!sade.contains('yumurta')) return m;
  if (sade.contains('sarisi')) return '$m → 1 yemek kaşığı keten tohumu + 2 yemek kaşığı su';
  if (sade.contains('aki')) return '$m → 3 yemek kaşığı aquafaba (nohut suyu)';
  final miktar = RegExp(r'^\s*(\d+)').firstMatch(m)?.group(1);
  final n = int.tryParse(miktar ?? '') ?? 1;
  return '$n yemek kaşığı öğütülmüş keten tohumu + ${n * 3} yemek kaşığı su (keten yumurtası, 5 dk beklet)';
}

String _sutsuz(String m) {
  m = _degistir(m, ['tereyag'], (x) => '${x.isEmpty ? '' : '$x '}hindistan cevizi yağı ya da bitkisel tereyağı');
  m = _degistir(m, ['krem peynir'], (x) => '${x.isEmpty ? '' : '$x '}kaju kreması ya da vegan krem peynir');
  m = _degistir(m, ['krema'], (x) => '${x.isEmpty ? '' : '$x '}hindistan cevizi kreması');
  m = _degistir(m, ['yogurt'], (x) => '${x.isEmpty ? '' : '$x '}hindistan cevizi yoğurdu');
  m = _degistir(m, ['kasar', 'parmesan', 'beyaz peynir', 'peynir'],
      (x) => '${x.isEmpty ? '' : '$x '}vegan peynir (ya da 2 yemek kaşığı besin mayası)');
  final sade = TarifAsistani.sadelestir(m);
  if (RegExp(r'\bsut\b').hasMatch(sade) && !sade.contains('hindistan') && !sade.contains('badem')) {
    final miktar = _miktar(m);
    m ='${miktar.isEmpty ? '' : '$miktar '}badem ya da yulaf sütü (glutensiz)';
  }
  return m;
}

String _vegan(String m) {
  m = _yumurtasiz(m);
  m = _sutsuz(m);
  m = _degistir(m, [' bal ', ' bal/', '/bal '], (x) => '${x.isEmpty ? '' : '$x '}akçaağaç şurubu');
  m = _degistir(m, ['tavuk suyu', 'et suyu'], (x) => '${x.isEmpty ? '' : '$x '}sebze suyu');
  m = _degistir(m, ['tavuk gogsu', 'tavuk'], (x) => '${x.isEmpty ? '' : '$x '}nohut ya da tofu (tavuk yerine)');
  m = _degistir(m, ['kiyma'], (x) => '${x.isEmpty ? '' : '$x '}haşlanmış yeşil mercimek (kıyma yerine)');
  m = _degistir(m, ['ton balig', 'somon', 'balik', 'karides'], (x) => '${x.isEmpty ? '' : '$x '}nohut ya da mantar');
  return m;
}

String _azSekerli(String m) {
  final sade = TarifAsistani.sadelestir(m);
  if (!sade.contains('seker') || sade.contains('pudra') && sade.contains('susle')) return m;
  final carpilmis = TarifAsistani.olcuCarp(m, 2 / 3);
  return carpilmis == m ? '$m (1/3 azalt)' : carpilmis;
}

String _sekersiz(String m) {
  final sade = TarifAsistani.sadelestir(m);
  if (!sade.contains('seker')) return m;
  final miktar = _miktar(m);
  return '${miktar.isEmpty ? '' : '$miktar '}hurma ezmesi ya da olgun muz püresi (şeker yerine)';
}

String _acili(String m) {
  final sade = TarifAsistani.sadelestir(m);
  if (sade.contains('karabiber') || sade.contains('pul biber')) return '$m + 1 çay kaşığı pul biber';
  return m;
}

const _donusumler = [
  _Donusum('Yumurtasız', ['yumurtasiz', 'yumurta olmadan', 'yumurta kullanmadan', 'yumurta yerine', 'yumurta yok'],
      'yumurtalar keten tohumu karışımıyla değişti; hamur biraz daha yoğun olabilir.', _yumurtasiz),
  _Donusum('Vegan', ['vegan', 'hayvansal'],
      'hayvansal ürünler bitkisel karşılıklarıyla değişti.', _vegan),
  _Donusum('Sütsüz', ['sutsuz', 'laktozsuz', 'sut olmadan', 'sut urunu olmadan', 'sut yok', 'laktoz'],
      'süt ürünleri bitkisel karşılıklarıyla değişti.', _sutsuz),
  _Donusum('Şekersiz', ['sekersiz', 'seker olmadan', 'seker kullanmadan', 'rafine seker'],
      'şeker yerine hurma ezmesi ya da muz önerildi; tatlılık biraz azalır.', _sekersiz),
  _Donusum('Az şekerli', ['az sekerli', 'daha az seker', 'seker azalt', 'sekeri azalt', 'daha az tatli', 'diyet'],
      'şeker miktarı üçte bir azaltıldı; kıvam değişmez.', _azSekerli),
  _Donusum('Acılı', ['acili', 'aci olsun', 'daha aci', 'baharatli'],
      'baharatlara pul biber eklendi.', _acili),
];
