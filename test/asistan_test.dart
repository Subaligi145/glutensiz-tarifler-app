import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:glutensiz_tarifler/models/recipe.dart';
import 'package:glutensiz_tarifler/services/asistan.dart';

void main() {
  final tarifler = (jsonDecode(File('web/tarifler.json').readAsStringSync()) as List)
      .map((e) => Recipe.fromJson(e))
      .toList();
  final asistan = TarifAsistani(tarifler, rastgele: Random(1));
  final kek = tarifler.firstWhere((t) => t.id == 1); // Glutensiz Mısır Unlu Kek, 6 kişilik

  test('ölçüler çarpılır', () {
    expect(TarifAsistani.olcuCarp('1/2 su bardağı süt', 2), '1 su bardağı süt');
    expect(TarifAsistani.olcuCarp('3 yumurta', 0.5), '1 1/2 yumurta');
    expect(TarifAsistani.olcuCarp('1.5 su bardağı pirinç unu', 2), '3 su bardağı pirinç unu');
    expect(TarifAsistani.olcuCarp('2-3 diş sarımsak', 2), '4-6 diş sarımsak');
    expect(TarifAsistani.olcuCarp('tuz, karabiber', 2), 'tuz, karabiber');
  });

  test('süre dakikaya çevrilir', () {
    expect(TarifAsistani.sureDakika('1 saat 15 dk'), 75);
    expect(TarifAsistani.sureDakika('30 dk'), 30);
  });

  test('porsiyon ayarı', () {
    final c = asistan.cevapla('bunu 3 kişilik yap', baglam: kek);
    expect(c.yeniMalzemeler, isNotNull);
    expect(c.yeniMalzemeler!.first, '1 su bardağı mısır unu');
  });

  test('yumurtasız dönüşüm', () {
    final c = asistan.cevapla('Bu tarifi yumurtasız yap', baglam: kek);
    expect(c.yeniMalzemeler!.join(' '), contains('keten tohumu'));
    expect(c.yeniMalzemeler!.join(' '), isNot(contains('3 yumurta')));
  });

  test('vegan dönüşüm bal ve tereyağını değiştirir', () {
    final t = tarifler.firstWhere(
        (t) => t.malzemeler.any((m) => m.contains('tereyağı')) && t.malzemeler.any((m) => m.contains(' bal')));
    final c = asistan.cevapla('vegan yap', baglam: t);
    final yeni = c.yeniMalzemeler!.join(' | ');
    expect(yeni, contains('hindistan cevizi yağı'));
    expect(yeni, contains('akçaağaç'));
    expect(yeni, isNot(contains('yumurta |')));
  });

  test('az şekerli', () {
    final c = asistan.cevapla('daha az şekerli olsun', baglam: kek);
    expect(c.yeniMalzemeler!.join(' '), contains('2/3 su bardağı şeker'));
  });

  test('ikame sorusu', () {
    final c = asistan.cevapla('Tereyağı yerine ne kullanabilirim?');
    expect(c.metin, contains('hindistan cevizi'));
  });

  test('gluten sorusu', () {
    expect(asistan.cevapla('bulgur glutenli mi').metin, startsWith('⛔'));
    expect(asistan.cevapla('Pirinç unu glutenli mi?').metin, startsWith('✅'));
    expect(asistan.cevapla('yulaf yiyebilir miyim').metin, startsWith('⚠️'));
  });

  test('eldeki malzemelerle', () {
    final c = asistan.cevapla('Elimde patates ve yumurta var');
    expect(c.tarifler, isNotEmpty);
    expect(c.tarifler.first.malzemeler.join(' ').toLowerCase(), contains('patates'));
  });

  test('süre + kategori filtresi', () {
    final c = asistan.cevapla('20 dakikada yapabileceğim bir tatlı öner');
    expect(c.tarifler, isNotEmpty);
    for (final t in c.tarifler) {
      expect(t.kategori, 'Tatlı');
      expect(TarifAsistani.sureDakika(t.sure), lessThanOrEqualTo(20));
    }
  });

  test('içermeyen filtre', () {
    final c = asistan.cevapla('yumurta içermeyen tarifler');
    expect(c.tarifler, isNotEmpty);
    for (final t in c.tarifler) {
      expect(t.malzemeler.join(' ').toLowerCase(), isNot(contains('yumurta')));
    }
  });

  test('tarif adıyla soru', () {
    final c = asistan.cevapla('mısır unlu kek kaç kişilik');
    expect(c.tarifler.first.id, 1);
  });

  test('anlaşılmayan soru çökmez', () {
    expect(asistan.cevapla('qwzx').oneriler, isNotEmpty);
    expect(asistan.cevapla('   ').metin, contains('Merhaba'));
  });

  test('örnek cevaplar (göz kontrolü)', () {
    for (final s in [
      'Elimde patates ve soğan var',
      'Yumurta yerine ne kullanabilirim?',
      'Bana bir çorba öner',
      'süt yerine ne koyarım',
    ]) {
      final c = asistan.cevapla(s);
      // ignore: avoid_print
      print('S: $s\nC: ${c.metin}\n  -> ${c.tarifler.map((t) => t.baslik).join(', ')}\n');
    }
    final c = asistan.cevapla('bunu vegan ve 2 kişilik yap', baglam: kek);
    // ignore: avoid_print
    print('${c.metin}\n${c.yeniMalzemeler!.join('\n')}');
    expect(c.yeniMalzemeler!.join(' '), contains('keten'));
    expect(c.yeniMalzemeler!.first, startsWith('2/3'));
  });
}
