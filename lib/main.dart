import 'dart:developer';
import 'dart:math' as Math;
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
  int failCount = 0;
  bool shown = false;

  @override
  void initState() {
    super.initState();
    store = FMTCStore('mapStore');
    createStore();
  }

  Future<void> createStore() async {
    try {
      await store.manage.create(maxLength: 5000);
      log('Store created');
    } catch (e, st) {
      log('Store creation failed: $e\n$st');
    }
  }

  LatLngBounds createBounds(LatLng center, double km) {
    final latOffset = km / 111;
    final lonOffset = km / (111 * Math.cos(center.latitude * Math.pi / 180));

    return LatLngBounds(
      LatLng(center.latitude - latOffset, center.longitude - lonOffset),
      LatLng(center.latitude + latOffset, center.longitude + lonOffset),
    );
  }

  Future<void> downloadTiles() async {
    log('###${await store.stats.all}');
    // Make sure mapController has bounds available
    // final bounds = mapController.camera.visibleBounds;
    final center = mapController.camera.center;

    // final bounds = LatLngBounds(
    //   LatLng(center.latitude - 0.05, center.longitude - 0.05),
    //   LatLng(center.latitude + 0.05, center.longitude + 0.05),
    // );

    final bounds = createBounds(center, 10); // 10 km

    final rectangle = RectangleRegion(bounds);

    final downloadable = rectangle.toDownloadable(
      minZoom: 12,
      maxZoom: 16,
      options: TileLayer(
        //urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
        // urlTemplate:
        //     'http://www.google.cn/maps/vt?lyrs=s@189&gl=cn&x={x}&y={y}&z={z}',
        urlTemplate: 'https://ms-app.army.mil.bd/map/tilesBD/{z}/{x}/{y}.png',
        // urlTemplate:
        //     "https://ms-app.army.mil.bd/kyc/map2/ArmyMap/{z}/{x}/{y}.png?token=Bearer eyJhbGciOiJIUzUxMiJ9.eyJzdWIiOiJkZXZfdGVzdDEiLCJyb2xlcyI6IlJPTEVfVVNFUiIsImlzVXNlciI6dHJ1ZSwiZXhwIjoxNzc1MTg4NjU0LCJpYXQiOjE3NzQ5Mjk0NTR9.rygE-I_JEdB1QQffZpRtYKh_16CHbZh9D7nmyKFMt9a9uCdgP88V25AiJHae2UVLUkkTkpRXNNBz-LS9U0Vvzg",
        userAgentPackageName: 'com.example.app',
      ),
    );

    final streams = store.download.startForeground(
      region: downloadable,
      skipExistingTiles: true,
    );

    streams.downloadProgress.listen((progress) async {
      log(
        "Progress: ${progress.percentageProgress.toStringAsFixed(1)}% "
        "(attempted: ${progress.attemptedTilesCount}, "
        "written: ${progress.flushedTilesCount}, "
        "existing: ${progress.existingTilesCount}, "
        "failed: ${progress.failedTilesCount})",
      );
    });

    log('@@@@${await store.stats.all}');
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
                "https://ms-app.army.mil.bd/map/tilesBD/{z}/{x}/{y}.png",
            // "https://ms-app.army.mil.bd/kyc/map2/ArmyMap/{z}/{x}/{y}.png?token=Bearer eyJhbGciOiJIUzUxMiJ9.eyJzdWIiOiJkZXZfdGVzdDEiLCJyb2xlcyI6IlJPTEVfVVNFUiIsImlzVXNlciI6dHJ1ZSwiZXhwIjoxNzc1MTg4NjU0LCJpYXQiOjE3NzQ5Mjk0NTR9.rygE-I_JEdB1QQffZpRtYKh_16CHbZh9D7nmyKFMt9a9uCdgP88V25AiJHae2UVLUkkTkpRXNNBz-LS9U0Vvzg",
            tileProvider: FMTCTileProvider(
              stores: const {'mapStore': BrowseStoreStrategy.readUpdateCreate},
            ),

            errorTileCallback: (tile, error, stackTrace) {
              log('Zoom${mapController.camera.zoom}');
              // log('ImageInfo${tile.imageInfo}');
              // log('Error${error}');
              // log('StackTrace${stackTrace}');

              failCount++;

              log('failCount:>>>>>>>>${failCount}');

              if (failCount > 20) {
                if (!shown) {
                  shown = true;

                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        "Offline map not available in this area. Please download first!",
                      ),
                      duration: Duration(seconds: 2),
                    ),
                  );
                }
                failCount = 0;
              }

              shown = false;

              // ScaffoldMessenger.of(context).showSnackBar(
              //   const SnackBar(content: Text("Map tile not available offline")),
              // );
            },
          ),
        ],
      ),
    );
  }
}
