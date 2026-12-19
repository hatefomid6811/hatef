enum PublicationScope {
  publicMedia('', ''),
  basij('basij', 'بسیج دانش‌آموزی'),
  anjoman('anjoman', 'انجمن اسلامی دانش‌آموزان');

  const PublicationScope(this.slug, this.label);

  final String slug;
  final String label;

  bool get isDedicated => this != PublicationScope.publicMedia;
  String get apiPrefix => isDedicated ? '/api/v1/$slug' : '/api/v1';
}
