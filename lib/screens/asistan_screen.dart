import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../main.dart';
import '../models/recipe.dart';
import '../services/asistan.dart';
import '../utils/kategori_stil.dart';
import 'recipe_detail_screen.dart';

class _Mesaj {
  final bool kullanici;
  final String metin;
  final AsistanCevabi? cevap;
  _Mesaj.kullanici(this.metin)
      : kullanici = true,
        cevap = null;
  _Mesaj.asistan(AsistanCevabi c)
      : kullanici = false,
        metin = c.metin,
        cevap = c;
}

/// Cihazda çalışan, ücretsiz "Mutfak Asistanı" sohbet ekranı.
class AsistanScreen extends StatefulWidget {
  final List<Recipe> tarifler;

  /// Bir tarifin içinden açıldıysa o tarif; "bunu vegan yap" gibi
  /// isteklerde varsayılan olarak bu tarif kullanılır.
  final Recipe? baglam;

  const AsistanScreen({super.key, required this.tarifler, this.baglam});

  @override
  State<AsistanScreen> createState() => _AsistanScreenState();
}

class _AsistanScreenState extends State<AsistanScreen> {
  late final TarifAsistani _asistan = TarifAsistani(widget.tarifler);
  final _mesajlar = <_Mesaj>[];
  final _girdi = TextEditingController();
  final _kaydirma = ScrollController();
  final _odak = FocusNode();
  Recipe? _baglam;
  bool _yaziyor = false;

  @override
  void initState() {
    super.initState();
    _baglam = widget.baglam;
    _mesajlar.add(_Mesaj.asistan(_baglam == null
        ? _asistan.cevapla('merhaba')
        : AsistanCevabi(
            '“${_baglam!.baslik}” hakkında ne istersin? Tarifi senin için değiştirebilirim 👇',
            oneriler: [
              'Bu tarifi yumurtasız yap',
              'Bunu vegan yap',
              '${_baglam!.porsiyon * 2} kişilik yap',
              'Daha az şekerli yap',
              'Sütsüz yap',
            ],
          )));
  }

  @override
  void dispose() {
    _girdi.dispose();
    _kaydirma.dispose();
    _odak.dispose();
    super.dispose();
  }

  Future<void> _gonder(String metin) async {
    metin = metin.trim();
    if (metin.isEmpty || _yaziyor) return;
    _girdi.clear();
    setState(() {
      _mesajlar.add(_Mesaj.kullanici(metin));
      _yaziyor = true;
    });
    _asagiKaydir();

    final cevap = _asistan.cevapla(metin, baglam: _baglam);
    // Kısa bir "yazıyor" süresi sohbeti doğal hissettirir; cevap zaten hazır.
    await Future.delayed(Duration(milliseconds: 450 + min(cevap.metin.length * 3, 650)));
    if (!mounted) return;
    setState(() {
      _yaziyor = false;
      _mesajlar.add(_Mesaj.asistan(cevap));
      // Tek bir tarif hakkında konuşuluyorsa sonraki "bunu..." istekleri ona gitsin.
      if (cevap.tarifler.length == 1) _baglam = cevap.tarifler.first;
    });
    _asagiKaydir();
  }

  void _asagiKaydir() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_kaydirma.hasClients) return;
      _kaydirma.animateTo(
        _kaydirma.position.maxScrollExtent + 200,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final renk = Theme.of(context).colorScheme;
    final sonOneriler = _yaziyor || _mesajlar.last.kullanici
        ? const <String>[]
        : _mesajlar.last.cevap?.oneriler ?? const <String>[];

    return Scaffold(
      backgroundColor: kremArkaPlan,
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(
          children: [
            const _AsistanAvatari(boyut: 40),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Mutfak Asistanı',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: renk.onSurface)),
                  Text(
                    _yaziyor ? 'yazıyor…' : 'çevrimiçi · internetsiz de çalışır',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: _yaziyor ? renk.primary : renk.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          AnimatedSize(
            duration: const Duration(milliseconds: 250),
            child: _baglam == null ? const SizedBox(width: double.infinity) : _baglamSeridi(renk),
          ),
          Expanded(
            child: ListView.builder(
              controller: _kaydirma,
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
              itemCount: _mesajlar.length + (_yaziyor ? 1 : 0),
              itemBuilder: (context, i) {
                if (i == _mesajlar.length) return const _Belirme(child: _YaziyorBalonu());
                final m = _mesajlar[i];
                return _Belirme(
                  key: ValueKey(i),
                  sagdan: m.kullanici,
                  child: m.kullanici ? _kullaniciBalonu(m.metin, renk) : _asistanBalonu(m.cevap!, renk),
                );
              },
            ),
          ),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            child: sonOneriler.isEmpty
                ? const SizedBox.shrink()
                : SizedBox(
                    key: ValueKey(sonOneriler.join()),
                    height: 46,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      itemCount: sonOneriler.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 8),
                      itemBuilder: (_, i) => ActionChip(
                        label: Text(sonOneriler[i],
                            style: TextStyle(color: renk.onSurface, fontWeight: FontWeight.w700)),
                        backgroundColor: Colors.white,
                        side: BorderSide(color: renk.primary.withValues(alpha: 0.6)),
                        onPressed: () => _gonder(sonOneriler[i]),
                      ),
                    ),
                  ),
          ),
          _girdiAlani(renk),
        ],
      ),
    );
  }

  Widget _baglamSeridi(ColorScheme renk) {
    final stil = kategoriStili(_baglam!.kategori);
    return Container(
      margin: const EdgeInsets.fromLTRB(14, 4, 14, 0),
      padding: const EdgeInsets.fromLTRB(12, 6, 4, 6),
      decoration: BoxDecoration(
        color: stil.renk.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(stil.ikon, size: 18, color: stil.renk),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Konu: ${_baglam!.baslik}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
            ),
          ),
          IconButton(
            tooltip: 'Konuyu kapat',
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.close_rounded, size: 18),
            onPressed: () => setState(() => _baglam = null),
          ),
        ],
      ),
    );
  }

  Widget _kullaniciBalonu(String metin, ColorScheme renk) {
    return Align(
      alignment: Alignment.centerRight,
      child: Container(
        margin: const EdgeInsets.only(left: 60, bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
        decoration: BoxDecoration(
          color: renk.primary,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(20),
            topRight: Radius.circular(20),
            bottomLeft: Radius.circular(20),
            bottomRight: Radius.circular(6),
          ),
        ),
        child: Text(metin, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
      ),
    );
  }

  Widget _asistanBalonu(AsistanCevabi c, ColorScheme renk) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12, right: 24),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          const _AsistanAvatari(boyut: 30),
          const SizedBox(width: 8),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(20),
                      topRight: Radius.circular(20),
                      bottomRight: Radius.circular(20),
                      bottomLeft: Radius.circular(6),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: renk.primary.withValues(alpha: 0.12),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Text(c.metin, style: const TextStyle(fontSize: 15, height: 1.4)),
                ),
                if (c.yeniMalzemeler != null) ...[
                  const SizedBox(height: 8),
                  _MalzemeKarti(malzemeler: c.yeniMalzemeler!),
                ],
                for (final t in c.tarifler) ...[
                  const SizedBox(height: 8),
                  _tarifKarti(t),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _tarifKarti(Recipe t) {
    final stil = kategoriStili(t.kategori);
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => RecipeDetailScreen(recipe: t, tumTarifler: widget.tarifler)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(
                  width: 52,
                  height: 52,
                  child: t.resim == null
                      ? ColoredBox(color: stil.renk, child: Icon(stil.ikon, color: Colors.white))
                      : Image.network(
                          t.resim!,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) =>
                              ColoredBox(color: stil.renk, child: Icon(stil.ikon, color: Colors.white)),
                        ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(t.baslik,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                    const SizedBox(height: 2),
                    Text('${t.kategori} · ${t.sure} · ${t.porsiyon} kişilik',
                        style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: Colors.grey.shade400),
            ],
          ),
        ),
      ),
    );
  }

  Widget _girdiAlani(ColorScheme renk) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 8, 14, 10),
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: _girdi,
                focusNode: _odak,
                textInputAction: TextInputAction.send,
                textCapitalization: TextCapitalization.sentences,
                onSubmitted: (s) {
                  _gonder(s);
                  _odak.requestFocus();
                },
                decoration: InputDecoration(
                  hintText: _baglam == null ? 'Bir şey sor…' : 'Ör. “bunu yumurtasız yap”',
                  contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                ),
              ),
            ),
            const SizedBox(width: 8),
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: _girdi,
              builder: (_, deger, __) {
                final aktif = deger.text.trim().isNotEmpty && !_yaziyor;
                return AnimatedScale(
                  scale: aktif ? 1 : 0.85,
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeOutBack,
                  child: Material(
                    color: aktif ? renk.primary : renk.surfaceContainerHigh,
                    shape: const CircleBorder(),
                    child: IconButton(
                      tooltip: 'Gönder',
                      icon: const Icon(Icons.arrow_upward_rounded),
                      onPressed: aktif ? () => _gonder(_girdi.text) : null,
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _AsistanAvatari extends StatelessWidget {
  final double boyut;
  const _AsistanAvatari({required this.boyut});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: boyut,
      height: boyut,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFF7C66A), Color(0xFF2E9E6B)],
        ),
      ),
      alignment: Alignment.center,
      child: Text('🌾', style: TextStyle(fontSize: boyut * 0.5)),
    );
  }
}

/// Uyarlanmış malzeme listesi: işaretlenebilir ve tek dokunuşla kopyalanabilir.
class _MalzemeKarti extends StatefulWidget {
  final List<String> malzemeler;
  const _MalzemeKarti({required this.malzemeler});

  @override
  State<_MalzemeKarti> createState() => _MalzemeKartiState();
}

class _MalzemeKartiState extends State<_MalzemeKarti> {
  final _isaretli = <int>{};

  @override
  Widget build(BuildContext context) {
    final renk = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 6, 8),
      decoration: BoxDecoration(
        color: const Color(0xFFF3FBF6),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFF2E9E6B).withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.auto_fix_high_rounded, size: 18, color: Color(0xFF2E9E6B)),
              const SizedBox(width: 6),
              const Expanded(
                child: Text('Uyarlanmış malzemeler',
                    style: TextStyle(fontWeight: FontWeight.w800, color: Color(0xFF1F7A52))),
              ),
              IconButton(
                tooltip: 'Kopyala',
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.copy_rounded, size: 18),
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: widget.malzemeler.map((m) => '• $m').join('\n')));
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Malzeme listesi kopyalandı'), duration: Duration(seconds: 2)),
                  );
                },
              ),
            ],
          ),
          for (var i = 0; i < widget.malzemeler.length; i++)
            InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: () => setState(() => _isaretli.contains(i) ? _isaretli.remove(i) : _isaretli.add(i)),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 200),
                      transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
                      child: Icon(
                        _isaretli.contains(i) ? Icons.check_circle_rounded : Icons.circle_outlined,
                        key: ValueKey(_isaretli.contains(i)),
                        size: 18,
                        color: _isaretli.contains(i) ? const Color(0xFF2E9E6B) : renk.outline,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: AnimatedDefaultTextStyle(
                        duration: const Duration(milliseconds: 200),
                        style: TextStyle(
                          fontSize: 14,
                          height: 1.3,
                          color: _isaretli.contains(i) ? Colors.grey.shade500 : Colors.black87,
                          decoration: _isaretli.contains(i) ? TextDecoration.lineThrough : null,
                          fontFamily: DefaultTextStyle.of(context).style.fontFamily,
                        ),
                        child: Text(widget.malzemeler[i]),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Mesajların kayarak ve yaylanarak belirmesi.
class _Belirme extends StatelessWidget {
  final Widget child;
  final bool sagdan;
  const _Belirme({super.key, required this.child, this.sagdan = false});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeOutBack,
      child: child,
      builder: (_, t, c) => Opacity(
        opacity: t.clamp(0.0, 1.0),
        child: Transform.translate(
          offset: Offset((sagdan ? 24 : -24) * (1 - t), 14 * (1 - t)),
          child: c,
        ),
      ),
    );
  }
}

/// Üç zıplayan nokta.
class _YaziyorBalonu extends StatefulWidget {
  const _YaziyorBalonu();

  @override
  State<_YaziyorBalonu> createState() => _YaziyorBalonuState();
}

class _YaziyorBalonuState extends State<_YaziyorBalonu> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final renk = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          const _AsistanAvatari(boyut: 30),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
            child: AnimatedBuilder(
              animation: _c,
              builder: (_, __) => Row(
                mainAxisSize: MainAxisSize.min,
                children: List.generate(3, (i) {
                  final faz = (_c.value - i * 0.18) % 1.0;
                  final y = faz < 0.5 ? sin(faz * 2 * pi) : 0.0;
                  return Container(
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    child: Transform.translate(
                      offset: Offset(0, -6 * y),
                      child: Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: renk.primary.withValues(alpha: 0.5 + 0.5 * y),
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
