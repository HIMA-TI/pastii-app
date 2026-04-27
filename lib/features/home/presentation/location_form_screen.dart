import 'dart:convert';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_map_cache/flutter_map_cache.dart';
import 'package:dio_cache_interceptor_hive_store/dio_cache_interceptor_hive_store.dart';
import 'package:path_provider/path_provider.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/custom_success_modal.dart';
import '../services/event_service.dart';

class LocationFormScreen extends StatefulWidget {
  final Map<String, dynamic>? location;

  const LocationFormScreen({super.key, this.location});

  @override
  State<LocationFormScreen> createState() => _LocationFormScreenState();
}

class _LocationFormScreenState extends State<LocationFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _addressController;
  late TextEditingController _latController;
  late TextEditingController _longController;
  double _currentRadius = 50.0;
  
  final TextEditingController _searchController = TextEditingController();
  List<dynamic> _searchResults = [];
  bool _isSearching = false;
  Timer? _debounce;

  // Map related
  final MapController _mapController = MapController();
  LatLng _currentCenter = const LatLng(-6.9744, 108.4878); // Default to Uniku
  final double _currentZoom = 15.0;

  // Cache
  HiveCacheStore? _cacheStore;

  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _initMapCache();
    _nameController = TextEditingController(text: widget.location?['name'] ?? '');
    _addressController = TextEditingController(text: widget.location?['address'] ?? '');
    _latController = TextEditingController(text: (widget.location?['latitude'] ?? '').toString());
    _longController = TextEditingController(text: (widget.location?['longitude'] ?? '').toString());
    _currentRadius = (widget.location?['radius_meters'] ?? 50).toDouble();
    
    if (widget.location != null) {
      final lat = widget.location!['latitude'];
      final lng = widget.location!['longitude'];
      if (lat != null && lng != null) {
        _currentCenter = LatLng(lat, lng);
      }
    }
  }

  Future<void> _initMapCache() async {
    try {
      final dir = await getTemporaryDirectory();
      if (mounted) {
        setState(() {
          _cacheStore = HiveCacheStore(
            dir.path,
            hiveBoxName: 'hima_ti_map_cache_admin',
          );
        });
      }
    } catch (e) {
      debugPrint("Failed to init map cache store: $e");
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _cacheStore?.close();
    _addressController.dispose();
    _latController.dispose();
    _longController.dispose();
    _searchController.dispose();
    _debounce?.cancel();
    _mapController.dispose(); // Often needed
    super.dispose();
  }

  void _onSearchChanged(String query) {
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    _debounce = Timer(const Duration(milliseconds: 1000), () {
      if (query.isNotEmpty) {
        _performSearch(query);
      } else {
        setState(() => _searchResults = []);
      }
    });
  }

  Future<void> _performSearch(String query) async {
    setState(() => _isSearching = true);
    try {
      final url = Uri.parse('https://nominatim.openstreetmap.org/search?q=$query&format=json&limit=5');
      final response = await http.get(url, headers: {'User-Agent': 'HimaTiApp/1.0'});
      if (response.statusCode == 200) {
        setState(() {
          _searchResults = jsonDecode(response.body);
        });
      }
    } catch (e) {
      debugPrint('Search error: $e');
    } finally {
      if (mounted) setState(() => _isSearching = false);
    }
  }

  void _selectSearchResult(dynamic result) {
    final lat = double.parse(result['lat']);
    final lon = double.parse(result['lon']);
    final displayName = result['display_name'];

    _updateLocation(LatLng(lat, lon));
    _addressController.text = displayName; // Optional: auto-fill address
    
    // Clear search
    _searchController.clear();
    setState(() => _searchResults = []);
    FocusScope.of(context).unfocus();
  }

  void _updateLocation(LatLng point) {
    setState(() {
      _currentCenter = point;
      _latController.text = point.latitude.toStringAsFixed(6);
      _longController.text = point.longitude.toStringAsFixed(6);
    });
    _mapController.move(_currentCenter, _currentZoom);
  }

  Future<void> _saveLocation() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final double lat = double.parse(_latController.text);
      final double long = double.parse(_longController.text);
      final int radius = _currentRadius.round();

      final data = {
        'name': _nameController.text.trim(),
        'address': _addressController.text.trim(),
        'latitude': lat,
        'longitude': long,
        'radius_meters': radius,
      };

      if (widget.location == null) {
        await EventService().createLocation(data);
      } else {
        await EventService().updateLocation(widget.location!['id'], data);
      }

      if (mounted) {
        await CustomSuccessModal.show(
          context,
          title: widget.location == null ? 'Lokasi Berhasil Ditambahkan! 📍' : 'Lokasi Berhasil Diperbarui! ✅',
          message: widget.location == null
              ? 'Lokasi baru sudah tersimpan dan siap digunakan untuk event.'
              : 'Perubahan lokasi telah berhasil disimpan.',
          onClosed: () => Navigator.pop(context, true),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text(widget.location == null ? 'Add Location' : 'Edit Location', style: const TextStyle(color: Colors.black87)),
        backgroundColor: Colors.white,
        elevation: 0,
        leading: const BackButton(color: Colors.black87),
        actions: [
          IconButton(
            onPressed: _isLoading ? null : _saveLocation,
            icon: _isLoading 
              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)) 
              : const Icon(Icons.check, color: AppTheme.primaryColor),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextFormField(
                      controller: _nameController,
                      decoration: const InputDecoration(
                        labelText: 'Location Name',
                        border: OutlineInputBorder(),
                        hintText: 'e.g. Sekretariat HIMA',
                      ),
                      validator: (value) => value == null || value.isEmpty ? 'Please enter a name' : null,
                    ),
                    const SizedBox(height: 16),
                    
                    // Search Bar
                    TextField(
                      controller: _searchController,
                      decoration: InputDecoration(
                        labelText: 'Search Location',
                        border: const OutlineInputBorder(),
                        prefixIcon: const Icon(Icons.search),
                        suffixIcon: _isSearching ? const Padding(
                          padding: EdgeInsets.all(12.0),
                          child: SizedBox(width: 10, height: 10, child: CircularProgressIndicator(strokeWidth: 2)),
                        ) : null,
                      ),
                      onChanged: _onSearchChanged,
                    ),
                    if (_searchResults.isNotEmpty)
                      Container(
                        color: Colors.grey[100],
                        constraints: const BoxConstraints(maxHeight: 200),
                        child: ListView.builder(
                          shrinkWrap: true,
                          itemCount: _searchResults.length,
                          itemBuilder: (context, index) {
                            final item = _searchResults[index];
                            return ListTile(
                              title: Text(item['display_name'] ?? ''),
                              onTap: () => _selectSearchResult(item),
                            );
                          },
                        ),
                      ),
                    
                    const SizedBox(height: 16),
                    
                    // MAP
                    Container(
                      height: 300,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade200,
                        border: Border.all(color: Colors.grey),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: FlutterMap(
                          mapController: _mapController,
                          options: MapOptions(
                            initialCenter: _currentCenter,
                            initialZoom: _currentZoom,
                            onTap: (tapPosition, point) {
                              _updateLocation(point);
                            },
                          ),
                          children: [
                            if (_cacheStore != null)
                              TileLayer(
                                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                                userAgentPackageName: 'com.example.hima_ti_uniku',
                                keepBuffer: 5,
                                tileProvider: CachedTileProvider(
                                  store: _cacheStore!,
                                ),
                                errorTileCallback: (tile, error, stackTrace) {}, // silent
                              ),
                            CircleLayer(
                              circles: [
                                CircleMarker(
                                  point: _currentCenter,
                                  radius: _currentRadius,
                                  useRadiusInMeter: true,
                                  color: Colors.blue.withValues(alpha: 0.2),
                                  borderColor: Colors.blue,
                                  borderStrokeWidth: 1,
                                ),
                              ],
                            ),
                            MarkerLayer(
                              markers: [
                                Marker(
                                  point: _currentCenter,
                                  width: 40,
                                  height: 40,
                                  child: const Icon(Icons.location_on, color: Colors.red, size: 40),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    
                    TextFormField(
                      controller: _addressController,
                      decoration: const InputDecoration(
                        labelText: 'Address / Details',
                        border: OutlineInputBorder(),
                        hintText: 'e.g. Gedung SC Lt. 2',
                      ),
                      maxLines: 2,
                    ),
                    const SizedBox(height: 16),
                    
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _latController,
                            keyboardType: TextInputType.numberWithOptions(decimal: true, signed: true),
                            decoration: const InputDecoration(
                              labelText: 'Latitude',
                              border: OutlineInputBorder(),
                            ),
                            readOnly: true, // Make it readonly as map controls it
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: TextFormField(
                            controller: _longController,
                            keyboardType: TextInputType.numberWithOptions(decimal: true, signed: true),
                            decoration: const InputDecoration(
                              labelText: 'Longitude',
                              border: OutlineInputBorder(),
                            ),
                            readOnly: true, // Make it readonly as map controls it
                          ),
                        ),
                      ],
                    ),
                    
                    const SizedBox(height: 16),
                    
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('Geofence Radius:', style: TextStyle(fontWeight: FontWeight.bold)),
                            Text('${_currentRadius.toInt()} m', style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.primaryColor)),
                          ],
                        ),
                        Slider(
                          value: _currentRadius,
                          min: 10,
                          max: 200,
                          divisions: 19,
                          label: '${_currentRadius.toInt()} m',
                          onChanged: (val) => setState(() => _currentRadius = val),
                        ),
                        const Text('Recommended: 20-50 meters', style: TextStyle(color: Colors.grey, fontSize: 12)),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
