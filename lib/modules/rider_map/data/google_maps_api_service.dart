import 'dart:convert';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:http/http.dart';
import 'package:injectable/injectable.dart';
import 'package:rider_map_poc/data/models/place_search_result.dart';

/// Service for Google Maps API (Places & Routes)
@lazySingleton
class GoogleMapsApiService {
  final String apiKey;
  final Client _client;

  // Base URLs
  static const String _placesBaseUrl = 'https://places.googleapis.com/v1';
  static const String _geocodingBaseUrl = 'https://maps.googleapis.com/maps/api/geocode';
  static const String _routesBaseUrl = 'https://routes.googleapis.com/directions/v2:computeRoutes';

  GoogleMapsApiService({
    @Named('googleMapsApiKey') required this.apiKey,
    required Client client,
  }) : _client = client;

  /// Search places using Text Search (New) API
  Future<List<PlaceSearchResult>> searchPlaces({
    required String query,
    LatLng? location,
    int radius = 5000,
  }) async {
    if (query.isEmpty) return [];

    try {
      final url = Uri.parse('$_placesBaseUrl/places:searchText');
      
      final requestBody = {
        'textQuery': query,
        'maxResultCount': 5,
      };
      
      if (location != null) {
        requestBody['locationBias'] = {
          'circle': {
            'center': {
              'latitude': location.latitude,
              'longitude': location.longitude,
            },
            'radius': radius.toDouble(),
          },
        };
      }

      final response = await _client.post(
        url,
        headers: {
          'Content-Type': 'application/json',
          'X-Goog-Api-Key': apiKey,
          'X-Goog-FieldMask': 'places.id,places.displayName,places.formattedAddress,places.location',
        },
        body: json.encode(requestBody),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body) as Map<String, dynamic>;
        
        final places = data['places'] as List?;
        if (places != null) {
          return places
              .map((p) => PlaceSearchResult.fromPlacesNew(p as Map<String, dynamic>))
              .toList();
        }
      }

      return [];
    } catch (e) {
      print('Error searching places: $e');
      return [];
    }
  }

  /// Get place details including coordinates using Place Details (New) API
  Future<PlaceSearchResult?> getPlaceDetails(String placeId) async {
    try {
      // Places API (New) IDs are in format 'places/ChIJ...' or just 'ChIJ...'
      final resourceName = placeId.startsWith('places/') ? placeId : 'places/$placeId';
      final url = Uri.parse('$_placesBaseUrl/$resourceName');

      final response = await _client.get(
        url,
        headers: {
          'Content-Type': 'application/json',
          'X-Goog-Api-Key': apiKey,
          'X-Goog-FieldMask': 'id,displayName,formattedAddress,location',
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body) as Map<String, dynamic>;
        return PlaceSearchResult.fromPlacesNew(data);
      }

      print('Error getting place details: ${response.statusCode} - ${response.body}');
      return null;
    } catch (e) {
      print('Error getting place details: $e');
      return null;
    }
  }

  /// Reverse geocode - get place name from coordinates
  /// Prioritizes POI/establishments over street addresses
  Future<PlaceSearchResult?> reverseGeocode(LatLng location) async {
    try {
      final url = Uri.parse(
        '$_geocodingBaseUrl/json?latlng=${location.latitude},${location.longitude}&key=$apiKey',
      );

      final response = await _client.get(url);

      if (response.statusCode == 200) {
        final data = json.decode(response.body) as Map<String, dynamic>;
        
        if (data['status'] == 'OK') {
          final results = data['results'] as List?;
          if (results != null && results.isNotEmpty) {
            // Look for POI/establishment first
            Map<String, dynamic>? bestResult;
            
            for (final result in results) {
              final types = result['types'] as List?;
              if (types != null) {
                // Priority 1: POI, establishment, premise, transit_station
                if (types.contains('point_of_interest') ||
                    types.contains('establishment') ||
                    types.contains('premise') ||
                    types.contains('transit_station') ||
                    types.contains('park') ||
                    types.contains('shopping_mall') ||
                    types.contains('store')) {
                  bestResult = result as Map<String, dynamic>;
                  break;
                }
              }
            }
            
            // Fallback to first result if no POI found
            bestResult ??= results[0] as Map<String, dynamic>;
            
            return PlaceSearchResult.fromGeocoding(bestResult);
          }
        }
      }

      return null;
    } catch (e) {
      print('Error reverse geocoding: $e');
      return null;
    }
  }

  /// Get directions between two points using Routes API v2
  Future<List<LatLng>> getDirections({
    required LatLng origin,
    required LatLng destination,
  }) async {
    try {
      final requestBody = {
        'origin': {
          'location': {
            'latLng': {
              'latitude': origin.latitude,
              'longitude': origin.longitude,
            }
          }
        },
        'destination': {
          'location': {
            'latLng': {
              'latitude': destination.latitude,
              'longitude': destination.longitude,
            }
          }
        },
        'travelMode': 'DRIVE',
        'routingPreference': 'TRAFFIC_AWARE',
        'computeAlternativeRoutes': false,
        'routeModifiers': {
          'avoidTolls': false,
          'avoidHighways': false,
          'avoidFerries': false,
        },
        'languageCode': 'th',
        'units': 'METRIC',
      };

      final response = await _client.post(
        Uri.parse(_routesBaseUrl),
        headers: {
          'Content-Type': 'application/json',
          'X-Goog-Api-Key': apiKey,
          'X-Goog-FieldMask': 'routes.duration,routes.distanceMeters,routes.polyline.encodedPolyline',
        },
        body: json.encode(requestBody),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body) as Map<String, dynamic>;

        final routes = data['routes'] as List?;
        if (routes != null && routes.isNotEmpty) {
          final route = routes[0] as Map<String, dynamic>;
          final polyline = route['polyline']?['encodedPolyline'] as String?;

          if (polyline != null) {
            final points = _decodePolyline(polyline);
            return points;
          }
        }
      }

      return [];
    } catch (e) {
      print('Error getting routes: $e');
      return [];
    }
  }

  /// Decode Google's encoded polyline format
  List<LatLng> _decodePolyline(String encoded) {
    final points = <LatLng>[];
    int index = 0;
    final len = encoded.length;
    int lat = 0;
    int lng = 0;

    while (index < len) {
      int b;
      int shift = 0;
      int result = 0;
      do {
        b = encoded.codeUnitAt(index++) - 63;
        result |= (b & 0x1f) << shift;
        shift += 5;
      } while (b >= 0x20);
      final dlat = ((result & 1) != 0 ? ~(result >> 1) : (result >> 1));
      lat += dlat;

      shift = 0;
      result = 0;
      do {
        b = encoded.codeUnitAt(index++) - 63;
        result |= (b & 0x1f) << shift;
        shift += 5;
      } while (b >= 0x20);
      final dlng = ((result & 1) != 0 ? ~(result >> 1) : (result >> 1));
      lng += dlng;

      points.add(LatLng(lat / 1E5, lng / 1E5));
    }

    return points;
  }

  void dispose() {
    _client.close();
  }
}
