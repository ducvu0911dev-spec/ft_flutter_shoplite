Map<String, dynamic> shop20ProductJson() => {
  'id': 7001,
  'title': 'Desk lamp',
  'description': 'Adjustable desk lamp',
  'category': 'home-decoration',
  'price_minor': 250000,
  'currency': 'VND',
  'rating': 4.5,
  'stock': 12,
  'thumbnail': 'https://example.invalid/lamp.jpg',
  'images': ['https://example.invalid/lamp.jpg'],
  'brand': 'Demo Home',
};

Map<String, dynamic> shop20PageJson() => {
  'items': [shop20ProductJson()],
  'total': 1,
  'offset': 0,
  'limit': 20,
};
