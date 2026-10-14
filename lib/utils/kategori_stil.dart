import 'package:flutter/material.dart';

class KategoriStil {
  final IconData ikon;
  final Color renk;

  const KategoriStil(this.ikon, this.renk);
}

const Map<String, KategoriStil> _stiller = {
  'Tatlı': KategoriStil(Icons.cake_rounded, Color(0xFFF6A8C5)),
  'Ana Yemek': KategoriStil(Icons.dinner_dining_rounded, Color(0xFFFFAF91)),
  'Çorba': KategoriStil(Icons.soup_kitchen_rounded, Color(0xFFF3C98B)),
  'Atıştırmalık': KategoriStil(Icons.fastfood_rounded, Color(0xFFA8D5BA)),
  'Kurabiye': KategoriStil(Icons.cookie_rounded, Color(0xFFD9A98A)),
  'Kahvaltı': KategoriStil(Icons.breakfast_dining_rounded, Color(0xFFFFCBA4)),
  'İçecek': KategoriStil(Icons.local_cafe_rounded, Color(0xFFA9CCE3)),
  'Salata': KategoriStil(Icons.eco_rounded, Color(0xFF9AD9C4)),
  'Ekmek': KategoriStil(Icons.bakery_dining_rounded, Color(0xFFFFC94A)),
};

const KategoriStil _varsayilan = KategoriStil(Icons.restaurant_rounded, Color(0xFFC9B6E4));

KategoriStil kategoriStili(String kategori) => _stiller[kategori] ?? _varsayilan;
