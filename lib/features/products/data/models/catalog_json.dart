// Strict integer decoding prevents generated num.toInt() from truncating
// fractional IDs, pagination metadata or money amounts.
int catalogInteger(Object? value) {
  if (value is! int) {
    throw const FormatException('Expected an integer catalog value.');
  }
  return value;
}

void validateCategorySlug(String slug) {
  if (slug.length > 100 ||
      !RegExp(r'^[a-z0-9]+(?:-[a-z0-9]+)*$').hasMatch(slug)) {
    throw const FormatException('Invalid category slug.');
  }
}
