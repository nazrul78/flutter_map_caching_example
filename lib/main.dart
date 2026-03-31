import 'dart:developer';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_map_tile_caching/flutter_map_tile_caching.dart';
import 'package:latlong2/latlong.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize FMTC safely
  try {
    await FMTCObjectBoxBackend().initialise();
    log('FMTC initialized successfully');
  } catch (e, st) {
    log('FMTC initialization failed: $e\n$st');
  }

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) {
    return const MaterialApp(home: MapPage());
  }
}

class MapPage extends StatefulWidget {
  const MapPage({super.key});

  @override
  State<MapPage> createState() => _MapPageState();
}

class _MapPageState extends State<MapPage> {
  final MapController mapController = MapController();
  late final FMTCStore store;

  @override
  void initState() {
    super.initState();
    store = FMTCStore('mapStore');
    createStore();
  }

  Future<void> createStore() async {
    try {
      await store.manage.create(maxLength: 50000);
      log('Store created');
    } catch (e, st) {
      log('Store creation failed: $e\n$st');
    }
  }

  Future<void> downloadTiles() async {
    // Make sure mapController has bounds available
    final bounds = mapController.camera.visibleBounds;
    final rectangle = RectangleRegion(bounds);

    final downloadable = rectangle.toDownloadable(
      minZoom: 12,
      maxZoom: 16,
      options: TileLayer(
        //urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
        urlTemplate:
            'http://www.google.cn/maps/vt?lyrs=s@189&gl=cn&x={x}&y={y}&z={z}',

        userAgentPackageName: 'com.example.app',
      ),
    );

    final streams = store.download.startForeground(region: downloadable);

    streams.downloadProgress.listen((progress) {
      log(
        "Progress: ${progress.percentageProgress.toStringAsFixed(1)}% "
        "(attempted: ${progress.attemptedTilesCount}, "
        "written: ${progress.flushedTilesCount}, "
        "existing: ${progress.existingTilesCount}, "
        "failed: ${progress.failedTilesCount})",
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Offline Map Example")),
      floatingActionButton: FloatingActionButton(
        onPressed: downloadTiles,
        child: const Icon(Icons.download),
      ),
      body: FlutterMap(
        mapController: mapController,
        options: MapOptions(
          initialCenter: const LatLng(23.8103, 90.4125),
          initialZoom: 13,
        ),
        children: [
          TileLayer(
            urlTemplate:
                "http://www.google.cn/maps/vt?lyrs=s@189&gl=cn&x={x}&y={y}&z={z}",
            tileProvider: FMTCTileProvider(
              stores: const {'mapStore': BrowseStoreStrategy.readUpdateCreate},
            ),
          ),
        ],
      ),
    );
  }
}
