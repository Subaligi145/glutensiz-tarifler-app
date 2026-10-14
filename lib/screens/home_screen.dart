import 'package:flutter/material.dart';
import '../main.dart';
import '../models/recipe.dart';
import '../services/recipe_service.dart';
import '../utils/kategori_stil.dart';
import 'recipe_detail_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final RecipeService _service = RecipeService();
  List<Recipe> _tumTarifler = [];
  List<Recipe> _filtreliTarifler = [];
  bool _yukleniyor = true;
  String? _hata;
  bool _sadeceGlutensiz = false;
  String _aramaMetni = '';
  String _seciliKategori = 'Tümü';

  @override
  void initState() {
    super.initState();
    _tarifleriYukle();
  }

  Future<void> _tarifleriYukle() async {
    setState(() {
      _yukleniyor = true;
      _hata = null;
    });
    try {
      final tarifler = await _service.fetchRecipes();
      setState(() {
        _tumTarifler = tarifler;
        _filtreliTarifler = tarifler;
        _yukleniyor = false;
      });
    } catch (e) {
      setState(() {
        _hata = e.toString();
        _yukleniyor = false;
      });
    }
  }

  List<String> get _kategoriler {
    final kategoriler = _tumTarifler.map((t) => t.kategori).toSet().toList()
      ..sort();
    return ['Tümü', ...kategoriler];
  }

  void _filtreUygula() {
    setState(() {
      _filtreliTarifler = _tumTarifler.where((tarif) {
        final glutensizUyumlu = !_sadeceGlutensiz || tarif.glutensiz;
        final kategoriUyumlu =
            _seciliKategori == 'Tümü' || tarif.kategori == _seciliKategori;
        final aramaUyumlu = _aramaMetni.isEmpty ||
            tarif.baslik.toLowerCase().contains(_aramaMetni.toLowerCase());
        return glutensizUyumlu && kategoriUyumlu && aramaUyumlu;
      }).toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              colorScheme.primary.withValues(alpha: 0.12),
              kremArkaPlan,
              kremArkaPlan,
            ],
            stops: const [0.0, 0.4, 1.0],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Glutensiz Tarifler',
                              style: Theme.of(context)
                                  .appBarTheme
                                  .titleTextStyle),
                          Text(
                            '${_tumTarifler.length} lezzetli tarif seni bekliyor',
                            style: TextStyle(
                              color: colorScheme.onSurfaceVariant,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: colorScheme.primary.withValues(alpha: 0.15),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: IconButton(
                        icon: Icon(Icons.refresh_rounded,
                            color: colorScheme.primary),
                        onPressed: _tarifleriYukle,
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                child: TextField(
                  decoration: const InputDecoration(
                    hintText: 'Ne pişirmek istersin?',
                    prefixIcon: Icon(Icons.search_rounded),
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(vertical: 14),
                  ),
                  onChanged: (value) {
                    _aramaMetni = value;
                    _filtreUygula();
                  },
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 40,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  children: [
                    FilterChip(
                      label: const Text('Sadece Glutensiz'),
                      avatar: _sadeceGlutensiz
                          ? Icon(Icons.check_circle,
                              size: 18, color: colorScheme.onPrimary)
                          : null,
                      selected: _sadeceGlutensiz,
                      showCheckmark: false,
                      labelStyle: TextStyle(
                        color: _sadeceGlutensiz
                            ? colorScheme.onPrimary
                            : colorScheme.onSurface,
                        fontWeight: FontWeight.w600,
                      ),
                      onSelected: (secildi) {
                        _sadeceGlutensiz = secildi;
                        _filtreUygula();
                      },
                    ),
                    const SizedBox(width: 8),
                    ..._kategoriler.map((kategori) {
                      final secili = _seciliKategori == kategori;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(kategori),
                          selected: secili,
                          labelStyle: TextStyle(
                            color: secili
                                ? colorScheme.onPrimary
                                : colorScheme.onSurface,
                            fontWeight: FontWeight.w600,
                          ),
                          onSelected: (_) {
                            _seciliKategori = kategori;
                            _filtreUygula();
                          },
                        ),
                      );
                    }),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Expanded(child: _buildBody()),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_yukleniyor) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_hata != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 48, color: Colors.red),
              const SizedBox(height: 8),
              Text('Bir şeyler ters gitti:\n$_hata', textAlign: TextAlign.center),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: _tarifleriYukle,
                child: const Text('Tekrar dene'),
              ),
            ],
          ),
        ),
      );
    }
    if (_filtreliTarifler.isEmpty) {
      return const Center(child: Text('Sonuç bulunamadı'));
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
      itemCount: _filtreliTarifler.length,
      itemBuilder: (context, index) {
        final tarif = _filtreliTarifler[index];
        final stil = kategoriStili(tarif.kategori);
        return Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Material(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => RecipeDetailScreen(recipe: tarif),
                  ),
                );
              },
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: stil.renk.withValues(alpha: 0.10),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: SizedBox(
                        width: 56,
                        height: 56,
                        child: tarif.resim != null
                            ? Image.network(
                                tarif.resim!,
                                fit: BoxFit.cover,
                                loadingBuilder: (context, child, progress) {
                                  if (progress == null) return child;
                                  return _kategoriIkonu(stil);
                                },
                                errorBuilder: (context, error, stackTrace) =>
                                    _kategoriIkonu(stil),
                              )
                            : _kategoriIkonu(stil),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            tarif.baslik,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 15.5,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 10,
                            runSpacing: 4,
                            children: [
                              _mikroEtiket(
                                  Icons.timer_outlined, tarif.sure, stil.renk),
                              _mikroEtiket(Icons.people_outline,
                                  '${tarif.porsiyon} porsiyon', stil.renk),
                            ],
                          ),
                        ],
                      ),
                    ),
                    if (tarif.glutensiz)
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: const Color(0xFF9AD9C4).withValues(alpha: 0.35),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.check_circle_rounded,
                            color: Color(0xFF5FAE8E), size: 20),
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _kategoriIkonu(KategoriStil stil) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            stil.renk.withValues(alpha: 0.85),
            stil.renk,
          ],
        ),
      ),
      child: Icon(stil.ikon, color: Colors.white, size: 28),
    );
  }

  Widget _mikroEtiket(IconData ikon, String metin, Color renk) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(ikon, size: 14, color: Colors.grey.shade500),
        const SizedBox(width: 4),
        Text(metin,
            style: TextStyle(fontSize: 12.5, color: Colors.grey.shade600)),
      ],
    );
  }
}
