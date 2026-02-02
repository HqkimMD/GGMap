import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:hive_flutter/adapters.dart';
import 'package:injectable/injectable.dart';
import 'package:http/http.dart' as http;

import 'package:rider_map_poc/data/local/hive/hive_operation.dart';
import 'package:rider_map_poc/data/local/primitive/primitive_database.dart';
import 'package:rider_map_poc/data/local/secure/secure_storage_manager.dart';
import 'package:rider_map_poc/data/models/permission/app_permission_status.dart';

@module
abstract class RegisterModule {
  @singleton
  HiveInterface get hive => Hive;

  @lazySingleton
  Dio get dio => Dio(
        BaseOptions(
          connectTimeout: const Duration(seconds: 30),
          receiveTimeout: const Duration(seconds: 30),
          sendTimeout: const Duration(seconds: 30),
        ),
      );

  @LazySingleton(as: PrimitiveDatabase)
  SecureStorageManager get secureStorageManager => SecureStorageManager<String>(
        const FlutterSecureStorage(
          aOptions: AndroidOptions(encryptedSharedPreferences: true),
          iOptions:
              IOSOptions(accessibility: KeychainAccessibility.first_unlock),
        ),
      );

  @lazySingleton
  HiveOperation<AppPermissionStatus> get appPermissionStatusHiveOperation =>
      HiveOperation<AppPermissionStatus>(hive, secureStorageManager);

  @Named('googleMapsApiKey')
  @lazySingleton
  String get googleMapsApiKey {
    // TODO: Replace with your actual API key or load from environment
    const apiKey = String.fromEnvironment('GOOGLE_MAPS_API_KEY', 
      defaultValue: 'AIzaSyDKonVXeYFrQHl1FV5HCpmIQB67Z97WwiQ');
    return apiKey;
  }

  @lazySingleton
  http.Client get httpClient => http.Client();
}
