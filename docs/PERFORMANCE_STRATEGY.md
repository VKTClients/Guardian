# Project Guardian - Performance Optimization Strategy

## Target Device Profile

| Spec | Minimum | Target |
|------|---------|--------|
| RAM | 2GB | 3GB |
| Storage | 16GB | 32GB |
| Android | 8.0 (API 26) | 10+ |
| CPU | Quad-core 1.4GHz | Octa-core |
| Network | 2G/Edge | 4G LTE |

## Memory Budget

### Total App Memory: ~120MB Max

```
┌─────────────────────────────────────────────────────────────────┐
│                    MEMORY ALLOCATION                             │
├─────────────────────────────────────────────────────────────────┤
│                                                                  │
│  ┌──────────────────────────────────────────────────────────┐   │
│  │ Map Tiles Cache                              50MB        │   │
│  ├──────────────────────────────────────────────────────────┤   │
│  │ UI Widgets & Framework                       30MB        │   │
│  ├──────────────────────────────────────────────────────────┤   │
│  │ Risk Zone GeoJSON                            10MB        │   │
│  ├──────────────────────────────────────────────────────────┤   │
│  │ Images & Assets                              20MB        │   │
│  ├──────────────────────────────────────────────────────────┤   │
│  │ Location Buffer                               5MB        │   │
│  ├──────────────────────────────────────────────────────────┤   │
│  │ Misc (Hive DB, State, etc.)                   5MB        │   │
│  └──────────────────────────────────────────────────────────┘   │
│                                                                  │
│  TOTAL                                         ~120MB            │
│                                                                  │
└─────────────────────────────────────────────────────────────────┘
```

## 1. Map Performance Optimizations

### Snapshot-First Strategy

```dart
// Instead of loading full interactive map immediately
class MapWidget extends StatefulWidget {
  @override
  Widget build(BuildContext context) {
    return _isInteractive 
      ? MapLibreMap(...)  // Full interactive map
      : CachedMapSnapshot(  // Static image first
          center: _lastKnownLocation,
          onTap: () => setState(() => _isInteractive = true),
        );
  }
}
```

### Tile Cache Management

```dart
class TileCacheManager {
  static const int MAX_CACHE_SIZE_MB = 50;
  static const int MAX_TILES = 500;
  
  // LRU eviction when approaching limit
  Future<void> enforceCacheLimit() async {
    final cacheSize = await _calculateCacheSize();
    if (cacheSize > MAX_CACHE_SIZE_MB * 1024 * 1024) {
      await _evictOldestTiles(targetSize: MAX_CACHE_SIZE_MB * 0.8);
    }
  }
  
  // Prioritize tiles around user's frequent locations
  Future<void> preloadPriorityTiles(LatLng home, LatLng work) async {
    await _downloadTilesForArea(home, radius: 5000, zoom: 14..16);
    await _downloadTilesForArea(work, radius: 3000, zoom: 14..16);
  }
}
```

### Hardware Rendering Enforcement

```dart
// In main.dart
void main() {
  // Force hardware acceleration
  if (Platform.isAndroid) {
    SystemChrome.setSystemUIOverlayStyle(
      SystemUiOverlayStyle(statusBarColor: Colors.transparent),
    );
  }
  
  // Enable Skia rendering
  debugProfileBuildsEnabled = false;
  debugProfilePaintsEnabled = false;
  
  runApp(GuardianApp());
}

// In AndroidManifest.xml
// android:hardwareAccelerated="true"
```

## 2. Widget Optimization

### Lazy Loading Pattern

```dart
class LazyLoadingList extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      // Only build visible items
      itemCount: items.length,
      // Add cache extent for smooth scrolling
      cacheExtent: 100,
      itemBuilder: (context, index) {
        return AutomaticKeepAliveClientMixin(
          // Dispose off-screen widgets
          child: ItemWidget(item: items[index]),
        );
      },
    );
  }
}
```

### Widget Recycling

```dart
class RecyclingListView extends StatefulWidget {
  // Use RepaintBoundary for complex widgets
  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: ListView.builder(
        itemBuilder: (context, index) {
          // Reuse widget instances
          return _widgetPool.obtain(items[index]);
        },
      ),
    );
  }
}

class WidgetPool<T extends Widget> {
  final Queue<T> _pool = Queue();
  final int maxSize;
  
  T obtain(dynamic data) {
    if (_pool.isNotEmpty) {
      return _pool.removeFirst()..update(data);
    }
    return _createNew(data);
  }
  
  void recycle(T widget) {
    if (_pool.length < maxSize) {
      _pool.add(widget);
    }
  }
}
```

### Const Constructors

```dart
// ✅ Good - compile-time constant
class PanicButton extends StatelessWidget {
  const PanicButton({Key? key}) : super(key: key);
  
  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      width: 120,
      height: 120,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: Colors.red,
          shape: BoxShape.circle,
        ),
      ),
    );
  }
}
```

## 3. Background Processing

### Isolate for Heavy Work

```dart
class LocationProcessor {
  static Future<List<RiskZone>> processZonesInIsolate(
    String geoJson,
  ) async {
    return compute(_parseGeoJson, geoJson);
  }
  
  static List<RiskZone> _parseGeoJson(String json) {
    // Heavy parsing happens in separate isolate
    final data = jsonDecode(json);
    return data['features'].map((f) => RiskZone.fromJson(f)).toList();
  }
}
```

### Workmanager for Background Tasks

```dart
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    switch (task) {
      case 'syncPendingPanics':
        await PanicSyncService.syncPending();
        break;
      case 'refreshRiskZones':
        await RiskZoneService.refreshIfStale();
        break;
      case 'uploadLocationHistory':
        await LocationHistoryService.uploadBatch();
        break;
    }
    return true;
  });
}

// Register periodic tasks
Workmanager().registerPeriodicTask(
  'syncPanics',
  'syncPendingPanics',
  frequency: Duration(minutes: 15),
  constraints: Constraints(
    networkType: NetworkType.connected,
    requiresBatteryNotLow: true,
  ),
);
```

## 4. Battery Optimization

### Location Strategy by Mode

```dart
enum AppMode { driving, commuting, background }

class LocationService {
  LocationSettings _getSettingsForMode(AppMode mode) {
    switch (mode) {
      case AppMode.driving:
        return LocationSettings(
          accuracy: LocationAccuracy.high,
          distanceFilter: 10, // meters
          interval: Duration(seconds: 5),
        );
      case AppMode.commuting:
        return LocationSettings(
          accuracy: LocationAccuracy.balanced,
          distanceFilter: 50,
          interval: Duration(seconds: 30),
        );
      case AppMode.background:
        return LocationSettings(
          accuracy: LocationAccuracy.low,
          distanceFilter: 200,
          // Use significant location changes
          significantChangesOnly: true,
        );
    }
  }
}
```

### Screen Optimization

```dart
class CommutingModeScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Pure black for OLED battery savings
      backgroundColor: Colors.black,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Minimal UI - just panic button
            const PanicButton(),
            const SizedBox(height: 20),
            Text(
              '🔊 Audio alerts active',
              style: TextStyle(color: Colors.white54),
            ),
          ],
        ),
      ),
    );
  }
}
```

### Wake Lock Management

```dart
class WakeLockManager {
  static Future<void> enableForPanic() async {
    // Keep screen on during active panic
    await WakelockPlus.enable();
  }
  
  static Future<void> disableAfterResolution() async {
    await WakelockPlus.disable();
  }
  
  // Partial wake lock for background location
  static Future<void> enablePartialForTracking() async {
    // Android-specific partial wake lock
    if (Platform.isAndroid) {
      await _methodChannel.invokeMethod('acquirePartialWakeLock');
    }
  }
}
```

## 5. Network Optimization

### Request Batching

```dart
class ApiClient {
  final Queue<PendingRequest> _requestQueue = Queue();
  Timer? _batchTimer;
  
  void queueRequest(PendingRequest request) {
    _requestQueue.add(request);
    _batchTimer ??= Timer(Duration(milliseconds: 100), _processBatch);
  }
  
  Future<void> _processBatch() async {
    final batch = _requestQueue.toList();
    _requestQueue.clear();
    _batchTimer = null;
    
    // Send as single batch request
    await _sendBatch(batch);
  }
}
```

### Compression

```dart
class CompressedApiClient extends ApiClient {
  @override
  Future<Response> post(String path, Map<String, dynamic> body) async {
    final jsonString = jsonEncode(body);
    final compressed = gzip.encode(utf8.encode(jsonString));
    
    return _dio.post(
      path,
      data: compressed,
      options: Options(
        headers: {
          'Content-Encoding': 'gzip',
          'Content-Type': 'application/json',
        },
      ),
    );
  }
}
```

### Delta Sync for Risk Zones

```dart
class RiskZoneSyncService {
  Future<void> syncZones() async {
    final lastSync = await _storage.getLastSyncTimestamp();
    
    // Only fetch changes since last sync
    final response = await _api.getRiskZones(
      modifiedSince: lastSync,
      fields: ['id', 'boundary', 'severity', 'updated_at'],
    );
    
    // Apply delta updates
    for (final zone in response.zones) {
      if (zone.isDeleted) {
        await _storage.deleteZone(zone.id);
      } else {
        await _storage.upsertZone(zone);
      }
    }
    
    await _storage.setLastSyncTimestamp(DateTime.now());
  }
}
```

## 6. Storage Optimization

### Hive Box Configuration

```dart
class StorageConfig {
  static Future<void> initialize() async {
    await Hive.initFlutter();
    
    // Register adapters
    Hive.registerAdapter(UserAdapter());
    Hive.registerAdapter(EmergencyContactAdapter());
    Hive.registerAdapter(PanicEventAdapter());
    
    // Open boxes with encryption for sensitive data
    final encryptionKey = await _getOrCreateEncryptionKey();
    
    await Hive.openBox<User>(
      'users',
      encryptionCipher: HiveAesCipher(encryptionKey),
    );
    
    // Compact boxes periodically
    await _compactBoxesIfNeeded();
  }
  
  static Future<void> _compactBoxesIfNeeded() async {
    for (final boxName in ['users', 'contacts', 'panics']) {
      final box = Hive.box(boxName);
      if (box.length > 100 && box.deletedEntries > 50) {
        await box.compact();
      }
    }
  }
}
```

### Image Compression

```dart
class ImageOptimizer {
  static Future<Uint8List> compressForUpload(File image) async {
    final result = await FlutterImageCompress.compressWithFile(
      image.path,
      minWidth: 800,
      minHeight: 600,
      quality: 70,
      format: CompressFormat.webp,
    );
    return result!;
  }
  
  static Future<Uint8List> compressForCache(Uint8List bytes) async {
    return FlutterImageCompress.compressWithList(
      bytes,
      minWidth: 400,
      minHeight: 300,
      quality: 60,
    );
  }
}
```

## 7. Startup Optimization

### Deferred Loading

```dart
// pubspec.yaml
# Use deferred components for non-critical features
flutter:
  deferred-components:
    - name: risk_radar
      libraries:
        - package:guardian/features/risk_radar/risk_radar.dart
    - name: family_circle
      libraries:
        - package:guardian/features/family_circle/family_circle.dart
```

```dart
// Load feature on demand
Future<void> openRiskRadar() async {
  await loadLibrary(risk_radar.loadLibrary);
  Navigator.push(context, RiskRadarScreen());
}
```

### Splash Screen Work

```dart
class SplashScreen extends StatefulWidget {
  @override
  void initState() {
    super.initState();
    _initializeApp();
  }
  
  Future<void> _initializeApp() async {
    // Parallel initialization
    await Future.wait([
      StorageConfig.initialize(),
      LocationService.initialize(),
      NotificationService.initialize(),
    ]);
    
    // Sequential (depends on storage)
    await AuthService.restoreSession();
    
    // Navigate based on auth state
    _navigateToNextScreen();
  }
}
```

## 8. Memory Leak Prevention

### Dispose Pattern

```dart
class MapScreen extends StatefulWidget {
  late final StreamSubscription _locationSub;
  late final MapLibreMapController _mapController;
  
  @override
  void initState() {
    super.initState();
    _locationSub = LocationService.stream.listen(_onLocationUpdate);
  }
  
  @override
  void dispose() {
    _locationSub.cancel();
    _mapController.dispose();
    super.dispose();
  }
}
```

### Weak References for Callbacks

```dart
class PanicService {
  final List<WeakReference<PanicListener>> _listeners = [];
  
  void addListener(PanicListener listener) {
    _listeners.add(WeakReference(listener));
  }
  
  void _notifyListeners(PanicEvent event) {
    _listeners.removeWhere((ref) => ref.target == null);
    for (final ref in _listeners) {
      ref.target?.onPanicEvent(event);
    }
  }
}
```

## 9. Profiling & Monitoring

### Performance Metrics

```dart
class PerformanceMonitor {
  static void trackFrameTime() {
    SchedulerBinding.instance.addTimingsCallback((timings) {
      for (final timing in timings) {
        if (timing.totalSpan.inMilliseconds > 16) {
          // Frame took longer than 16ms (60fps target)
          _reportSlowFrame(timing);
        }
      }
    });
  }
  
  static void trackMemoryUsage() {
    Timer.periodic(Duration(minutes: 5), (_) {
      final info = ProcessInfo.currentRss;
      if (info > 150 * 1024 * 1024) { // > 150MB
        _triggerMemoryWarning();
      }
    });
  }
}
```

## 10. Low-Memory Handling

```dart
class MemoryPressureHandler {
  static void initialize() {
    // Listen for system memory pressure
    SystemChannels.lifecycle.setMessageHandler((message) async {
      if (message == 'AppLifecycleState.paused') {
        await _reduceMemoryFootprint();
      }
      return null;
    });
  }
  
  static Future<void> _reduceMemoryFootprint() async {
    // Clear non-essential caches
    imageCache.clear();
    await TileCacheManager.evictNonEssential();
    
    // Force garbage collection hint
    // (Dart GC will decide when to actually run)
  }
}
```
