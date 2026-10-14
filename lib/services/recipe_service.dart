import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/recipe.dart';

class RecipeService {
  // BURAYI KENDİ GITHUB RAW LİNKİNLE DEĞİŞTİR
  // Örnek: https://raw.githubusercontent.com/kullaniciadi/repo-adi/main/tarifler.json
  static const String jsonUrl =
      'https://raw.githubusercontent.com/Subaligi145/Glutensiz-/refs/heads/main/tarifler.json';

  Future<List<Recipe>> fetchRecipes() async {
    try {
      final response = await http
          .get(Uri.parse(jsonUrl))
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        // Türkçe karakterlerin doğru okunması için utf8 decode ediyoruz
        final decodedBody = utf8.decode(response.bodyBytes);
        final List<dynamic> data = jsonDecode(decodedBody);
        return data.map((item) => Recipe.fromJson(item)).toList();
      } else {
        throw Exception('Sunucu hatası: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Tarifler yüklenemedi: $e');
    }
  }
}
