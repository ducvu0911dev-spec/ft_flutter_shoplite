// Fixed catalog payloads for tests without filesystem access.
const productPageJsonFixture = r'''
{
  "items": [
    {
      "id": 7001,
      "title": "Desk lamp",
      "description": "Adjustable desk lamp",
      "category": "home-decoration",
      "price_minor": 250000,
      "currency": "VND",
      "rating": 4.5,
      "stock": 12,
      "thumbnail": "https://placehold.co/600x400?text=Product-7001",
      "images": [
        "https://placehold.co/600x400?text=Product-7001"
      ],
      "brand": null
    }
  ],
  "total": 2,
  "limit": 1,
  "offset": 0
}
''';

const categoriesJsonFixture = r'''
[
  {
    "slug": "home-decoration",
    "name": "Home Decoration"
  },
  {
    "slug": "smartphones",
    "name": "Smartphones"
  },
  {
    "slug": "sports",
    "name": "Sports"
  }
]
''';
