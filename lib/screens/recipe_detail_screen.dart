import 'package:flutter/material.dart';
import '../main.dart';
import '../models/recipe.dart';
import '../utils/kategori_stil.dart';
import 'asistan_screen.dart';

class RecipeDetailScreen extends StatelessWidget {
  final Recipe recipe;

  /// Asistanın diğer tarifleri de önerebilmesi için tüm liste.
  final List<Recipe> tumTarifler;

  const RecipeDetailScreen({super.key, required this.recipe, this.tumTarifler = const []});

  @override
  Widget build(BuildContext context) {
    final stil = kategoriStili(recipe.kategori);
    return Scaffold(
      backgroundColor: kremArkaPlan,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => AsistanScreen(
              tarifler: tumTarifler.isEmpty ? [recipe] : tumTarifler,
              baglam: recipe,
            ),
          ),
        ),
        backgroundColor: const Color(0xFF2E9E6B),
        foregroundColor: Colors.white,
        icon: const Text('🌾', style: TextStyle(fontSize: 18)),
        label: const Text('Tarifi uyarla', style: TextStyle(fontWeight: FontWeight.w700)),
      ),
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 200,
            pinned: true,
            backgroundColor: stil.renk,
            foregroundColor: Colors.white,
            flexibleSpace: FlexibleSpaceBar(
              titlePadding: const EdgeInsetsDirectional.only(
                  start: 20, bottom: 16, end: 60),
              title: Text(
                recipe.baslik,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              background: Stack(
                fit: StackFit.expand,
                children: [
                  if (recipe.resim != null)
                    Image.network(
                      recipe.resim!,
                      fit: BoxFit.cover,
                      loadingBuilder: (context, child, progress) {
                        if (progress == null) return child;
                        return _kategoriArkaPlani(stil);
                      },
                      errorBuilder: (context, error, stackTrace) =>
                          _kategoriArkaPlani(stil),
                    )
                  else
                    _kategoriArkaPlani(stil),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withValues(alpha: 0.05),
                          Colors.black.withValues(alpha: 0.55),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: [
                        BoxShadow(
                          color: stil.renk.withValues(alpha: 0.10),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        _bilgiRozeti(Icons.timer_outlined, recipe.sure, stil.renk),
                        _dikeyAyrac(),
                        _bilgiRozeti(Icons.people_outline,
                            '${recipe.porsiyon} porsiyon', stil.renk),
                        _dikeyAyrac(),
                        _bilgiRozeti(
                            Icons.restaurant_menu_rounded, recipe.kategori, stil.renk),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: recipe.etiketler
                        .map((etiket) => Chip(
                              label: Text(etiket),
                              avatar: etiket == 'glutensiz'
                                  ? const Icon(Icons.check_circle_rounded,
                                      size: 16, color: Color(0xFF5FAE8E))
                                  : null,
                              backgroundColor: etiket == 'glutensiz'
                                  ? const Color(0xFF9AD9C4).withValues(alpha: 0.35)
                                  : const Color(0xFFFFE0EC),
                              labelStyle: TextStyle(
                                color: etiket == 'glutensiz'
                                    ? const Color(0xFF3E8368)
                                    : const Color(0xFFC2618B),
                                fontWeight: FontWeight.w600,
                              ),
                              side: BorderSide.none,
                            ))
                        .toList(),
                  ),
                  const SizedBox(height: 28),
                  _bolumBasligi(
                      Icons.shopping_basket_rounded, 'Malzemeler', stil.renk),
                  const SizedBox(height: 10),
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: [
                        BoxShadow(
                          color: stil.renk.withValues(alpha: 0.08),
                          blurRadius: 14,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 16),
                    child: Column(
                      children: recipe.malzemeler
                          .map((m) => Padding(
                                padding: const EdgeInsets.symmetric(vertical: 8),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 8,
                                      height: 8,
                                      decoration: BoxDecoration(
                                        color: stil.renk,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                        child: Text(m,
                                            style: const TextStyle(fontSize: 14.5))),
                                  ],
                                ),
                              ))
                          .toList(),
                    ),
                  ),
                  const SizedBox(height: 28),
                  _bolumBasligi(Icons.menu_book_rounded, 'Hazırlanışı', stil.renk),
                  const SizedBox(height: 10),
                  ...recipe.adimlar.asMap().entries.map((entry) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [
                              BoxShadow(
                                color: stil.renk.withValues(alpha: 0.06),
                                blurRadius: 10,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          padding: const EdgeInsets.all(14),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 26,
                                height: 26,
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [
                                      stil.renk.withValues(alpha: 0.85),
                                      stil.renk,
                                    ],
                                  ),
                                  shape: BoxShape.circle,
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  '${entry.key + 1}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(entry.value,
                                    style: const TextStyle(
                                        fontSize: 14.5, height: 1.4)),
                              ),
                            ],
                          ),
                        ),
                      )),
                  const SizedBox(height: 8),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _kategoriArkaPlani(KategoriStil stil) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [stil.renk.withValues(alpha: 0.85), stil.renk],
        ),
      ),
      child: Center(
        child: Icon(stil.ikon,
            size: 84, color: Colors.white.withValues(alpha: 0.35)),
      ),
    );
  }

  Widget _bolumBasligi(IconData ikon, String metin, Color renk) {
    return Row(
      children: [
        Icon(ikon, color: renk, size: 20),
        const SizedBox(width: 8),
        Text(metin,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
      ],
    );
  }

  Widget _bilgiRozeti(IconData ikon, String metin, Color renk) {
    return Expanded(
      child: Column(
        children: [
          Icon(ikon, color: renk, size: 20),
          const SizedBox(height: 4),
          Text(
            metin,
            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _dikeyAyrac() {
    return Container(
      width: 1,
      height: 32,
      color: Colors.grey.shade200,
    );
  }
}
