import 'dart:async';

sealed class ProductEvent {
  const ProductEvent();
}

final class ProductsStarted extends ProductEvent {
  const ProductsStarted();
}

sealed class ProductRefreshEvent extends ProductEvent {
  const ProductRefreshEvent();
}

sealed class ProductFilterEvent extends ProductRefreshEvent {
  const ProductFilterEvent();
}

final class SearchQueryChanged extends ProductFilterEvent {
  const SearchQueryChanged(this.query);

  final String query;
}

final class CategorySelected extends ProductFilterEvent {
  const CategorySelected(this.slug);

  final String? slug;
}

final class ProductFiltersCleared extends ProductRefreshEvent {
  const ProductFiltersCleared();
}

final class ProductsRetried extends ProductRefreshEvent {
  const ProductsRetried();
}

final class ProductsNextPageRequested extends ProductEvent {
  const ProductsNextPageRequested();
}

final class ProductsRefreshed extends ProductEvent {
  const ProductsRefreshed({this.completion});

  final Completer<void>? completion;
}
