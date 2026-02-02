import 'package:google_maps_flutter/google_maps_flutter.dart';

/// Represents a place search result
class PlaceSearchResult {
  final String placeId;
  final String name;
  final String address;
  final LatLng location;
  final String? description;

  const PlaceSearchResult({
    required this.placeId,
    required this.name,
    required this.address,
    required this.location,
    this.description,
  });

  factory PlaceSearchResult.fromJson(Map<String, dynamic> json) {
    final geometry = json['geometry'] as Map<String, dynamic>?;
    final location = geometry?['location'] as Map<String, dynamic>?;
    final lat = location?['lat'] as double? ?? 0.0;
    final lng = location?['lng'] as double? ?? 0.0;

    return PlaceSearchResult(
      placeId: json['place_id'] as String? ?? '',
      name: json['name'] as String? ?? 
            json['structured_formatting']?['main_text'] as String? ?? 
            'Unknown',
      address: json['formatted_address'] as String? ?? 
               json['description'] as String? ?? 
               'No address',
      location: LatLng(lat, lng),
      description: json['description'] as String?,
    );
  }

  /// Factory for autocomplete predictions
  factory PlaceSearchResult.fromPrediction(Map<String, dynamic> json) {
    return PlaceSearchResult(
      placeId: json['place_id'] as String? ?? '',
      name: json['structured_formatting']?['main_text'] as String? ?? '',
      address: json['description'] as String? ?? '',
      location: const LatLng(0, 0),
      description: json['description'] as String?,
    );
  }

  /// Factory for Places API (New) response
  factory PlaceSearchResult.fromPlacesNew(Map<String, dynamic> json) {
    final location = json['location'] as Map<String, dynamic>?;
    final lat = location?['latitude'] as double? ?? 0.0;
    final lng = location?['longitude'] as double? ?? 0.0;
    
    final displayName = json['displayName'] as Map<String, dynamic>?;
    final name = displayName?['text'] as String? ?? 'Unknown';
    
    return PlaceSearchResult(
      placeId: json['id'] as String? ?? '',
      name: name,
      address: json['formattedAddress'] as String? ?? 'No address',
      location: LatLng(lat, lng),
      description: json['formattedAddress'] as String?,
    );
  }

  /// Factory for reverse geocoding result
  factory PlaceSearchResult.fromGeocoding(Map<String, dynamic> json) {
    final geometry = json['geometry'] as Map<String, dynamic>?;
    final location = geometry?['location'] as Map<String, dynamic>?;
    final lat = location?['lat'] as double? ?? 0.0;
    final lng = location?['lng'] as double? ?? 0.0;
    
    // Use 'name' field if available (for POIs)
    String name = json['name'] as String? ?? '';
    
    // If no name field, extract from address_components
    if (name.isEmpty) {
      final addressComponents = json['address_components'] as List?;
      
      if (addressComponents != null && addressComponents.isNotEmpty) {
        // Priority 1: Look for establishment/POI name
        for (final component in addressComponents) {
          final types = component['types'] as List?;
          if (types != null && 
              (types.contains('establishment') || 
               types.contains('point_of_interest') ||
               types.contains('premise') ||
               types.contains('transit_station') ||
               types.contains('park') ||
               types.contains('shopping_mall') ||
               types.contains('store') ||
               types.contains('subpremise') ||
               types.contains('natural_feature') ||
               types.contains('tourist_attraction')
              //  types.contains('street_number')
               )) {
            name = '${component['long_name'] ?? ''} ${component['short_name'] ?? ''}'.trim();
            break;
          }
        }
        
        // Priority 2: Use route/street name if no POI found
        if (name.isEmpty) {
          String name = '';
          for (final component in addressComponents) {
            final types = component['types'] as List?;
            if (types != null && types.contains('route')) {
              name = '$name ${component['short_name'] ?? ''}'.trim();
              break;
            }
          }
        }
        
        // Priority 3: Fall back to first component
        if (name.isEmpty) {
          name = addressComponents[0]['long_name'] as String? ?? '';
        }
      }
    }

    return PlaceSearchResult(
      placeId: json['place_id'] as String? ?? '',
      name: name.isEmpty ? 'Selected Location' : name,
      address: json['formatted_address'] as String? ?? 'No address',
      location: LatLng(lat, lng),
    );
  }

  @override
  String toString() => 'PlaceSearchResult(name: $name, address: $address)';
}
