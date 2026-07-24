String priceTagForCategory(String category) {
  final c = category.toLowerCase();
  if (c.contains('luxury') || c.contains('fine dining')) return '\$\$\$';
  if (c.contains('hotel') || c.contains('resort') || c.contains('restaurant')) {
    return '\$\$';
  }
  return '\$';
}
