// GENERATED CODE - DO NOT MODIFY BY HAND

// **************************************************************************
// InjectableConfigGenerator
// **************************************************************************

// ignore_for_file: type=lint
// coverage:ignore-file

// ignore_for_file: no_leading_underscores_for_library_prefixes
import 'package:dio/dio.dart' as _i361;
import 'package:get_it/get_it.dart' as _i174;
import 'package:hive_flutter/adapters.dart' as _i744;
import 'package:http/http.dart' as _i519;
import 'package:injectable/injectable.dart' as _i526;
import 'package:rider_map_poc/core/di/register_module.dart' as _i554;
import 'package:rider_map_poc/data/local/hive/hive_encryption.dart' as _i324;
import 'package:rider_map_poc/data/local/hive/hive_manager.dart' as _i101;
import 'package:rider_map_poc/data/local/hive/hive_operation.dart' as _i610;
import 'package:rider_map_poc/data/local/primitive/primitive_database.dart'
    as _i950;
import 'package:rider_map_poc/data/models/permission/app_permission_status.dart'
    as _i598;
import 'package:rider_map_poc/data/services/geolocator/geolocator_service.dart'
    as _i197;
import 'package:rider_map_poc/data/services/geolocator/geolocator_service_impl.dart'
    as _i877;
import 'package:rider_map_poc/data/services/permission_status/app_permission_status_service.dart'
    as _i537;
import 'package:rider_map_poc/data/services/permission_status/app_permission_status_service_impl.dart'
    as _i161;
import 'package:rider_map_poc/modules/rider_map/bloc/rider_map_bloc.dart'
    as _i916;
import 'package:rider_map_poc/modules/rider_map/data/google_maps_api_service.dart'
    as _i187;

extension GetItInjectableX on _i174.GetIt {
// initializes the registration of main-scope dependencies inside of GetIt
  _i174.GetIt init({
    String? environment,
    _i526.EnvironmentFilter? environmentFilter,
  }) {
    final gh = _i526.GetItHelper(
      this,
      environment,
      environmentFilter,
    );
    final registerModule = _$RegisterModule();
    gh.singleton<_i744.HiveInterface>(() => registerModule.hive);
    gh.lazySingleton<_i361.Dio>(() => registerModule.dio);
    gh.lazySingleton<_i610.HiveOperation<_i598.AppPermissionStatus>>(
        () => registerModule.appPermissionStatusHiveOperation);
    gh.lazySingleton<_i519.Client>(() => registerModule.httpClient);
    gh.factory<_i197.GeolocatorService>(() => _i877.GeolocatorServiceImpl());
    gh.lazySingleton<String>(
      () => registerModule.googleMapsApiKey,
      instanceName: 'googleMapsApiKey',
    );
    gh.lazySingleton<_i950.PrimitiveDatabase<dynamic>>(
        () => registerModule.secureStorageManager);
    gh.factory<_i537.AppPermissionStatusService>(() =>
        _i161.AppPermissionStatusServiceImpl(
            gh<_i610.HiveOperation<_i598.AppPermissionStatus>>()));
    gh.factory<_i101.HiveManager>(
        () => _i101.HiveManager(gh<_i744.HiveInterface>()));
    gh.factoryParam<_i610.HiveOperation<dynamic>, _i324.HiveEncryption?,
        dynamic>((
      hiveEncryption,
      _,
    ) =>
        _i610.HiveOperation<dynamic>(
          gh<_i744.HiveInterface>(),
          gh<_i950.PrimitiveDatabase<dynamic>>(),
          hiveEncryption: hiveEncryption,
        ));
    gh.lazySingleton<_i187.GoogleMapsApiService>(
        () => _i187.GoogleMapsApiService(
              apiKey: gh<String>(instanceName: 'googleMapsApiKey'),
              client: gh<_i519.Client>(),
            ));
    gh.factory<_i916.RiderMapBloc>(() => _i916.RiderMapBloc(
          gh<_i197.GeolocatorService>(),
          gh<_i187.GoogleMapsApiService>(),
        ));
    gh.lazySingleton<_i324.HiveEncryption>(() => _i324.HiveEncryption(
          gh<_i744.HiveInterface>(),
          gh<_i950.PrimitiveDatabase<dynamic>>(),
        ));
    return this;
  }
}

class _$RegisterModule extends _i554.RegisterModule {}
