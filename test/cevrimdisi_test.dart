import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:glutensiz_tarifler/services/recipe_service.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _tarifler = [
  {
    'id': 1,
    'baslik': 'Mısır Unlu Kek',
    'kategori': 'Tatlı',
    'etiketler': ['glutensiz'],
    'sure': '45 dk',
    'porsiyon': 6,
    'malzemeler': ['mısır unu'],
    'adimlar': ['karıştır'],
  },
];

RecipeService _internetli() => RecipeService(
  client: MockClient(
    (_) async => http.Response.bytes(utf8.encode(jsonEncode(_tarifler)), 200),
  ),
);

RecipeService _internetsiz() =>
    RecipeService(client: MockClient((_) async => throw Exception('ağ yok')));

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('kopya yoksa internetsiz açılış hata verir', () async {
    expect(_internetsiz().fetchRecipes(), throwsException);
  });

  test('kaydedilen kopya internetsiz açılır', () async {
    final servis = _internetli();
    final sonuc = await servis.fetchRecipes();
    expect(sonuc.cevrimdisi, isFalse);
    await servis.cevrimdisiKaydet();
    expect(await servis.kayitZamani(), isNotNull);

    final cevrimdisi = await _internetsiz().fetchRecipes();
    expect(cevrimdisi.cevrimdisi, isTrue);
    expect(cevrimdisi.tarifler.single.baslik, 'Mısır Unlu Kek');
  });

  test('silinen kopya bir daha kullanılmaz', () async {
    final servis = _internetli();
    await servis.cevrimdisiKaydet();
    await servis.cevrimdisiSil();
    expect(await servis.kayitZamani(), isNull);
    expect(_internetsiz().fetchRecipes(), throwsException);
  });
}
