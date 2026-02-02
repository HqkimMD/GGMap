part of 'rider_map_bloc.dart';

/// Rider delivery status
enum RiderStatus {
  idle,
  headingToPickup,
  arrivedAtPickup,
  headingToDelivery,
  delivered,
}

/// Camera action requested by BLoC
enum CameraAction {
  none,
  centerOnRider,
  fitAllMarkers,
  followRider,
  moveToSelectedPlace,
}

/// Location permission status
enum LocationStatus {
  initial,
  requesting,
  granted,
  denied,
  serviceDisabled,
}

/// State for RiderMapBloc - contains only DATA, no UI objects
class RiderMapState extends Equatable {
  // Position data
  final LatLng riderPosition;
  final int currentRouteIndex;
  
  // Status
  final RiderStatus riderStatus;
  final bool isSimulationRunning;
  final bool isFollowingRider;
  final bool isMapReady;
  
  // Location tracking
  final bool isTrackingLocation;
  final LocationStatus locationStatus;
  final String? locationErrorMessage;
  
  // Place search
  final List<PlaceSearchResult> searchResults;
  final PlaceSearchResult? selectedPlace;
  final PlaceSearchResult? centerPinPlace;
  final bool isSearching;
  final bool isReverseGeocoding;
  final String searchQuery;
  
  // Display info
  final String estimatedTime;
  final String estimatedDistance;
  
  // Camera action for UI to handle
  final CameraAction cameraAction;

  const RiderMapState({
    this.riderPosition = const LatLng(13.7433, 100.5311),
    this.currentRouteIndex = 0,
    this.riderStatus = RiderStatus.idle,
    this.isSimulationRunning = false,
    this.isFollowingRider = true,
    this.isMapReady = false,
    this.isTrackingLocation = false,
    this.locationStatus = LocationStatus.initial,
    this.locationErrorMessage,
    this.searchResults = const [],
    this.selectedPlace,
    this.centerPinPlace,
    this.isSearching = false,
    this.isReverseGeocoding = false,
    this.searchQuery = '',
    this.estimatedTime = '8 mins',
    this.estimatedDistance = '1.2 km',
    this.cameraAction = CameraAction.none,
  });

  RiderMapState copyWith({
    LatLng? riderPosition,
    int? currentRouteIndex,
    RiderStatus? riderStatus,
    bool? isSimulationRunning,
    bool? isFollowingRider,
    bool? isMapReady,
    bool? isTrackingLocation,
    LocationStatus? locationStatus,
    String? locationErrorMessage,
    List<PlaceSearchResult>? searchResults,
    PlaceSearchResult? selectedPlace,
    PlaceSearchResult? centerPinPlace,
    bool? isSearching,
    bool? isReverseGeocoding,
    String? searchQuery,
    String? estimatedTime,
    String? estimatedDistance,
    CameraAction? cameraAction,
    bool clearSelectedPlace = false,
    bool clearCenterPinPlace = false,
  }) {
    return RiderMapState(
      riderPosition: riderPosition ?? this.riderPosition,
      currentRouteIndex: currentRouteIndex ?? this.currentRouteIndex,
      riderStatus: riderStatus ?? this.riderStatus,
      isSimulationRunning: isSimulationRunning ?? this.isSimulationRunning,
      isFollowingRider: isFollowingRider ?? this.isFollowingRider,
      isMapReady: isMapReady ?? this.isMapReady,
      isTrackingLocation: isTrackingLocation ?? this.isTrackingLocation,
      locationStatus: locationStatus ?? this.locationStatus,
      locationErrorMessage: locationErrorMessage ?? this.locationErrorMessage,
      searchResults: searchResults ?? this.searchResults,
      selectedPlace: clearSelectedPlace ? null : (selectedPlace ?? this.selectedPlace),
      centerPinPlace: clearCenterPinPlace ? null : (centerPinPlace ?? this.centerPinPlace),
      isSearching: isSearching ?? this.isSearching,
      isReverseGeocoding: isReverseGeocoding ?? this.isReverseGeocoding,
      searchQuery: searchQuery ?? this.searchQuery,
      estimatedTime: estimatedTime ?? this.estimatedTime,
      estimatedDistance: estimatedDistance ?? this.estimatedDistance,
      cameraAction: cameraAction ?? CameraAction.none,
    );
  }

  @override
  List<Object?> get props => [
        riderPosition,
        currentRouteIndex,
        riderStatus,
        isSimulationRunning,
        isFollowingRider,
        isMapReady,
        isTrackingLocation,
        locationStatus,
        locationErrorMessage,
        searchResults,
        selectedPlace,
        centerPinPlace,
        isSearching,
        isReverseGeocoding,
        searchQuery,
        estimatedTime,
        estimatedDistance,
        cameraAction,
      ];
}
