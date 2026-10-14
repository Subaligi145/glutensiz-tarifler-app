class Recipe {
  final int id;
  final String baslik;
  final String kategori;
  final List<String> etiketler;
  final String sure;
  final int porsiyon;
  final List<String> malzemeler;
  final List<String> adimlar;
  final String? resim;

  Recipe({
    required this.id,
    required this.baslik,
    required this.kategori,
    required this.etiketler,
    required this.sure,
    required this.porsiyon,
    required this.malzemeler,
    required this.adimlar,
    this.resim,
  });

  factory Recipe.fromJson(Map<String, dynamic> json) {
    return Recipe(
      id: json['id'],
      baslik: json['baslik'] ?? '',
      kategori: json['kategori'] ?? '',
      etiketler: List<String>.from(json['etiketler'] ?? []),
      sure: json['sure'] ?? '',
      porsiyon: json['porsiyon'] ?? 1,
      malzemeler: List<String>.from(json['malzemeler'] ?? []),
      adimlar: List<String>.from(json['adimlar'] ?? []),
      resim: json['resim'],
    );
  }

  bool get glutensiz => etiketler.contains('glutensiz');
}
