// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'product_page_dto.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

/// @nodoc
mixin _$ProductPageDto {
  List<ProductDto> get items;
  @JsonKey(fromJson: catalogInteger)
  int get total;
  @JsonKey(name: 'offset', fromJson: catalogInteger)
  int get offset;
  @JsonKey(fromJson: catalogInteger)
  int get limit;

  /// Create a copy of ProductPageDto
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $ProductPageDtoCopyWith<ProductPageDto> get copyWith =>
      _$ProductPageDtoCopyWithImpl<ProductPageDto>(
        this as ProductPageDto,
        _$identity,
      );

  /// Serializes this ProductPageDto to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is ProductPageDto &&
            const DeepCollectionEquality().equals(other.items, items) &&
            (identical(other.total, total) || other.total == total) &&
            (identical(other.offset, offset) || other.offset == offset) &&
            (identical(other.limit, limit) || other.limit == limit));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
    runtimeType,
    const DeepCollectionEquality().hash(items),
    total,
    offset,
    limit,
  );

  @override
  String toString() {
    return 'ProductPageDto(items: $items, total: $total, offset: $offset, limit: $limit)';
  }
}

/// @nodoc
abstract mixin class $ProductPageDtoCopyWith<$Res> {
  factory $ProductPageDtoCopyWith(
    ProductPageDto value,
    $Res Function(ProductPageDto) _then,
  ) = _$ProductPageDtoCopyWithImpl;
  @useResult
  $Res call({
    List<ProductDto> items,
    @JsonKey(fromJson: catalogInteger) int total,
    @JsonKey(name: 'offset', fromJson: catalogInteger) int offset,
    @JsonKey(fromJson: catalogInteger) int limit,
  });
}

/// @nodoc
class _$ProductPageDtoCopyWithImpl<$Res>
    implements $ProductPageDtoCopyWith<$Res> {
  _$ProductPageDtoCopyWithImpl(this._self, this._then);

  final ProductPageDto _self;
  final $Res Function(ProductPageDto) _then;

  /// Create a copy of ProductPageDto
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? items = null,
    Object? total = null,
    Object? offset = null,
    Object? limit = null,
  }) {
    return _then(
      _self.copyWith(
        items: null == items
            ? _self.items
            : items // ignore: cast_nullable_to_non_nullable
                  as List<ProductDto>,
        total: null == total
            ? _self.total
            : total // ignore: cast_nullable_to_non_nullable
                  as int,
        offset: null == offset
            ? _self.offset
            : offset // ignore: cast_nullable_to_non_nullable
                  as int,
        limit: null == limit
            ? _self.limit
            : limit // ignore: cast_nullable_to_non_nullable
                  as int,
      ),
    );
  }
}

/// Adds pattern-matching-related methods to [ProductPageDto].
extension ProductPageDtoPatterns on ProductPageDto {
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
    TResult Function(_ProductPageDto value)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _ProductPageDto() when $default != null:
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
    TResult Function(_ProductPageDto value) $default,
  ) {
    final _that = this;
    switch (_that) {
      case _ProductPageDto():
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
    TResult? Function(_ProductPageDto value)? $default,
  ) {
    final _that = this;
    switch (_that) {
      case _ProductPageDto() when $default != null:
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
      List<ProductDto> items,
      @JsonKey(fromJson: catalogInteger) int total,
      @JsonKey(name: 'offset', fromJson: catalogInteger) int offset,
      @JsonKey(fromJson: catalogInteger) int limit,
    )?
    $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _ProductPageDto() when $default != null:
        return $default(_that.items, _that.total, _that.offset, _that.limit);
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
      List<ProductDto> items,
      @JsonKey(fromJson: catalogInteger) int total,
      @JsonKey(name: 'offset', fromJson: catalogInteger) int offset,
      @JsonKey(fromJson: catalogInteger) int limit,
    )
    $default,
  ) {
    final _that = this;
    switch (_that) {
      case _ProductPageDto():
        return $default(_that.items, _that.total, _that.offset, _that.limit);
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
      List<ProductDto> items,
      @JsonKey(fromJson: catalogInteger) int total,
      @JsonKey(name: 'offset', fromJson: catalogInteger) int offset,
      @JsonKey(fromJson: catalogInteger) int limit,
    )?
    $default,
  ) {
    final _that = this;
    switch (_that) {
      case _ProductPageDto() when $default != null:
        return $default(_that.items, _that.total, _that.offset, _that.limit);
      case _:
        return null;
    }
  }
}

/// @nodoc
@JsonSerializable()
class _ProductPageDto extends ProductPageDto {
  const _ProductPageDto({
    required final List<ProductDto> items,
    @JsonKey(fromJson: catalogInteger) required this.total,
    @JsonKey(name: 'offset', fromJson: catalogInteger) required this.offset,
    @JsonKey(fromJson: catalogInteger) required this.limit,
  }) : _items = items,
       super._();
  factory _ProductPageDto.fromJson(Map<String, dynamic> json) =>
      _$ProductPageDtoFromJson(json);

  final List<ProductDto> _items;
  @override
  List<ProductDto> get items {
    if (_items is EqualUnmodifiableListView) return _items;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_items);
  }

  @override
  @JsonKey(fromJson: catalogInteger)
  final int total;
  @override
  @JsonKey(name: 'offset', fromJson: catalogInteger)
  final int offset;
  @override
  @JsonKey(fromJson: catalogInteger)
  final int limit;

  /// Create a copy of ProductPageDto
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$ProductPageDtoCopyWith<_ProductPageDto> get copyWith =>
      __$ProductPageDtoCopyWithImpl<_ProductPageDto>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$ProductPageDtoToJson(this);
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _ProductPageDto &&
            const DeepCollectionEquality().equals(other._items, _items) &&
            (identical(other.total, total) || other.total == total) &&
            (identical(other.offset, offset) || other.offset == offset) &&
            (identical(other.limit, limit) || other.limit == limit));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
    runtimeType,
    const DeepCollectionEquality().hash(_items),
    total,
    offset,
    limit,
  );

  @override
  String toString() {
    return 'ProductPageDto(items: $items, total: $total, offset: $offset, limit: $limit)';
  }
}

/// @nodoc
abstract mixin class _$ProductPageDtoCopyWith<$Res>
    implements $ProductPageDtoCopyWith<$Res> {
  factory _$ProductPageDtoCopyWith(
    _ProductPageDto value,
    $Res Function(_ProductPageDto) _then,
  ) = __$ProductPageDtoCopyWithImpl;
  @override
  @useResult
  $Res call({
    List<ProductDto> items,
    @JsonKey(fromJson: catalogInteger) int total,
    @JsonKey(name: 'offset', fromJson: catalogInteger) int offset,
    @JsonKey(fromJson: catalogInteger) int limit,
  });
}

/// @nodoc
class __$ProductPageDtoCopyWithImpl<$Res>
    implements _$ProductPageDtoCopyWith<$Res> {
  __$ProductPageDtoCopyWithImpl(this._self, this._then);

  final _ProductPageDto _self;
  final $Res Function(_ProductPageDto) _then;

  /// Create a copy of ProductPageDto
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? items = null,
    Object? total = null,
    Object? offset = null,
    Object? limit = null,
  }) {
    return _then(
      _ProductPageDto(
        items: null == items
            ? _self._items
            : items // ignore: cast_nullable_to_non_nullable
                  as List<ProductDto>,
        total: null == total
            ? _self.total
            : total // ignore: cast_nullable_to_non_nullable
                  as int,
        offset: null == offset
            ? _self.offset
            : offset // ignore: cast_nullable_to_non_nullable
                  as int,
        limit: null == limit
            ? _self.limit
            : limit // ignore: cast_nullable_to_non_nullable
                  as int,
      ),
    );
  }
}
