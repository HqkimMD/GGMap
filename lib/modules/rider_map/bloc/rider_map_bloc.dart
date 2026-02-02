import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:injectable/injectable.dart';
import 'package:rider_map_poc/data/models/place_search_result.dart';
import 'package:rider_map_poc/data/services/geolocator/geolocator_service.dart';
import 'package:rider_map_poc/modules/rider_map/data/google_maps_api_service.dart';
import 'package:rider_map_poc/modules/rider_map/data/mock_route_data.dart';

part 'rider_map_event.dart';
part 'rider_map_state.dart';

@injectable
class RiderMapBloc extends Bloc<RiderMapEvent, RiderMapState> {
  final GeolocatorService _geolocatorService;
  final GoogleMapsApiService _mapsApiService;
  
  Timer? _simulationTimer;
  Timer? _searchDebounceTimer;
  Timer? _reverseGeocodeDebounceTimer;
  StreamSubscription<Position>? _positionStreamSubscription;
  final List<LatLng> _routePoints = MockRouteData.getMockRoutePoints();

  RiderMapBloc(this._geolocatorService, this._mapsApiService) : super(const RiderMapState()) {
    on<InitializeMap>(_onInitializeMap);
    on<RequestLocationPermission>(_onRequestLocationPermission);
    on<StartLocationTracking>(_onStartLocationTracking);
    on<StopLocationTracking>(_onStopLocationTracking);
    on<UpdateRiderLocationFromGPS>(_onUpdateRiderLocationFromGPS);
    on<StartRiderSimulation>(_onStartRiderSimulation);
    on<StopRiderSimulation>(_onStopRiderSimulation);
    on<UpdateRiderPosition>(_onUpdateRiderPosition);
    on<SearchPlaces>(_onSearchPlaces);
    on<_ExecuteSearch>(_onExecuteSearch);
    on<SelectPlace>(_onSelectPlace);
    on<ClearSearch>(_onClearSearch);
    on<OnCameraMoved>(_onCameraMoved);
    on<_ExecuteReverseGeocode>(_onExecuteReverseGeocode);
    on<ConfirmPinLocation>(_onConfirmPinLocation);
    on<CenterOnRider>(_onCenterOnRider);
    on<FitAllMarkers>(_onFitAllMarkers);
    on<ToggleFollowRider>(_onToggleFollowRider);
    on<MapControllerReady>(_onMapControllerReady);
    on<ResetCameraAction>(_onResetCameraAction);
  }

  /// Get route points for UI to build polylines
  List<LatLng> get routePoints => _routePoints;

  void _onMapControllerReady(
    MapControllerReady event,
    Emitter<RiderMapState> emit,
  ) {
    emit(state.copyWith(isMapReady: true));
  }

  void _onInitializeMap(
    InitializeMap event,
    Emitter<RiderMapState> emit,
  ) {
    emit(state.copyWith(
      riderPosition: MockRouteData.riderStartPosition,
      estimatedTime: MockRouteData.getEstimatedTime(),
      estimatedDistance: MockRouteData.getEstimatedDistance(),
    ));
  }

  /// Request location permission and get initial position
  Future<void> _onRequestLocationPermission(
    RequestLocationPermission event,
    Emitter<RiderMapState> emit,
  ) async {
    emit(state.copyWith(locationStatus: LocationStatus.requesting));

    try {
      final position = await _geolocatorService.determinePosition();
      emit(state.copyWith(
        locationStatus: LocationStatus.granted,
        riderPosition: LatLng(position.latitude, position.longitude),
        cameraAction: CameraAction.centerOnRider,
      ));
    } catch (e) {
      final errorMessage = e.toString();
      if (errorMessage.contains('Location services are disabled')) {
        emit(state.copyWith(
          locationStatus: LocationStatus.serviceDisabled,
          locationErrorMessage: errorMessage,
        ));
      } else {
        emit(state.copyWith(
          locationStatus: LocationStatus.denied,
          locationErrorMessage: errorMessage,
        ));
      }
    }
  }

  /// Start tracking real GPS location
  void _onStartLocationTracking(
    StartLocationTracking event,
    Emitter<RiderMapState> emit,
  ) {
    if (state.isTrackingLocation) return;

    emit(state.copyWith(
      isTrackingLocation: true,
      riderStatus: RiderStatus.headingToPickup,
    ));

    _positionStreamSubscription = _geolocatorService.getPositionStream().listen(
      (position) {
        add(UpdateRiderLocationFromGPS(
          latitude: position.latitude,
          longitude: position.longitude,
        ));
      },
      onError: (error) {
        add(const StopLocationTracking());
      },
    );
  }

  /// Stop tracking GPS location
  void _onStopLocationTracking(
    StopLocationTracking event,
    Emitter<RiderMapState> emit,
  ) {
    _positionStreamSubscription?.cancel();
    _positionStreamSubscription = null;
    emit(state.copyWith(isTrackingLocation: false));
  }

  /// Update rider position from GPS
  void _onUpdateRiderLocationFromGPS(
    UpdateRiderLocationFromGPS event,
    Emitter<RiderMapState> emit,
  ) {
    final newPosition = LatLng(event.latitude, event.longitude);
    emit(state.copyWith(
      riderPosition: newPosition,
      cameraAction: state.isFollowingRider ? CameraAction.followRider : CameraAction.none,
    ));
  }

  void _onStartRiderSimulation(
    StartRiderSimulation event,
    Emitter<RiderMapState> emit,
  ) {
    if (state.isSimulationRunning) return;

    emit(state.copyWith(
      isSimulationRunning: true,
      riderStatus: RiderStatus.headingToPickup,
    ));

    _simulationTimer = Timer.periodic(
      const Duration(milliseconds: 800),
      (_) => add(const UpdateRiderPosition()),
    );
  }

  void _onStopRiderSimulation(
    StopRiderSimulation event,
    Emitter<RiderMapState> emit,
  ) {
    _simulationTimer?.cancel();
    _simulationTimer = null;
    emit(state.copyWith(isSimulationRunning: false));
  }

  void _onUpdateRiderPosition(
    UpdateRiderPosition event,
    Emitter<RiderMapState> emit,
  ) {
    final nextIndex = state.currentRouteIndex + 1;

    if (nextIndex >= _routePoints.length) {
      // Reached destination
      _simulationTimer?.cancel();
      _simulationTimer = null;
      emit(state.copyWith(
        isSimulationRunning: false,
        riderStatus: RiderStatus.delivered,
      ));
      return;
    }

    final newPosition = _routePoints[nextIndex];

    // Check status updates
    RiderStatus newStatus = state.riderStatus;
    if (newPosition == MockRouteData.pickupLocation) {
      newStatus = RiderStatus.arrivedAtPickup;
    } else if (state.riderStatus == RiderStatus.arrivedAtPickup &&
        nextIndex > _routePoints.indexOf(MockRouteData.pickupLocation)) {
      newStatus = RiderStatus.headingToDelivery;
    }

    emit(state.copyWith(
      riderPosition: newPosition,
      currentRouteIndex: nextIndex,
      riderStatus: newStatus,
      cameraAction: state.isFollowingRider ? CameraAction.followRider : CameraAction.none,
    ));
  }

  void _onCenterOnRider(
    CenterOnRider event,
    Emitter<RiderMapState> emit,
  ) {
    emit(state.copyWith(cameraAction: CameraAction.centerOnRider));
  }

  void _onFitAllMarkers(
    FitAllMarkers event,
    Emitter<RiderMapState> emit,
  ) {
    emit(state.copyWith(cameraAction: CameraAction.fitAllMarkers));
  }

  void _onToggleFollowRider(
    ToggleFollowRider event,
    Emitter<RiderMapState> emit,
  ) {
    emit(state.copyWith(isFollowingRider: !state.isFollowingRider));
  }

  void _onResetCameraAction(
    ResetCameraAction event,
    Emitter<RiderMapState> emit,
  ) {
    emit(state.copyWith(cameraAction: CameraAction.none));
  }

  // Place Search Handlers
  Future<void> _onSearchPlaces(
    SearchPlaces event,
    Emitter<RiderMapState> emit,
  ) async {
    final query = event.query.trim();
    
    // Cancel previous timer
    _searchDebounceTimer?.cancel();
    
    // Clear results if query is empty
    if (query.isEmpty) {
      emit(state.copyWith(
        searchQuery: query,
        searchResults: [],
        isSearching: false,
      ));
      return;
    }
    
    // Update query immediately
    emit(state.copyWith(searchQuery: query, isSearching: true));
    
    // Debounce search
    _searchDebounceTimer = Timer(const Duration(milliseconds: 300), () {
      add(_ExecuteSearch(query));
    });
  }

  Future<void> _onExecuteSearch(
    _ExecuteSearch event,
    Emitter<RiderMapState> emit,
  ) async {
    try {
      final results = await _mapsApiService.searchPlaces(query: event.query);
      emit(state.copyWith(
        searchResults: results,
        isSearching: false,
      ));
    } catch (e) {
      emit(state.copyWith(
        searchResults: [],
        isSearching: false,
      ));
    }
  }

  Future<void> _onSelectPlace(
    SelectPlace event,
    Emitter<RiderMapState> emit,
  ) async {
    try {
      emit(state.copyWith(isSearching: true));
      
      // Check if we already have this place in search results with location
      PlaceSearchResult? placeDetails;
      final existingResult = state.searchResults.firstWhere(
        (p) => p.placeId == event.placeId,
        orElse: () => PlaceSearchResult(
          placeId: '',
          name: '',
          address: '',
          location: const LatLng(0, 0),
        ),
      );
      
      // If we have location data, use it; otherwise fetch details
      if (existingResult.placeId.isNotEmpty && 
          existingResult.location.latitude != 0 && 
          existingResult.location.longitude != 0) {
        placeDetails = existingResult;
      } else {
        placeDetails = await _mapsApiService.getPlaceDetails(event.placeId);
      }
      
      if (placeDetails != null) {
        emit(state.copyWith(
          selectedPlace: placeDetails,
          searchQuery: placeDetails.name,
          searchResults: [],
          isSearching: false,
          cameraAction: CameraAction.moveToSelectedPlace,
        ));
      } else {
        emit(state.copyWith(isSearching: false));
      }
    } catch (e) {
      print('Error selecting place: $e');
      emit(state.copyWith(isSearching: false));
    }
  }

  void _onClearSearch(
    ClearSearch event,
    Emitter<RiderMapState> emit,
  ) {
    _searchDebounceTimer?.cancel();
    _reverseGeocodeDebounceTimer?.cancel();
    
    emit(state.copyWith(
      searchQuery: '',
      searchResults: [],
      selectedPlace: null,
      centerPinPlace: null,
      isSearching: false,
      isReverseGeocoding: false,
    ));
  }

  Future<void> _onCameraMoved(
    OnCameraMoved event,
    Emitter<RiderMapState> emit,
  ) async {
    // Cancel previous timer
    _reverseGeocodeDebounceTimer?.cancel();
    
    emit(state.copyWith(isReverseGeocoding: true));
    
    // Debounce reverse geocode
    _reverseGeocodeDebounceTimer = Timer(const Duration(milliseconds: 500), () {
      add(_ExecuteReverseGeocode(event.centerPosition));
    });
  }

  Future<void> _onExecuteReverseGeocode(
    _ExecuteReverseGeocode event,
    Emitter<RiderMapState> emit,
  ) async {
    try {
      final place = await _mapsApiService.reverseGeocode(event.position);
      
      emit(state.copyWith(
        centerPinPlace: place,
        searchQuery: place?.name ?? '',
        isReverseGeocoding: false,
      ));
    } catch (e) {
      emit(state.copyWith(isReverseGeocoding: false));
    }
  }

  void _onConfirmPinLocation(
    ConfirmPinLocation event,
    Emitter<RiderMapState> emit,
  ) {
    if (state.centerPinPlace != null) {
      emit(state.copyWith(
        selectedPlace: state.centerPinPlace,
        searchResults: [],
      ));
    }
  }

  @override
  Future<void> close() {
    _simulationTimer?.cancel();
    _searchDebounceTimer?.cancel();
    _reverseGeocodeDebounceTimer?.cancel();
    _positionStreamSubscription?.cancel();
    return super.close();
  }
}
