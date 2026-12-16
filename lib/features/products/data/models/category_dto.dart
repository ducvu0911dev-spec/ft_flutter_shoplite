import 'package:freezed_annotation/freezed_annotation.dart';

import '../../domain/entities/category.dart';
import 'catalog_json.dart';

part 'category_dto.freezed.dart';
part 'category_dto.g.dart';

@freezed
abstract class CategoryDto with _$CategoryDto {
  const CategoryDto._();

  const factory CategoryDto({required String slug, required String name}) =
      _CategoryDto;

  factory CategoryDto.fromJson(Map<String, dynamic> json) =>
      _$CategoryDtoFromJson(json).._validate();

  static List<Category> decodeResponse(Object? json) {
    if (json is! List) {
      throw const FormatException('Invalid categories response.');
    }
    return List.unmodifiable(
      json.map((item) {
        if (item is! Map<String, dynamic>) {
          throw const FormatException('Invalid category response.');
        }
        return CategoryDto.fromJson(item).toEntity();
      }),
    );
  }

  Category toEntity() {
    _validate();
    return Category(slug: slug, displayName: name);
  }

  void _validate() {
    validateCategorySlug(slug);
    if (name.isEmpty || name.length > 100 || name != name.trim()) {
      throw const FormatException('Invalid category display name.');
    }
  }
}
