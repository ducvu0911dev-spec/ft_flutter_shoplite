// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'product_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

/// @nodoc
mixin _$ProductState {
  ProductStatus get status;
  List<Product> get products;
  List<Category> get categories;
  bool get hasLoadedCatalog;
  bool get isStale;
  String get query;
  String? get selectedCategory;
  AppFailure? get failure;
  bool get hasMore;
  int get nextSkip;
  LoadMoreStatus get loadMoreStatus;
  AppFailure? get loadMoreFailure;
  bool get isRefreshing;
  AppFailure? get refreshFailure;

  /// Create a copy of ProductState
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $ProductStateCopyWith<ProductState> get copyWith =>
      _$ProductStateCopyWithImpl<ProductState>(
        this as ProductState,
        _$identity,
      );

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is ProductState &&
            (identical(other.status, status) || other.status == status) &&
            const DeepCollectionEquality().equals(other.products, products) &&
            const DeepCollectionEquality().equals(
              other.categories,
              categories,
            ) &&
            (identical(other.hasLoadedCatalog, hasLoadedCatalog) ||
                other.hasLoadedCatalog == hasLoadedCatalog) &&
            (identical(other.isStale, isStale) || other.isStale == isStale) &&
            (identical(other.query, query) || other.query == query) &&
            (identical(other.selectedCategory, selectedCategory) ||
                other.selectedCategory == selectedCategory) &&
            (identical(other.failure, failure) || other.failure == failure) &&
            (identical(other.hasMore, hasMore) || other.hasMore == hasMore) &&
            (identical(other.nextSkip, nextSkip) ||
                other.nextSkip == nextSkip) &&
            (identical(other.loadMoreStatus, loadMoreStatus) ||
                other.loadMoreStatus == loadMoreStatus) &&
            (identical(other.loadMoreFailure, loadMoreFailure) ||
                other.loadMoreFailure == loadMoreFailure) &&
            (identical(other.isRefreshing, isRefreshing) ||
                other.isRefreshing == isRefreshing) &&
            (identical(other.refreshFailure, refreshFailure) ||
                other.refreshFailure == refreshFailure));
  }

  @override
  int get hashCode => Object.hash(
    runtimeType,
    status,
    const DeepCollectionEquality().hash(products),
    const DeepCollectionEquality().hash(categories),
    hasLoadedCatalog,
    isStale,
    query,
    selectedCategory,
    failure,
    hasMore,
    nextSkip,
    loadMoreStatus,
    loadMoreFailure,
    isRefreshing,
    refreshFailure,
  );
}

/// @nodoc
abstract mixin class $ProductStateCopyWith<$Res> {
  factory $ProductStateCopyWith(
    ProductState value,
    $Res Function(ProductState) _then,
  ) = _$ProductStateCopyWithImpl;
  @useResult
  $Res call({
    ProductStatus status,
    List<Product> products,
    List<Category> categories,
    bool hasLoadedCatalog,
    bool isStale,
    String query,
    String? selectedCategory,
    AppFailure? failure,
    bool hasMore,
    int nextSkip,
    LoadMoreStatus loadMoreStatus,
    AppFailure? loadMoreFailure,
    bool isRefreshing,
    AppFailure? refreshFailure,
  });
}

/// @nodoc
class _$ProductStateCopyWithImpl<$Res> implements $ProductStateCopyWith<$Res> {
  _$ProductStateCopyWithImpl(this._self, this._then);

  final ProductState _self;
  final $Res Function(ProductState) _then;

  /// Create a copy of ProductState
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? status = null,
    Object? products = null,
    Object? categories = null,
    Object? hasLoadedCatalog = null,
    Object? isStale = null,
    Object? query = null,
    Object? selectedCategory = freezed,
    Object? failure = freezed,
    Object? hasMore = null,
    Object? nextSkip = null,
    Object? loadMoreStatus = null,
    Object? loadMoreFailure = freezed,
    Object? isRefreshing = null,
    Object? refreshFailure = freezed,
  }) {
    return _then(
      _self.copyWith(
        status: null == status
            ? _self.status
            : status // ignore: cast_nullable_to_non_nullable
                  as ProductStatus,
        products: null == products
            ? _self.products
            : products // ignore: cast_nullable_to_non_nullable
                  as List<Product>,
        categories: null == categories
            ? _self.categories
            : categories // ignore: cast_nullable_to_non_nullable
                  as List<Category>,
        hasLoadedCatalog: null == hasLoadedCatalog
            ? _self.hasLoadedCatalog
            : hasLoadedCatalog // ignore: cast_nullable_to_non_nullable
                  as bool,
        isStale: null == isStale
            ? _self.isStale
            : isStale // ignore: cast_nullable_to_non_nullable
                  as bool,
        query: null == query
            ? _self.query
            : query // ignore: cast_nullable_to_non_nullable
                  as String,
        selectedCategory: freezed == selectedCategory
            ? _self.selectedCategory
            : selectedCategory // ignore: cast_nullable_to_non_nullable
                  as String?,
        failure: freezed == failure
            ? _self.failure
            : failure // ignore: cast_nullable_to_non_nullable
                  as AppFailure?,
        hasMore: null == hasMore
            ? _self.hasMore
            : hasMore // ignore: cast_nullable_to_non_nullable
                  as bool,
        nextSkip: null == nextSkip
            ? _self.nextSkip
            : nextSkip // ignore: cast_nullable_to_non_nullable
                  as int,
        loadMoreStatus: null == loadMoreStatus
            ? _self.loadMoreStatus
            : loadMoreStatus // ignore: cast_nullable_to_non_nullable
                  as LoadMoreStatus,
        loadMoreFailure: freezed == loadMoreFailure
            ? _self.loadMoreFailure
            : loadMoreFailure // ignore: cast_nullable_to_non_nullable
                  as AppFailure?,
        isRefreshing: null == isRefreshing
            ? _self.isRefreshing
            : isRefreshing // ignore: cast_nullable_to_non_nullable
                  as bool,
        refreshFailure: freezed == refreshFailure
            ? _self.refreshFailure
            : refreshFailure // ignore: cast_nullable_to_non_nullable
                  as AppFailure?,
      ),
    );
  }
}

/// Adds pattern-matching-related methods to [ProductState].
extension ProductStatePatterns on ProductState {
  /// A variant of `map` that fallback to returning `orElse`.
  ///
  /// It is equivalent to doing:
  /// ```dart
  /// switch (sealedClass) {
  ///   case final Subclass value:
  ///     return ...;
  ///   case _:
  ///     return orElse();
  /// }
  /// ```

  @optionalTypeArgs
  TResult maybeMap<TResult extends Object?>(
    TResult Function(_ProductState value)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _ProductState() when $default != null:
        return $default(_that);
      case _:
        return orElse();
    }
  }

  /// A `switch`-like method, using callbacks.
  ///
  /// Callbacks receives the raw object, upcasted.
  /// It is equivalent to doing:
  /// ```dart
  /// switch (sealedClass) {
  ///   case final Subclass value:
  ///     return ...;
  ///   case final Subclass2 value:
  ///     return ...;
  /// }
  /// ```

  @optionalTypeArgs
  TResult map<TResult extends Object?>(
    TResult Function(_ProductState value) $default,
  ) {
    final _that = this;
    switch (_that) {
      case _ProductState():
        return $default(_that);
      case _:
        throw StateError('Unexpected subclass');
    }
  }

  /// A variant of `map` that fallback to returning `null`.
  ///
  /// It is equivalent to doing:
  /// ```dart
  /// switch (sealedClass) {
  ///   case final Subclass value:
  ///     return ...;
  ///   case _:
  ///     return null;
  /// }
  /// ```

  @optionalTypeArgs
  TResult? mapOrNull<TResult extends Object?>(
    TResult? Function(_ProductState value)? $default,
  ) {
    final _that = this;
    switch (_that) {
      case _ProductState() when $default != null:
        return $default(_that);
      case _:
        return null;
    }
  }

  /// A variant of `when` that fallback to an `orElse` callback.
  ///
  /// It is equivalent to doing:
  /// ```dart
  /// switch (sealedClass) {
  ///   case Subclass(:final field):
  ///     return ...;
  ///   case _:
  ///     return orElse();
  /// }
  /// ```

  @optionalTypeArgs
  TResult maybeWhen<TResult extends Object?>(
    TResult Function(
      ProductStatus status,
      List<Product> products,
      List<Category> categories,
      bool hasLoadedCatalog,
      bool isStale,
      String query,
      String? selectedCategory,
      AppFailure? failure,
      bool hasMore,
      int nextSkip,
      LoadMoreStatus loadMoreStatus,
      AppFailure? loadMoreFailure,
      bool isRefreshing,
      AppFailure? refreshFailure,
    )?
    $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _ProductState() when $default != null:
        return $default(
          _that.status,
          _that.products,
          _that.categories,
          _that.hasLoadedCatalog,
          _that.isStale,
          _that.query,
          _that.selectedCategory,
          _that.failure,
          _that.hasMore,
          _that.nextSkip,
          _that.loadMoreStatus,
          _that.loadMoreFailure,
          _that.isRefreshing,
          _that.refreshFailure,
        );
      case _:
        return orElse();
    }
  }

  /// A `switch`-like method, using callbacks.
  ///
  /// As opposed to `map`, this offers destructuring.
  /// It is equivalent to doing:
  /// ```dart
  /// switch (sealedClass) {
  ///   case Subclass(:final field):
  ///     return ...;
  ///   case Subclass2(:final field2):
  ///     return ...;
  /// }
  /// ```

  @optionalTypeArgs
  TResult when<TResult extends Object?>(
    TResult Function(
      ProductStatus status,
      List<Product> products,
      List<Category> categories,
      bool hasLoadedCatalog,
      bool isStale,
      String query,
      String? selectedCategory,
      AppFailure? failure,
      bool hasMore,
      int nextSkip,
      LoadMoreStatus loadMoreStatus,
      AppFailure? loadMoreFailure,
      bool isRefreshing,
      AppFailure? refreshFailure,
    )
    $default,
  ) {
    final _that = this;
    switch (_that) {
      case _ProductState():
        return $default(
          _that.status,
          _that.products,
          _that.categories,
          _that.hasLoadedCatalog,
          _that.isStale,
          _that.query,
          _that.selectedCategory,
          _that.failure,
          _that.hasMore,
          _that.nextSkip,
          _that.loadMoreStatus,
          _that.loadMoreFailure,
          _that.isRefreshing,
          _that.refreshFailure,
        );
      case _:
        throw StateError('Unexpected subclass');
    }
  }

  /// A variant of `when` that fallback to returning `null`
  ///
  /// It is equivalent to doing:
  /// ```dart
  /// switch (sealedClass) {
  ///   case Subclass(:final field):
  ///     return ...;
  ///   case _:
  ///     return null;
  /// }
  /// ```

  @optionalTypeArgs
  TResult? whenOrNull<TResult extends Object?>(
    TResult? Function(
      ProductStatus status,
      List<Product> products,
      List<Category> categories,
      bool hasLoadedCatalog,
      bool isStale,
      String query,
      String? selectedCategory,
      AppFailure? failure,
      bool hasMore,
      int nextSkip,
      LoadMoreStatus loadMoreStatus,
      AppFailure? loadMoreFailure,
      bool isRefreshing,
      AppFailure? refreshFailure,
    )?
    $default,
  ) {
    final _that = this;
    switch (_that) {
      case _ProductState() when $default != null:
        return $default(
          _that.status,
          _that.products,
          _that.categories,
          _that.hasLoadedCatalog,
          _that.isStale,
          _that.query,
          _that.selectedCategory,
          _that.failure,
          _that.hasMore,
          _that.nextSkip,
          _that.loadMoreStatus,
          _that.loadMoreFailure,
          _that.isRefreshing,
          _that.refreshFailure,
        );
      case _:
        return null;
    }
  }
}

/// @nodoc

class _ProductState extends ProductState {
  const _ProductState({
    this.status = ProductStatus.initial,
    final List<Product> products = const <Product>[],
    final List<Category> categories = const <Category>[],
    this.hasLoadedCatalog = false,
    this.isStale = false,
    this.query = '',
    this.selectedCategory,
    this.failure,
    this.hasMore = false,
    this.nextSkip = 0,
    this.loadMoreStatus = LoadMoreStatus.idle,
    this.loadMoreFailure,
    this.isRefreshing = false,
    this.refreshFailure,
  }) : _products = products,
       _categories = categories,
       super._();

  @override
  @JsonKey()
  final ProductStatus status;
  final List<Product> _products;
  @override
  @JsonKey()
  List<Product> get products {
    if (_products is EqualUnmodifiableListView) return _products;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_products);
  }

  final List<Category> _categories;
  @override
  @JsonKey()
  List<Category> get categories {
    if (_categories is EqualUnmodifiableListView) return _categories;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_categories);
  }

  @override
  @JsonKey()
  final bool hasLoadedCatalog;
  @override
  @JsonKey()
  final bool isStale;
  @override
  @JsonKey()
  final String query;
  @override
  final String? selectedCategory;
  @override
  final AppFailure? failure;
  @override
  @JsonKey()
  final bool hasMore;
  @override
  @JsonKey()
  final int nextSkip;
  @override
  @JsonKey()
  final LoadMoreStatus loadMoreStatus;
  @override
  final AppFailure? loadMoreFailure;
  @override
  @JsonKey()
  final bool isRefreshing;
  @override
  final AppFailure? refreshFailure;

  /// Create a copy of ProductState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$ProductStateCopyWith<_ProductState> get copyWith =>
      __$ProductStateCopyWithImpl<_ProductState>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _ProductState &&
            (identical(other.status, status) || other.status == status) &&
            const DeepCollectionEquality().equals(other._products, _products) &&
            const DeepCollectionEquality().equals(
              other._categories,
              _categories,
            ) &&
            (identical(other.hasLoadedCatalog, hasLoadedCatalog) ||
                other.hasLoadedCatalog == hasLoadedCatalog) &&
            (identical(other.isStale, isStale) || other.isStale == isStale) &&
            (identical(other.query, query) || other.query == query) &&
            (identical(other.selectedCategory, selectedCategory) ||
                other.selectedCategory == selectedCategory) &&
            (identical(other.failure, failure) || other.failure == failure) &&
            (identical(other.hasMore, hasMore) || other.hasMore == hasMore) &&
            (identical(other.nextSkip, nextSkip) ||
                other.nextSkip == nextSkip) &&
            (identical(other.loadMoreStatus, loadMoreStatus) ||
                other.loadMoreStatus == loadMoreStatus) &&
            (identical(other.loadMoreFailure, loadMoreFailure) ||
                other.loadMoreFailure == loadMoreFailure) &&
            (identical(other.isRefreshing, isRefreshing) ||
                other.isRefreshing == isRefreshing) &&
            (identical(other.refreshFailure, refreshFailure) ||
                other.refreshFailure == refreshFailure));
  }

  @override
  int get hashCode => Object.hash(
    runtimeType,
    status,
    const DeepCollectionEquality().hash(_products),
    const DeepCollectionEquality().hash(_categories),
    hasLoadedCatalog,
    isStale,
    query,
    selectedCategory,
    failure,
    hasMore,
    nextSkip,
    loadMoreStatus,
    loadMoreFailure,
    isRefreshing,
    refreshFailure,
  );
}

/// @nodoc
abstract mixin class _$ProductStateCopyWith<$Res>
    implements $ProductStateCopyWith<$Res> {
  factory _$ProductStateCopyWith(
    _ProductState value,
    $Res Function(_ProductState) _then,
  ) = __$ProductStateCopyWithImpl;
  @override
  @useResult
  $Res call({
    ProductStatus status,
    List<Product> products,
    List<Category> categories,
    bool hasLoadedCatalog,
    bool isStale,
    String query,
    String? selectedCategory,
    AppFailure? failure,
    bool hasMore,
    int nextSkip,
    LoadMoreStatus loadMoreStatus,
    AppFailure? loadMoreFailure,
    bool isRefreshing,
    AppFailure? refreshFailure,
  });
}

/// @nodoc
class __$ProductStateCopyWithImpl<$Res>
    implements _$ProductStateCopyWith<$Res> {
  __$ProductStateCopyWithImpl(this._self, this._then);

  final _ProductState _self;
  final $Res Function(_ProductState) _then;

  /// Create a copy of ProductState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? status = null,
    Object? products = null,
    Object? categories = null,
    Object? hasLoadedCatalog = null,
    Object? isStale = null,
    Object? query = null,
    Object? selectedCategory = freezed,
    Object? failure = freezed,
    Object? hasMore = null,
    Object? nextSkip = null,
    Object? loadMoreStatus = null,
    Object? loadMoreFailure = freezed,
    Object? isRefreshing = null,
    Object? refreshFailure = freezed,
  }) {
    return _then(
      _ProductState(
        status: null == status
            ? _self.status
            : status // ignore: cast_nullable_to_non_nullable
                  as ProductStatus,
        products: null == products
            ? _self._products
            : products // ignore: cast_nullable_to_non_nullable
                  as List<Product>,
        categories: null == categories
            ? _self._categories
            : categories // ignore: cast_nullable_to_non_nullable
                  as List<Category>,
        hasLoadedCatalog: null == hasLoadedCatalog
            ? _self.hasLoadedCatalog
            : hasLoadedCatalog // ignore: cast_nullable_to_non_nullable
                  as bool,
        isStale: null == isStale
            ? _self.isStale
            : isStale // ignore: cast_nullable_to_non_nullable
                  as bool,
        query: null == query
            ? _self.query
            : query // ignore: cast_nullable_to_non_nullable
                  as String,
        selectedCategory: freezed == selectedCategory
            ? _self.selectedCategory
            : selectedCategory // ignore: cast_nullable_to_non_nullable
                  as String?,
        failure: freezed == failure
            ? _self.failure
            : failure // ignore: cast_nullable_to_non_nullable
                  as AppFailure?,
        hasMore: null == hasMore
            ? _self.hasMore
            : hasMore // ignore: cast_nullable_to_non_nullable
                  as bool,
        nextSkip: null == nextSkip
            ? _self.nextSkip
            : nextSkip // ignore: cast_nullable_to_non_nullable
                  as int,
        loadMoreStatus: null == loadMoreStatus
            ? _self.loadMoreStatus
            : loadMoreStatus // ignore: cast_nullable_to_non_nullable
                  as LoadMoreStatus,
        loadMoreFailure: freezed == loadMoreFailure
            ? _self.loadMoreFailure
            : loadMoreFailure // ignore: cast_nullable_to_non_nullable
                  as AppFailure?,
        isRefreshing: null == isRefreshing
            ? _self.isRefreshing
            : isRefreshing // ignore: cast_nullable_to_non_nullable
                  as bool,
        refreshFailure: freezed == refreshFailure
            ? _self.refreshFailure
            : refreshFailure // ignore: cast_nullable_to_non_nullable
                  as AppFailure?,
      ),
    );
  }
}
