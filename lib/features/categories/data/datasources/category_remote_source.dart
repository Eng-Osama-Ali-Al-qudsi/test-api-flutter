import 'package:dio/dio.dart';
import '../../../../core/constants/api_config.dart';
import '../../../../core/errors/api_error_handler.dart';
import '../../domain/category.dart';

abstract interface class CategoryRemoteSource {
  Future<List<Category>> list();
  Future<Category> createRemote(String name, String operationId);
  Future<void> update(String id, String name);
  Future<void> delete(String id);
}

/// The original API contract, with a POST identity-aware entry point.
class DioCategoryRemoteSource implements CategoryRemoteSource {
  DioCategoryRemoteSource(this.dio, {this.expectedEmail});
  final Dio dio;
  final String? Function()? expectedEmail;
  Options _options({String? operationId}) => Options(
    extra: expectedEmail == null
        ? null
        : {'expectedAccount': expectedEmail!()?.trim().toLowerCase()},
    headers: operationId == null || !ApiConfig.idempotencyEnabled
        ? null
        : {'Idempotency-Key': operationId},
  );
  String _item(String id) =>
      '${ApiConfig.categories}/${Uri.encodeComponent(id)}';

  @override
  Future<List<Category>> list() async {
    try {
      final response = await dio.get<dynamic>(
        ApiConfig.categories,
        options: _options(),
      );
      final raw = response.data;
      final data = raw is Map
          ? (raw['data'] ?? raw['items'] ?? raw['categories'] ?? raw['result'])
          : raw;
      final items = data is Map ? (data['items'] ?? data['categories']) : data;
      if (items is! List) {
        throw const FormatException('Expected category array');
      }
      final result = items.map(Category.fromJson).toList();
      // Do not treat a known partial page as a complete authoritative list.
      for (final metadata in [raw, data]) {
        if (metadata is Map) {
          final total = metadata['totalCount'] ?? metadata['total'];
          final pages = metadata['totalPages'] ?? metadata['pageCount'];
          if ((total is num && total > result.length) ||
              (pages is num && pages > 1) ||
              metadata['hasNextPage'] == true ||
              metadata['hasNext'] == true ||
              metadata['nextPage'] != null ||
              metadata['nextLink'] != null) {
            throw const ApiFailure(
              'Server returned a partial category page. Local data was retained; configure a complete list endpoint.',
            );
          }
        }
      }
      if (result.map((c) => c.id).toSet().length != result.length) {
        throw const FormatException('Duplicate server IDs');
      }
      return result;
    } catch (e) {
      throw ApiErrorHandler.parse(e);
    }
  }

  Future<Response<dynamic>> _post(String name, [String? operationId]) async {
    try {
      return await dio.post<dynamic>(
        ApiConfig.categories,
        data: {ApiConfig.categoryNameField: name.trim()},
        options: _options(operationId: operationId),
      );
    } catch (e) {
      throw ApiErrorHandler.parse(e);
    }
  }

  /// Compatibility with the week-six remote-only adapter and its tests.
  Future<void> create(String name) async {
    await _post(name);
  }

  @override
  Future<Category> createRemote(String name, String operationId) async {
    final response = await _post(name, operationId);
    final raw = response.data;
    final value = raw is Map
        ? (raw['data'] ?? raw['result'] ?? raw['category'] ?? raw)
        : raw;
    if (value is Map) {
      try {
        return Category.fromJson(value);
      } on FormatException {
        final id =
            value['id'] ??
            value['Id'] ??
            value['categoryId'] ??
            value['CategoryId'];
        if ((id is String || id is num) && id.toString().trim().isNotEmpty) {
          return Category(
            id: id.toString(),
            name: name,
            serverId: id.toString(),
          );
        }
      }
    }
    final location = response.headers.value('location');
    if (location != null) {
      final uri = Uri.tryParse(location);
      final segments =
          uri?.pathSegments.where((s) => s.isNotEmpty).toList() ?? [];
      final collection = Uri.parse(
        ApiConfig.categories,
      ).pathSegments.where((s) => s.isNotEmpty).last;
      if (segments.length >= 2 &&
          segments[segments.length - 2].toLowerCase() ==
              collection.toLowerCase()) {
        final id = segments.last;
        return Category(id: id, name: name, serverId: id);
      }
    }
    // Do not guess by name: the POST may have succeeded and names need not be unique.
    throw const ApiFailure(
      'Server accepted creation but did not return a usable ID. Review the server records before retrying.',
    );
  }

  @override
  Future<void> update(String id, String name) async {
    try {
      await dio.put<dynamic>(
        _item(id),
        data: {
          'id': int.tryParse(id) ?? id,
          ApiConfig.categoryNameField: name.trim(),
        },
        options: _options(),
      );
    } catch (e) {
      throw ApiErrorHandler.parse(e);
    }
  }

  @override
  Future<void> delete(String id) async {
    try {
      await dio.delete<dynamic>(_item(id), options: _options());
    } catch (e) {
      throw ApiErrorHandler.parse(e);
    }
  }
}
