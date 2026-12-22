// Exact curated labels from the original repository, commit 00168f8e2fcd.
enum InteriorStyle {
  traditional('Traditional'),
  transitional('Transitional'),
  scandinavian('Scandinavian'),
  modern('Modern'),
  industrial('Industrial'),
  coastal('Coastal'),
  contemporary('Contemporary'),
  mediterranean('Mediterranean');

  const InteriorStyle(this.apiLabel);
  final String apiLabel;

  static InteriorStyle parse(Object? value) => values.firstWhere(
    (style) => style.apiLabel == value,
    orElse: () => throw const FormatException('Unsupported interior style.'),
  );
}
