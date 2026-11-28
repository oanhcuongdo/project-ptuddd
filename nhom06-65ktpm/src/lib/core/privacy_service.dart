import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../features/auth/domain/auth_repository.dart';
import 'local_database.dart';

enum PrivacyFailure { offline, unavailable, unexpected }

class PrivacyException implements Exception {
  const PrivacyException(this.failure, this.message);

  final PrivacyFailure failure;
  final String message;
}

class PrivacyService {
  PrivacyService({
    required this.client,
    this.localDatabase,
    required this.expectedOwnerUid,
    required this.currentOwnerUid,
  });

  final SupabaseClient client;
  final LocalDatabase? localDatabase;
  final String expectedOwnerUid;
  final String? Function() currentOwnerUid;

  Future<String> exportMyData() async {
    final ownerUid = _requireOwner();
    try {
      final result = await client.rpc(
        'export_my_data',
        params: {'p_expected_owner_uid': ownerUid},
      );
      _requireOwner();
      Map<String, dynamic>? payload;
      if (result is Map) {
        payload = Map<String, dynamic>.from(result);
      } else if (result is List && result.length == 1) {
        final row = result.single;
        if (row is Map) {
          final nested = row['export_my_data'];
          if (nested is Map) {
            payload = Map<String, dynamic>.from(nested);
          }
        }
      }
      if (payload == null) {
        throw const PrivacyException(
          PrivacyFailure.unavailable,
          'Dữ liệu xuất không hợp lệ.',
        );
      }
      final export = <String, Object?>{
        'exportedAt': DateTime.now().toUtc().toIso8601String(),
        'ownerUid': ownerUid,
        'data': Map<String, Object?>.from(payload),
      };
      return const JsonEncoder.withIndent('  ').convert(export);
    } on PrivacyException {
      rethrow;
    } on SocketException {
      throw const PrivacyException(
        PrivacyFailure.offline,
        'Chưa xuất được dữ liệu. Hãy kết nối mạng rồi thử lại.',
      );
    } on TimeoutException {
      throw const PrivacyException(
        PrivacyFailure.offline,
        'Chưa xuất được dữ liệu. Hãy kết nối mạng rồi thử lại.',
      );
    } on HttpException {
      throw const PrivacyException(
        PrivacyFailure.offline,
        'Chưa xuất được dữ liệu. Hãy kết nối mạng rồi thử lại.',
      );
    } on ClientException {
      throw const PrivacyException(
        PrivacyFailure.offline,
        'Chưa xuất được dữ liệu. Hãy kết nối mạng rồi thử lại.',
      );
    } on StorageException catch (error) {
      throw PrivacyException(
        _isNetworkCode(error.statusCode) || _isTransportError(error)
            ? PrivacyFailure.offline
            : PrivacyFailure.unavailable,
        'Chưa xuất được dữ liệu. Hãy thử lại.',
      );
    } on PostgrestException catch (error) {
      throw PrivacyException(
        _isNetworkCode(error.code)
            ? PrivacyFailure.offline
            : PrivacyFailure.unavailable,
        'Chưa xuất được dữ liệu. Hãy thử lại.',
      );
    } on Exception catch (error) {
      if (_isTransportError(error)) {
        throw const PrivacyException(
          PrivacyFailure.offline,
          'Chưa xuất được dữ liệu. Hãy kết nối mạng rồi thử lại.',
        );
      }
      rethrow;
    } catch (error) {
      if (error == AuthFailure.network) {
        throw const PrivacyException(
          PrivacyFailure.offline,
          'Chưa xuất được dữ liệu. Hãy kết nối mạng rồi thử lại.',
        );
      }
      rethrow;
    }
  }

  Future<void> deleteMyData() async {
    final ownerUid = _requireOwner();
    try {
      await client.rpc(
        'delete_my_data',
        params: {'p_expected_owner_uid': ownerUid, 'p_validate_only': true},
      );
      await _deleteOwnerPhotos(ownerUid);
      _requireOwner();
      await client.rpc(
        'delete_my_data',
        params: {'p_expected_owner_uid': ownerUid, 'p_validate_only': false},
      );
    } on SocketException {
      throw const PrivacyException(
        PrivacyFailure.offline,
        'Chưa xác nhận được việc xóa dữ liệu. Hãy kết nối mạng rồi thử lại.',
      );
    } on TimeoutException {
      throw const PrivacyException(
        PrivacyFailure.offline,
        'Chưa xác nhận được việc xóa dữ liệu. Hãy kết nối mạng rồi thử lại.',
      );
    } on HttpException {
      throw const PrivacyException(
        PrivacyFailure.offline,
        'Chưa xác nhận được việc xóa dữ liệu. Hãy kết nối mạng rồi thử lại.',
      );
    } on ClientException {
      throw const PrivacyException(
        PrivacyFailure.offline,
        'Chưa xác nhận được việc xóa dữ liệu. Hãy kết nối mạng rồi thử lại.',
      );
    } on StorageException catch (error) {
      throw PrivacyException(
        _isNetworkCode(error.statusCode) || _isTransportError(error)
            ? PrivacyFailure.offline
            : PrivacyFailure.unavailable,
        'Chưa xóa được ảnh. Hãy thử lại.',
      );
    } on PostgrestException catch (error) {
      throw PrivacyException(
        _isNetworkCode(error.code)
            ? PrivacyFailure.offline
            : PrivacyFailure.unavailable,
        'Chưa xác nhận được việc xóa dữ liệu. Hãy thử lại.',
      );
    } on Exception catch (error) {
      if (_isTransportError(error)) {
        throw const PrivacyException(
          PrivacyFailure.offline,
          'Chưa xác nhận được việc xóa dữ liệu. Hãy kết nối mạng rồi thử lại.',
        );
      }
      rethrow;
    } catch (error) {
      if (_isTransportError(error)) {
        throw const PrivacyException(
          PrivacyFailure.offline,
          'Chưa xác nhận được việc xóa dữ liệu. Hãy kết nối mạng rồi thử lại.',
        );
      }
      rethrow;
    }

    await localDatabase?.clearOwnerData(ownerUid);
  }

  Future<void> _deleteOwnerPhotos(String ownerUid) async {
    final storage = client.storage.from('meal-images');
    while (true) {
      _requireOwner();
      final entries = await storage.list(
        path: ownerUid,
        searchOptions: const SearchOptions(limit: 100, offset: 0),
      );
      if (entries.isEmpty) break;

      final paths = <String>[];
      for (final entry in entries) {
        final path = '$ownerUid/${entry.name}';
        if (entry.metadata == null) {
          await _deleteNestedPhotos(storage, path);
        } else {
          paths.add(path);
        }
      }
      if (paths.isNotEmpty) {
        _requireOwner();
        await storage.remove(paths);
        continue;
      }
      break;
    }
  }

  Future<void> _deleteNestedPhotos(dynamic storage, String folderPath) async {
    while (true) {
      _requireOwner();
      final entries = await storage.list(
        path: folderPath,
        searchOptions: const SearchOptions(limit: 100, offset: 0),
      );
      if (entries.isEmpty) break;
      final paths = <String>[];
      for (final entry in entries) {
        final path = '$folderPath/${entry.name}';
        if (entry.metadata == null) {
          await _deleteNestedPhotos(storage, path);
        } else {
          paths.add(path);
        }
      }
      if (paths.isNotEmpty) {
        _requireOwner();
        await storage.remove(paths);
        continue;
      }
      break;
    }
  }

  String _requireOwner() {
    if (expectedOwnerUid.isEmpty || currentOwnerUid() != expectedOwnerUid) {
      throw const PrivacyException(
        PrivacyFailure.unavailable,
        'Phiên đăng nhập đã thay đổi. Hãy mở lại tác vụ bảo mật.',
      );
    }
    return expectedOwnerUid;
  }

  bool _isNetworkCode(String? code) {
    final normalized = code?.toLowerCase();
    return normalized == 'network-request-failed' ||
        normalized == 'timeout' ||
        normalized == 'socketexception';
  }

  bool _isTransportError(Object error) {
    if (error == AuthFailure.network ||
        error is SocketException ||
        error is TimeoutException ||
        error is HttpException ||
        error is HandshakeException ||
        error is ClientException) {
      return true;
    }
    final typeName = error.runtimeType.toString();
    final text = error.toString();
    return typeName.contains('ClientException') ||
        text.contains('SocketException') ||
        text.contains('TimeoutException') ||
        text.contains('ClientException');
  }
}
