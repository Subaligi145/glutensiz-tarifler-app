import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/recipe.dart';

/// Tariflerin nereden geldiği: internetten ya da cihazdaki çevrimdışı kopyadan.
class TarifSonucu {
  final List<Recipe> tarifler;

  /// true ise internete ulaşılamadı, kayıtlı kopya gösteriliyor.
  final bool cevrimdisi;

  const TarifSonucu(this.tarifler, {this.cevrimdisi = false});
}

class RecipeService {
  // BURAYI KENDİ GITHUB RAW LİNKİNLE DEĞİŞTİR
  // Örnek: https://raw.githubusercontent.com/kullaniciadi/repo-adi/main/tarifler.json
  static const String jsonUrl =
      'https://raw.githubusercontent.com/Subaligi145/Glutensiz-/refs/heads/main/tarifler.json';

  /// Testlerde sahte istemci verilebilir.
  RecipeService({http.Client? client}) : _client = client ?? http.Client();
  final http.Client _client;

  static const _kopyaAnahtari = 'cevrimdisi_tarifler';
  static const _zamanAnahtari = 'cevrimdisi_zaman';

  /// Son başarılı indirmenin ham JSON'u (çevrimdışı kaydetmek için).
  String? _sonJson;

  List<Recipe> _coz(String json) {
    final List<dynamic> data = jsonDecode(json);
    return data.map((item) => Recipe.fromJson(item)).toList();
  }

  Future<String> _indir() async {
    final response = await _client
        .get(Uri.parse(jsonUrl))
        .timeout(const Duration(seconds: 10));
    if (response.statusCode != 200) {
      throw Exception('Sunucu hatası: ${response.statusCode}');
    }
    // Türkçe karakterlerin doğru okunması için utf8 decode ediyoruz
    return utf8.decode(response.bodyBytes);
  }

  /// Önce internetten çeker; çevrimdışı kopya varsa onu da tazeler.
  /// İnternet yoksa ve kopya kayıtlıysa kopyayı döner.
  Future<TarifSonucu> fetchRecipes() async {
    try {
      final json = await _indir();
      final tarifler = _coz(json);
      _sonJson = json;
      if (await kayitZamani() != null) await _kaydet(json);
      return TarifSonucu(tarifler);
    } catch (e) {
      final prefs = await SharedPreferences.getInstance();
      final kopya = prefs.getString(_kopyaAnahtari);
      if (kopya != null) return TarifSonucu(_coz(kopya), cevrimdisi: true);
      throw Exception('Tarifler yüklenemedi: $e');
    }
  }

  Future<void> _kaydet(String json) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kopyaAnahtari, json);
    await prefs.setString(_zamanAnahtari, DateTime.now().toIso8601String());
  }

  /// Tüm tarifleri cihaza kaydeder (son indirilen liste yoksa yeniden indirir).
  Future<void> cevrimdisiKaydet() async {
    await _kaydet(_sonJson ?? await _indir());
  }

  Future<void> cevrimdisiSil() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kopyaAnahtari);
    await prefs.remove(_zamanAnahtari);
  }

  /// Çevrimdışı kopyanın kaydedildiği zaman; kopya yoksa null.
  Future<DateTime?> kayitZamani() async {
    final prefs = await SharedPreferences.getInstance();
    final z = prefs.getString(_zamanAnahtari);
    return z == null ? null : DateTime.tryParse(z);
  }
}
