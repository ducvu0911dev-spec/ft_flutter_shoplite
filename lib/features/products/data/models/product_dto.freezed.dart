// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'product_dto.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

/// @nodoc
mixin _$ProductDto {
  @JsonKey(fromJson: catalogInteger)
  int get id;
  String get title;
  String get description;
  String get category;
  @JsonKey(name: 'price_minor', fromJson: catalogInteger)
  int get priceMinor;
  String get currency;
  double get rating;
  @JsonKey(fromJson: catalogInteger)
  int get stock;
  String get thumbnail;
  List<String> get images;
  String? get brand;

  /// Create a copy of ProductDto
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $ProductDtoCopyWith<ProductDto> get copyWith =>
      _$ProductDtoCopyWithImpl<ProductDto>(this as ProductDto, _$identity);

  /// Serializes this ProductDto to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is ProductDto &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.title, title) || other.title == title) &&
            (identical(other.description, description) ||
                other.description == description) &&
            (identical(other.category, category) ||
                other.category == category) &&
            (identical(other.priceMinor, priceMinor) ||
                other.priceMinor == priceMinor) &&
            (identical(other.currency, currency) ||
                other.currency == currency) &&
            (identical(other.rating, rating) || other.rating == rating) &&
            (identical(other.stock, stock) || other.stock == stock) &&
            (identical(other.thumbnail, thumbnail) ||
                other.thumbnail == thumbnail) &&
            const DeepCollectionEquality().equals(other.images, images) &&
            (identical(other.brand, brand) || other.brand == brand));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
    runtimeType,
    id,
    title,
    description,
    category,
    priceMinor,
    currency,
    rating,
    stock,
    thumbnail,
    const DeepCollectionEquality().hash(images),
    brand,
  );

  @override
  String toString() {
    return 'ProductDto(id: $id, title: $title, description: $description, category: $category, priceMinor: $priceMinor, currency: $currency, rating: $rating, stock: $stock, thumbnail: $thumbnail, images: $images, brand: $brand)';
  }
}

/// @nodoc
abstract mixin class $ProductDtoCopyWith<$Res> {
  factory $ProductDtoCopyWith(
    ProductDto value,
    $Res Function(ProductDto) _then,
  ) = _$ProductDtoCopyWithImpl;
  @useResult
  $Res call({
    @JsonKey(fromJson: catalogInteger) int id,
    String title,
    String description,
    String category,
    @JsonKey(name: 'price_minor', fromJson: catalogInteger) int priceMinor,
    String currency,
    double rating,
    @JsonKey(fromJson: catalogInteger) int stock,
    String thumbnail,
    List<String> images,
    String? brand,
  });
}

/// @nodoc
class _$ProductDtoCopyWithImpl<$Res> implements $ProductDtoCopyWith<$Res> {
  _$ProductDtoCopyWithImpl(this._self, this._then);

  final ProductDto _self;
  final $Res Function(ProductDto) _then;

  /// Create a copy of ProductDto
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? title = null,
    Object? description = null,
    Object? category = null,
    Object? priceMinor = null,
    Object? currency = null,
    Object? rating = null,
    Object? stock = null,
    Object? thumbnail = null,
    Object? images = null,
    Object? brand = freezed,
  }) {
    return _then(
      _self.copyWith(
        id: null == id
            ? _self.id
            : id // ignore: cast_nullable_to_non_nullable
                  as int,
        title: null == title
            ? _self.title
            : title // ignore: cast_nullable_to_non_nullable
                  as String,
        description: null == description
            ? _self.description
            : description // ignore: cast_nullable_to_non_nullable
                  as String,
        category: null == category
            ? _self.category
            : category // ignore: cast_nullable_to_non_nullable
                  as String,
        priceMinor: null == priceMinor
            ? _self.priceMinor
            : priceMinor // ignore: cast_nullable_to_non_nullable
                  as int,
        currency: null == currency
            ? _self.currency
            : currency // ignore: cast_nullable_to_non_nullable
                  as String,
        rating: null == rating
            ? _self.rating
            : rating // ignore: cast_nullable_to_non_nullable
                  as double,
        stock: null == stock
            ? _self.stock
            : stock // ignore: cast_nullable_to_non_nullable
                  as int,
        thumbnail: null == thumbnail
            ? _self.thumbnail
            : thumbnail // ignore: cast_nullable_to_non_nullable
                  as String,
        images: null == images
            ? _self.images
            : images // ignore: cast_nullable_to_non_nullable
                  as List<String>,
        brand: freezed == brand
            ? _self.brand
            : brand // ignore: cast_nullable_to_non_nullable
                  as String?,
      ),
    );
  }
}

/// Adds pattern-matching-related methods to [ProductDto].
extension ProductDtoPatterns on ProductDto {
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
    TResult Function(_ProductDto value)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _ProductDto() when $default != null:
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
    TResult Function(_ProductDto value) $default,
  ) {
    final _that = this;
    switch (_that) {
      case _ProductDto():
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
    TResult? Function(_ProductDto value)? $default,
  ) {
    final _that = this;
    switch (_that) {
      case _ProductDto() when $default != null:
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
      @JsonKey(fromJson: catalogInteger) int id,
      String title,
      String description,
      String category,
      @JsonKey(name: 'price_minor', fromJson: catalogInteger) int priceMinor,
      String currency,
      double rating,
      @JsonKey(fromJson: catalogInteger) int stock,
      String thumbnail,
      List<String> images,
      String? brand,
    )?
    $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _ProductDto() when $default != null:
        return $default(
          _that.id,
          _that.title,
          _that.description,
          _that.category,
          _that.priceMinor,
          _that.currency,
          _that.rating,
          _that.stock,
          _that.thumbnail,
          _that.images,
          _that.brand,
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
      @JsonKey(fromJson: catalogInteger) int id,
      String title,
      String description,
      String category,
      @JsonKey(name: 'price_minor', fromJson: catalogInteger) int priceMinor,
      String currency,
      double rating,
      @JsonKey(fromJson: catalogInteger) int stock,
      String thumbnail,
      List<String> images,
      String? brand,
    )
    $default,
  ) {
    final _that = this;
    switch (_that) {
      case _ProductDto():
        return $default(
          _that.id,
          _that.title,
          _that.description,
          _that.category,
          _that.priceMinor,
          _that.currency,
          _that.rating,
          _that.stock,
          _that.thumbnail,
          _that.images,
          _that.brand,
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
      @JsonKey(fromJson: catalogInteger) int id,
      String title,
      String description,
      String category,
      @JsonKey(name: 'price_minor', fromJson: catalogInteger) int priceMinor,
      String currency,
      double rating,
      @JsonKey(fromJson: catalogInteger) int stock,
      String thumbnail,
      List<String> images,
      String? brand,
    )?
    $default,
  ) {
    final _that = this;
    switch (_that) {
      case _ProductDto() when $default != null:
        return $default(
          _that.id,
          _that.title,
          _that.description,
          _that.category,
          _that.priceMinor,
          _that.currency,
          _that.rating,
          _that.stock,
          _that.thumbnail,
          _that.images,
          _that.brand,
        );
      case _:
        return null;
    }
  }
}

/// @nodoc
@JsonSerializable()
class _ProductDto extends ProductDto {
  const _ProductDto({
    @JsonKey(fromJson: catalogInteger) required this.id,
    required this.title,
    required this.description,
    required this.category,
    @JsonKey(name: 'price_minor', fromJson: catalogInteger)
    required this.priceMinor,
    required this.currency,
    required this.rating,
    @JsonKey(fromJson: catalogInteger) required this.stock,
    required this.thumbnail,
    required final List<String> images,
    this.brand,
  }) : _images = images,
       super._();
  factory _ProductDto.fromJson(Map<String, dynamic> json) =>
      _$ProductDtoFromJson(json);

  @override
  @JsonKey(fromJson: catalogInteger)
  final int id;
  @override
  final String title;
  @override
  final String description;
  @override
  final String category;
  @override
  @JsonKey(name: 'price_minor', fromJson: catalogInteger)
  final int priceMinor;
  @override
  final String currency;
  @override
  final double rating;
  @override
  @JsonKey(fromJson: catalogInteger)
  final int stock;
  @override
  final String thumbnail;
  final List<String> _images;
  @override
  List<String> get images {
    if (_images is EqualUnmodifiableListView) return _images;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_images);
  }

  @override
  final String? brand;

  /// Create a copy of ProductDto
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$ProductDtoCopyWith<_ProductDto> get copyWith =>
      __$ProductDtoCopyWithImpl<_ProductDto>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$ProductDtoToJson(this);
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _ProductDto &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.title, title) || other.title == title) &&
            (identical(other.description, description) ||
                other.description == description) &&
            (identical(other.category, category) ||
                other.category == category) &&
            (identical(other.priceMinor, priceMinor) ||
                other.priceMinor == priceMinor) &&
            (identical(other.currency, currency) ||
                other.currency == currency) &&
            (identical(other.rating, rating) || other.rating == rating) &&
            (identical(other.stock, stock) || other.stock == stock) &&
            (identical(other.thumbnail, thumbnail) ||
                other.thumbnail == thumbnail) &&
            const DeepCollectionEquality().equals(other._images, _images) &&
            (identical(other.brand, brand) || other.brand == brand));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
    runtimeType,
    id,
    title,
    description,
    category,
    priceMinor,
    currency,
    rating,
    stock,
    thumbnail,
    const DeepCollectionEquality().hash(_images),
    brand,
  );

  @override
  String toString() {
    return 'ProductDto(id: $id, title: $title, description: $description, category: $category, priceMinor: $priceMinor, currency: $currency, rating: $rating, stock: $stock, thumbnail: $thumbnail, images: $images, brand: $brand)';
  }
}

/// @nodoc
abstract mixin class _$ProductDtoCopyWith<$Res>
    implements $ProductDtoCopyWith<$Res> {
  factory _$ProductDtoCopyWith(
    _ProductDto value,
    $Res Function(_ProductDto) _then,
  ) = __$ProductDtoCopyWithImpl;
  @override
  @useResult
  $Res call({
    @JsonKey(fromJson: catalogInteger) int id,
    String title,
    String description,
    String category,
    @JsonKey(name: 'price_minor', fromJson: catalogInteger) int priceMinor,
    String currency,
    double rating,
    @JsonKey(fromJson: catalogInteger) int stock,
    String thumbnail,
    List<String> images,
    String? brand,
  });
}

/// @nodoc
class __$ProductDtoCopyWithImpl<$Res> implements _$ProductDtoCopyWith<$Res> {
  __$ProductDtoCopyWithImpl(this._self, this._then);

  final _ProductDto _self;
  final $Res Function(_ProductDto) _then;

  /// Create a copy of ProductDto
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? id = null,
    Object? title = null,
    Object? description = null,
    Object? category = null,
    Object? priceMinor = null,
    Object? currency = null,
    Object? rating = null,
    Object? stock = null,
    Object? thumbnail = null,
    Object? images = null,
    Object? brand = freezed,
  }) {
    return _then(
      _ProductDto(
        id: null == id
            ? _self.id
            : id // ignore: cast_nullable_to_non_nullable
                  as int,
        title: null == title
            ? _self.title
            : title // ignore: cast_nullable_to_non_nullable
                  as String,
        description: null == description
            ? _self.description
            : description // ignore: cast_nullable_to_non_nullable
                  as String,
        category: null == category
            ? _self.category
            : category // ignore: cast_nullable_to_non_nullable
                  as String,
        priceMinor: null == priceMinor
            ? _self.priceMinor
            : priceMinor // ignore: cast_nullable_to_non_nullable
                  as int,
        currency: null == currency
            ? _self.currency
            : currency // ignore: cast_nullable_to_non_nullable
                  as String,
        rating: null == rating
            ? _self.rating
            : rating // ignore: cast_nullable_to_non_nullable
                  as double,
        stock: null == stock
            ? _self.stock
            : stock // ignore: cast_nullable_to_non_nullable
                  as int,
        thumbnail: null == thumbnail
            ? _self.thumbnail
            : thumbnail // ignore: cast_nullable_to_non_nullable
                  as String,
        images: null == images
            ? _self._images
            : images // ignore: cast_nullable_to_non_nullable
                  as List<String>,
        brand: freezed == brand
            ? _self.brand
            : brand // ignore: cast_nullable_to_non_nullable
                  as String?,
      ),
    );
  }
}
