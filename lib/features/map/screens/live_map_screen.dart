import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/design_system.dart';
import '../../../core/models/models.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/providers/location_provider.dart';
import '../../../core/providers/moments_provider.dart';
import '../../moments/screens/moment_detail_screen.dart';

// Minimal light-styled map theme
const String _minimalMapStyle = '''
[
  {
    "featureType": "poi",
    "stylers": [{"visibility": "off"}]
  },
  {
    "featureType": "transit",
    "stylers": [{"visibility": "off"}]
  },
  {
    "featureType": "road",
    "elementType": "labels.icon",
    "stylers": [{"visibility": "off"}]
  },
  {
    "featureType": "administrative",
    "elementType": "geometry",
    "stylers": [{"visibility": "off"}]
  }
]
''';

class ClusterItem {
  final List<MomentModel> moments;
  final double lat;
  final double lng;
  ClusterItem({required this.moments, required this.lat, required this.lng});
}

class LiveMapScreen extends ConsumerStatefulWidget {
  const LiveMapScreen({super.key});

  @override
  ConsumerState<LiveMapScreen> createState() => _LiveMapScreenState();
}

class _LiveMapScreenState extends ConsumerState<LiveMapScreen> with WidgetsBindingObserver {
  GoogleMapController? _mapController;
  double _currentZoom = 12.0;
  final Map<String, BitmapDescriptor> _markerIcons = {};
  final Map<int, BitmapDescriptor> _clusterIcons = {};
  final Set<Marker> _clusteredMarkers = {};

  Position? _lastUploadedPosition;
  Timer? _locationTimer;
  AppLifecycleState _lifecycleState = AppLifecycleState.resumed;

  ui.Image? _selfImage;
  ui.Image? _partnerImage;
  int _lastZoomBucket = 1;
  final Set<String> _loadedMomentPhotos = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkAndRequestPermission();
      _loadMarkerIcons();
      // The map needs the full geo-tagged history to plot markers/clusters
      // correctly, unlike the feed which pages incrementally.
      ref.read(momentsProvider.notifier).loadAllMoments();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _locationTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _lifecycleState = state;
    _restartTimer();
  }

  void _restartTimer() {
    _locationTimer?.cancel();
    final duration = _lifecycleState == AppLifecycleState.resumed
        ? const Duration(seconds: 30)
        : const Duration(minutes: 5);

    _locationTimer = Timer.periodic(duration, (timer) {
      _updateLocation();
    });
  }

  Future<void> _checkAndRequestPermission() async {
    bool serviceEnabled;
    LocationPermission permission;

    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      return;
    }

    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        return;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      return;
    }

    await _updateLocation();
    _restartTimer();
    _fitBothPartners();
  }

  Future<void> _updateLocation() async {
    try {
      final permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
        return;
      }

      final Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 10),
      );

      if (_lastUploadedPosition != null) {
        final double distance = Geolocator.distanceBetween(
          _lastUploadedPosition!.latitude,
          _lastUploadedPosition!.longitude,
          position.latitude,
          position.longitude,
        );
        if (distance < 10.0) {
          return;
        }
      }

      await ref.read(locationProvider.notifier).updateMyLocation(
        position.latitude,
        position.longitude,
        UserLocationStatus.moving,
      );
      _lastUploadedPosition = position;
    } catch (_) {}
  }

  bool _checkIsOnline(DateTime? updatedAt) {
    if (updatedAt == null) return false;
    final difference = DateTime.now().toUtc().difference(updatedAt.toUtc());
    return difference.inMinutes.abs() < 5;
  }

  Future<ui.Image> _loadUiImage(String url) async {
    final Completer<ui.Image> completer = Completer();
    final ImageProvider imageProvider = url.startsWith('http')
        ? NetworkImage(url)
        : FileImage(File(url)) as ImageProvider;
    final ImageStream stream = imageProvider.resolve(ImageConfiguration.empty);
    late ImageStreamListener listener;
    listener = ImageStreamListener(
      (ImageInfo info, bool _) {
        completer.complete(info.image);
        stream.removeListener(listener);
      },
      onError: (dynamic exception, StackTrace? stackTrace) {
        completer.completeError(exception);
        stream.removeListener(listener);
      },
    );
    stream.addListener(listener);
    return completer.future;
  }

  Future<BitmapDescriptor> _createPartnerMarkerWithScale(
    ui.Image? image,
    bool isOnline,
    double size,
    String fallbackName,
    double devicePixelRatio,
  ) async {
    final ui.PictureRecorder recorder = ui.PictureRecorder();
    final Canvas canvas = Canvas(recorder);
    
    // Geometry calculations
    final double centerX = size / 2.0;
    final double centerY = size * 0.4;
    final double circleRadius = size * 0.38;
    
    // Draw Shadow for the Pin
    final Path pinPath = Path();
    pinPath.addOval(Rect.fromCircle(center: Offset(centerX, centerY), radius: circleRadius));
    
    final Path pointerPath = Path();
    pointerPath.moveTo(centerX - size * 0.12, centerY + circleRadius * 0.8);
    pointerPath.lineTo(centerX, size * 0.95);
    pointerPath.lineTo(centerX + size * 0.12, centerY + circleRadius * 0.8);
    pointerPath.close();
    
    final Path borderPath = Path.combine(PathOperation.union, pinPath, pointerPath);
    
    final Paint shadowPaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.2)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, size * 0.04)
      ..isAntiAlias = true;
      
    canvas.save();
    canvas.translate(0, size * 0.03);
    canvas.drawPath(borderPath, shadowPaint);
    canvas.restore();

    // Draw Crimson Border
    final Paint borderPaint = Paint()
      ..color = const Color(0xFFCC0B3F)
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;
    canvas.drawPath(borderPath, borderPaint);

    // Draw Inner White Circle
    final Paint innerWhitePaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;
    final double innerRadius = circleRadius - (size * 0.05);
    canvas.drawCircle(Offset(centerX, centerY), innerRadius, innerWhitePaint);

    if (image != null) {
      canvas.save();
      final Path clipPath = Path()
        ..addOval(Rect.fromCircle(center: Offset(centerX, centerY), radius: innerRadius - 2));
      canvas.clipPath(clipPath);

      final double imgWidth = image.width.toDouble();
      final double imgHeight = image.height.toDouble();
      final double scale = (innerRadius - 2) * 2.0 / (imgWidth < imgHeight ? imgWidth : imgHeight);
      final double dx = centerX - (imgWidth * scale) / 2.0;
      final double dy = centerY - (imgHeight * scale) / 2.0;

      canvas.translate(dx, dy);
      canvas.scale(scale);
      canvas.drawImage(image, Offset.zero, Paint());
      canvas.restore();
    } else {
      // Draw a neat vector heart icon fallback instead of emoji text
      final double heartSize = innerRadius * 1.1;
      final double hx = centerX - heartSize / 2.0;
      final double hy = centerY - heartSize * 0.45;
      
      final Path heartPath = Path();
      heartPath.moveTo(hx + heartSize * 0.5, hy + heartSize * 0.25);
      heartPath.cubicTo(
        hx + heartSize * 0.15, hy,
        hx - heartSize * 0.05, hy + heartSize * 0.45,
        hx + heartSize * 0.5, hy + heartSize * 0.9,
      );
      heartPath.cubicTo(
        hx + heartSize * 1.05, hy + heartSize * 0.45,
        hx + heartSize * 0.85, hy,
        hx + heartSize * 0.5, hy + heartSize * 0.25,
      );
      
      final Paint heartPaint = Paint()
        ..color = const Color(0xFFCC0B3F)
        ..style = PaintingStyle.fill
        ..isAntiAlias = true;
      canvas.drawPath(heartPath, heartPaint);
    }

    // Draw Online Green Dot Indicator
    if (isOnline) {
      final Paint greenDotPaint = Paint()
        ..color = const Color(0xFF22C55E)
        ..style = PaintingStyle.fill
        ..isAntiAlias = true;
      final Paint greenDotBorderPaint = Paint()
        ..color = Colors.white
        ..style = PaintingStyle.fill
        ..isAntiAlias = true;

      final double dotRadius = size * 0.08;
      final double dotCenterX = centerX + circleRadius * 0.7;
      final double dotCenterY = centerY - circleRadius * 0.7;
      
      canvas.drawCircle(Offset(dotCenterX, dotCenterY), dotRadius + (size * 0.02), greenDotBorderPaint);
      canvas.drawCircle(Offset(dotCenterX, dotCenterY), dotRadius, greenDotPaint);
    }

    final ui.Picture picture = recorder.endRecording();
    final ui.Image markerImage = await picture.toImage(size.toInt(), size.toInt());
    final ByteData? byteData = await markerImage.toByteData(format: ui.ImageByteFormat.png);
    return BitmapDescriptor.bytes(
      byteData!.buffer.asUint8List(),
      imagePixelRatio: devicePixelRatio,
    );
  }

  Future<BitmapDescriptor> _createMomentMarker(ui.Image? image, double devicePixelRatio) async {
    final double sizeDp = 55.0;
    final double size = sizeDp * devicePixelRatio;
    final double radius = size / 2.0;

    final ui.PictureRecorder recorder = ui.PictureRecorder();
    final Canvas canvas = Canvas(recorder);

    // Shadow
    final Paint shadowPaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.15)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, size * 0.05);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(size * 0.05, size * 0.05, size * 0.9, size * 0.9),
        Radius.circular(size * 0.2),
      ),
      shadowPaint,
    );

    // White border
    final Paint borderPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(size * 0.05, size * 0.05, size * 0.9, size * 0.9),
        Radius.circular(size * 0.2),
      ),
      borderPaint,
    );

    if (image != null) {
      canvas.save();
      final Path clipPath = Path()
        ..addRRect(RRect.fromRectAndRadius(
          Rect.fromLTWH(size * 0.1, size * 0.1, size * 0.8, size * 0.8),
          Radius.circular(size * 0.15),
        ));
      canvas.clipPath(clipPath);

      final double imgWidth = image.width.toDouble();
      final double imgHeight = image.height.toDouble();
      final double scale = (size * 0.8) / (imgWidth < imgHeight ? imgWidth : imgHeight);
      final double dx = radius - (imgWidth * scale) / 2.0;
      final double dy = radius - (imgHeight * scale) / 2.0;

      canvas.translate(dx, dy);
      canvas.scale(scale);
      canvas.drawImage(image, Offset.zero, Paint());
      canvas.restore();
    } else {
      final Paint bgPaint = Paint()..color = const Color(0xFFFFF5F7);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(size * 0.1, size * 0.1, size * 0.8, size * 0.8),
          Radius.circular(size * 0.15),
        ),
        bgPaint,
      );
      final TextPainter textPainter = TextPainter(
        text: TextSpan(
          text: '📸',
          style: TextStyle(fontSize: size * 0.3),
        ),
        textDirection: ui.TextDirection.ltr,
      )..layout();
      textPainter.paint(
        canvas,
        Offset(radius - textPainter.width / 2.0, radius - textPainter.height / 2.0),
      );
    }

    final ui.Picture picture = recorder.endRecording();
    final ui.Image markerImage = await picture.toImage(size.toInt(), size.toInt());
    final ByteData? byteData = await markerImage.toByteData(format: ui.ImageByteFormat.png);
    return BitmapDescriptor.bytes(
      byteData!.buffer.asUint8List(),
      imagePixelRatio: devicePixelRatio,
    );
  }

  Future<BitmapDescriptor> _createClusterMarker(int count, double devicePixelRatio) async {
    final double sizeDp = 45.0;
    final double size = sizeDp * devicePixelRatio;
    final double radius = size / 2.0;

    final ui.PictureRecorder recorder = ui.PictureRecorder();
    final Canvas canvas = Canvas(recorder);

    final Paint shadowPaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.15)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, size * 0.04);
    canvas.drawCircle(Offset(radius, radius + size * 0.02), radius - size * 0.05, shadowPaint);

    final Paint bgPaint = Paint()
      ..color = const Color(0xFFCC0B3F)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(radius, radius), radius - size * 0.05, bgPaint);

    final Paint borderPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = size * 0.05;
    canvas.drawCircle(Offset(radius, radius), radius - size * 0.05, borderPaint);

    final TextPainter textPainter = TextPainter(
      text: TextSpan(
        text: '+$count',
        style: TextStyle(
          color: Colors.white,
          fontSize: size * 0.3,
          fontWeight: FontWeight.bold,
        ),
      ),
      textDirection: ui.TextDirection.ltr,
    )..layout();
    textPainter.paint(
      canvas,
      Offset(radius - textPainter.width / 2.0, radius - textPainter.height / 2.0),
    );

    final ui.Picture picture = recorder.endRecording();
    final ui.Image markerImage = await picture.toImage(size.toInt(), size.toInt());
    final ByteData? byteData = await markerImage.toByteData(format: ui.ImageByteFormat.png);
    return BitmapDescriptor.bytes(
      byteData!.buffer.asUint8List(),
      imagePixelRatio: devicePixelRatio,
    );
  }

  Future<void> _updateMarkerIconsForZoom(double zoom) async {
    if (!mounted) return;
    final double devicePixelRatio = MediaQuery.of(context).devicePixelRatio;

    double sizeDp;
    if (zoom >= 16) {
      sizeDp = 64.0;
    } else if (zoom >= 14) {
      sizeDp = 52.0;
    } else if (zoom >= 12) {
      sizeDp = 42.0;
    } else if (zoom >= 10) {
      sizeDp = 32.0;
    } else {
      sizeDp = 24.0;
    }

    final double size = sizeDp * devicePixelRatio;
    final auth = ref.read(authProvider);

    if (auth.user != null) {
      final selfIcon = await _createPartnerMarkerWithScale(
        _selfImage,
        true,
        size,
        auth.user!.name,
        devicePixelRatio,
      );
      if (mounted) {
        setState(() {
          _markerIcons['self'] = selfIcon;
        });
      }
    }

    if (auth.partner != null) {
      final locState = ref.read(locationProvider);
      final isOnline = _checkIsOnline(locState.partnerLocation?.updatedAt);
      final partnerIcon = await _createPartnerMarkerWithScale(
        _partnerImage,
        isOnline,
        size,
        auth.partner!.name,
        devicePixelRatio,
      );
      if (mounted) {
        setState(() {
          _markerIcons['partner'] = partnerIcon;
        });
      }
    }
  }

  Future<void> _loadMarkerIcons() async {
    final auth = ref.read(authProvider);
    final user = auth.user;
    final partner = auth.partner;

    // 1. Immediately update markers with whatever we currently have (fallbacks if images are null)
    await _updateMarkerIconsForZoom(_currentZoom);

    // 2. Concurrently load the user's avatar and update the marker when it completes
    if (user != null && user.avatarUrl.isNotEmpty) {
      _loadUiImage(user.avatarUrl).then((img) {
        _selfImage = img;
        _updateMarkerIconsForZoom(_currentZoom);
      }).catchError((_) {});
    }

    // 3. Concurrently load the partner's avatar and update the marker when it completes
    if (partner != null && partner.avatarUrl.isNotEmpty) {
      _loadUiImage(partner.avatarUrl).then((img) {
        _partnerImage = img;
        _updateMarkerIconsForZoom(_currentZoom);
      }).catchError((_) {});
    }

    // 4. Load the moment markers
    final moments = ref.read(momentsProvider).moments;
    _loadMomentMarkerIcons(moments);
  }

  Future<void> _loadMomentMarkerIcons(List<MomentModel> moments) async {
    if (!mounted) return;
    final double devicePixelRatio = MediaQuery.of(context).devicePixelRatio;

    for (final moment in moments) {
      if (moment.lat == null || moment.lng == null) continue;

      final bool hasPhoto = moment.photoUrl.isNotEmpty && moment.photoUrl != 'milestone';
      final bool alreadyLoaded = _loadedMomentPhotos.contains(moment.id);

      if (alreadyLoaded) continue;
      if (!hasPhoto && _markerIcons.containsKey('moment_${moment.id}')) continue;

      ui.Image? img;
      bool success = false;

      if (hasPhoto) {
        try {
          img = await _loadUiImage(moment.photoUrl);
          success = true;
        } catch (_) {}
      }

      if (success) {
        _loadedMomentPhotos.add(moment.id);
      }

      final icon = await _createMomentMarker(img, devicePixelRatio);
      if (mounted) {
        setState(() {
          _markerIcons['moment_${moment.id}'] = icon;
        });
      }
    }
    _updateClusteredMarkers();
  }

  Future<void> _updatePartnerMarkerIcon(LocationModel? loc) async {
    final partner = ref.read(authProvider).partner;
    if (partner != null) {
      if (partner.avatarUrl.isNotEmpty && _partnerImage == null) {
        _loadUiImage(partner.avatarUrl).then((img) {
          _partnerImage = img;
          _updatePartnerMarkerIcon(loc);
        }).catchError((_) {});
      }

      if (!mounted) return;
      final double devicePixelRatio = MediaQuery.of(context).devicePixelRatio;

      double sizeDp;
      if (_currentZoom >= 16) {
        sizeDp = 64.0;
      } else if (_currentZoom >= 14) {
        sizeDp = 52.0;
      } else if (_currentZoom >= 12) {
        sizeDp = 42.0;
      } else if (_currentZoom >= 10) {
        sizeDp = 32.0;
      } else {
        sizeDp = 24.0;
      }

      final double size = sizeDp * devicePixelRatio;
      final isOnline = _checkIsOnline(loc?.updatedAt);
      
      final icon = await _createPartnerMarkerWithScale(
        _partnerImage,
        isOnline,
        size,
        partner.name,
        devicePixelRatio,
      );
      if (mounted) {
        setState(() {
          _markerIcons['partner'] = icon;
        });
      }
    }
  }

  List<ClusterItem> _clusterMoments(List<MomentModel> moments, double zoom) {
    if (moments.isEmpty) return [];

    final double threshold = 1.5 / math.pow(2.0, zoom);
    final List<ClusterItem> clusters = [];

    for (final moment in moments) {
      if (moment.lat == null || moment.lng == null) continue;

      bool addedToCluster = false;
      for (final cluster in clusters) {
        final double distLat = (cluster.lat - moment.lat!).abs();
        final double distLng = (cluster.lng - moment.lng!).abs();
        if (distLat < threshold && distLng < threshold) {
          cluster.moments.add(moment);
          addedToCluster = true;
          break;
        }
      }

      if (!addedToCluster) {
        clusters.add(ClusterItem(
          moments: [moment],
          lat: moment.lat!,
          lng: moment.lng!,
        ));
      }
    }

    return clusters;
  }

  Future<void> _loadClusterIconIfNeeded(int count) async {
    if (_clusterIcons.containsKey(count)) return;
    if (!mounted) return;
    final double devicePixelRatio = MediaQuery.of(context).devicePixelRatio;
    final icon = await _createClusterMarker(count, devicePixelRatio);
    if (mounted) {
      setState(() {
        _clusterIcons[count] = icon;
        _updateClusteredMarkers();
      });
    }
  }

  void _updateClusteredMarkers() {
    final moments = ref.read(momentsProvider).moments;
    final clusters = _clusterMoments(moments, _currentZoom);

    _clusteredMarkers.clear();

    for (final cluster in clusters) {
      if (cluster.moments.length == 1) {
        final moment = cluster.moments.first;
        final icon = _markerIcons['moment_${moment.id}'];

        _clusteredMarkers.add(
          Marker(
            markerId: MarkerId('moment_${moment.id}'),
            position: LatLng(cluster.lat, cluster.lng),
            icon: icon ?? BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueOrange),
            onTap: () => _showMomentBottomSheet(moment),
          ),
        );
      } else {
        final count = cluster.moments.length;
        final icon = _clusterIcons[count];
        if (icon == null) {
          _loadClusterIconIfNeeded(count);
        }

        _clusteredMarkers.add(
          Marker(
            markerId: MarkerId('cluster_${cluster.lat}_${cluster.lng}'),
            position: LatLng(cluster.lat, cluster.lng),
            icon: icon ?? BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueOrange),
            onTap: () {
              _mapController?.animateCamera(
                CameraUpdate.newLatLngZoom(
                  LatLng(cluster.lat, cluster.lng),
                  _currentZoom + 2.0,
                ),
              );
            },
          ),
        );
      }
    }
  }

  void _fitBothPartners() {
    final locState = ref.read(locationProvider);
    final myLoc = locState.myLocation;
    final partnerLoc = locState.partnerLocation;

    if (_mapController == null) return;

    if (myLoc != null && partnerLoc != null) {
      final bounds = LatLngBounds(
        southwest: LatLng(
          math.min(myLoc.lat, partnerLoc.lat),
          math.min(myLoc.lng, partnerLoc.lng),
        ),
        northeast: LatLng(
          math.max(myLoc.lat, partnerLoc.lat),
          math.max(myLoc.lng, partnerLoc.lng),
        ),
      );

      _mapController!.animateCamera(
        CameraUpdate.newLatLngBounds(bounds, 100.0),
      );
    } else if (myLoc != null) {
      _mapController!.animateCamera(
        CameraUpdate.newLatLngZoom(LatLng(myLoc.lat, myLoc.lng), 14.0),
      );
    } else if (partnerLoc != null) {
      _mapController!.animateCamera(
        CameraUpdate.newLatLngZoom(LatLng(partnerLoc.lat, partnerLoc.lng), 14.0),
      );
    }
  }

  void _showPartnerBottomSheet(UserModel partner, LocationModel partnerLoc) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _PartnerDetailCard(
        partner: partner,
        partnerLoc: partnerLoc,
        myPos: _lastUploadedPosition,
        isDark: isDark,
      ),
    );
  }

  void _showMomentBottomSheet(MomentModel moment) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _MomentDetailCard(
        moment: moment,
        isDark: isDark,
      ),
    );
  }

  void _showSelfBottomSheet(UserModel user) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? AppColors.darkSurfaceElevated : Colors.white;
    final textPrimary = isDark ? AppColors.darkTextPrimary : const Color(0xFF1D1B20);
    final textSecondary = isDark ? AppColors.darkTextSecondary : const Color(0xFF7D7A74);

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: BoxDecoration(
          color: bg,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(28),
            topRight: Radius.circular(28),
          ),
        ),
        padding: const EdgeInsets.only(top: 12, left: 20, right: 20, bottom: 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: textSecondary.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                AppAvatar(
                  radius: 28,
                  url: user.avatarUrl,
                  fallbackLetter: user.name,
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user.name,
                        style: GoogleFonts.manrope(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Это вы (делитесь геопозицией) 📍',
                        style: GoogleFonts.manrope(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  int _getZoomBucket(double zoom) {
    if (zoom >= 16) return 1;
    if (zoom >= 14) return 2;
    if (zoom >= 12) return 3;
    if (zoom >= 10) return 4;
    return 5;
  }

  void _onCameraIdle() {
    if (_mapController == null) return;

    _mapController!.getZoomLevel().then((zoom) {
      if (mounted) {
        final bucket = _getZoomBucket(zoom);
        final bucketChanged = bucket != _lastZoomBucket;

        setState(() {
          _currentZoom = zoom;
          _lastZoomBucket = bucket;
          _updateClusteredMarkers();
        });

        if (bucketChanged) {
          _updateMarkerIconsForZoom(zoom);
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final locState = ref.watch(locationProvider);
    final authState = ref.watch(authProvider);

    final myLoc = locState.myLocation;
    final partnerLoc = locState.partnerLocation;
    final partnerUser = authState.partner;

    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final textPrimary = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;

    ref.listen(locationProvider, (prev, next) {
      if (next.partnerLocation != prev?.partnerLocation) {
        _updatePartnerMarkerIcon(next.partnerLocation);
      }
    });

    ref.listen(momentsProvider, (prev, next) {
      if (next.moments != prev?.moments) {
        _loadMomentMarkerIcons(next.moments);
      }
    });

    ref.listen(authProvider, (prev, next) {
      if (next.user?.avatarUrl != prev?.user?.avatarUrl ||
          next.partner?.avatarUrl != prev?.partner?.avatarUrl ||
          next.user?.name != prev?.user?.name ||
          next.partner?.name != prev?.partner?.name) {
        _selfImage = null;
        _partnerImage = null;
        _loadMarkerIcons();
      }
    });

    final Set<Marker> markers = {};

    if (myLoc != null) {
      final selfIcon = _markerIcons['self'];
      markers.add(
        Marker(
          markerId: const MarkerId('self'),
          position: LatLng(myLoc.lat, myLoc.lng),
          icon: selfIcon ?? BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRose),
          onTap: () {
            if (authState.user != null) {
              _showSelfBottomSheet(authState.user!);
            }
          },
        ),
      );
    }

    if (partnerLoc != null && partnerUser != null) {
      final partnerIcon = _markerIcons['partner'];
      markers.add(
        Marker(
          markerId: const MarkerId('partner'),
          position: LatLng(partnerLoc.lat, partnerLoc.lng),
          icon: partnerIcon ?? BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRose),
          onTap: () => _showPartnerBottomSheet(partnerUser, partnerLoc),
        ),
      );
    }

    markers.addAll(_clusteredMarkers);

    LatLng initialCenter = const LatLng(55.7558, 37.6173);
    if (myLoc != null) {
      initialCenter = LatLng(myLoc.lat, myLoc.lng);
    } else if (partnerLoc != null) {
      initialCenter = LatLng(partnerLoc.lat, partnerLoc.lng);
    }

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.lightBackground,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.menu_rounded, color: Color(0xFFF35C38), size: 26),
          onPressed: () => Scaffold.of(context).openDrawer(),
        ),
        title: Text(
          'Карта отношений',
          style: GoogleFonts.manrope(
            fontWeight: FontWeight.w800,
            fontSize: 24,
            color: textPrimary,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
      ),
      body: Stack(
        children: [
          GoogleMap(
            initialCameraPosition: CameraPosition(
              target: initialCenter,
              zoom: _currentZoom,
            ),
            style: _minimalMapStyle,
            markers: markers,
            onMapCreated: (controller) {
              _mapController = controller;
              _fitBothPartners();
            },
            onCameraMove: (pos) => _currentZoom = pos.zoom,
            onCameraIdle: _onCameraIdle,
            myLocationEnabled: false,
            myLocationButtonEnabled: false,
            zoomControlsEnabled: false,
            mapToolbarEnabled: false,
          ),

          // Map Action Buttons Stacked in bottom-right corner
          Positioned(
            bottom: 24,
            right: 16,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _MapRoundButton(
                  icon: Icons.people_rounded,
                  onPressed: _fitBothPartners,
                  isDark: isDark,
                ),
                const SizedBox(height: 12),
                _MapRoundButton(
                  icon: Icons.my_location_rounded,
                  onPressed: () {
                    final myLoc = ref.read(locationProvider).myLocation;
                    if (myLoc != null && _mapController != null) {
                      _mapController!.animateCamera(
                        CameraUpdate.newLatLngZoom(LatLng(myLoc.lat, myLoc.lng), 15.0),
                      );
                    } else {
                      AppToast.show(context, 'Ваши координаты еще не загружены 📍', isError: true);
                    }
                  },
                  isDark: isDark,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MapRoundButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onPressed;
  final bool isDark;

  const _MapRoundButton({
    required this.icon,
    required this.onPressed,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final bg = isDark ? AppColors.darkSurfaceElevated : Colors.white;
    final borderCol = isDark ? AppColors.darkBorder : const Color(0xFFFAF0EB);
    final iconColor = const Color(0xFFF35C38);

    return Container(
      width: 50,
      height: 50,
      decoration: BoxDecoration(
        color: bg,
        shape: BoxShape.circle,
        border: Border.all(color: borderCol, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: Icon(
            icon,
            color: iconColor,
            size: 24,
          ),
        ),
      ),
    );
  }
}

class _MomentDetailCard extends StatelessWidget {
  final MomentModel moment;
  final bool isDark;

  const _MomentDetailCard({
    required this.moment,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final bg = isDark ? AppColors.darkSurfaceElevated : Colors.white;
    final textPrimary = isDark ? AppColors.darkTextPrimary : const Color(0xFF1D1B20);
    final textSecondary = isDark ? AppColors.darkTextSecondary : const Color(0xFF7D7A74);
    final parts = moment.description.split('\n');
    final title = parts.isNotEmpty ? parts[0] : 'Момент';
    final dateStr = DateFormat('d MMMM yyyy', 'ru').format(moment.createdAt);

    final isMilestone = moment.photoUrl == 'milestone';
    final isLocalFile = !isMilestone &&
        moment.photoUrl.isNotEmpty &&
        !moment.photoUrl.startsWith('http');

    return Container(
      decoration: BoxDecoration(
        color: bg,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(28),
          topRight: Radius.circular(28),
        ),
      ),
      padding: const EdgeInsets.only(top: 12, left: 20, right: 20, bottom: 28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: textSecondary.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 20),

          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: SizedBox(
              height: 200,
              width: double.infinity,
              child: isMilestone
                  ? Container(
                      color: isDark ? const Color(0xFF2C1B20) : const Color(0xFFFAF0EB),
                      child: Icon(Icons.favorite_rounded, color: const Color(0xFFF35C38), size: 64),
                    )
                  : isLocalFile
                      ? Image.file(
                          File(moment.photoUrl),
                          fit: BoxFit.cover,
                        )
                      : CachedNetworkImage(
                          imageUrl: moment.photoUrl,
                          fit: BoxFit.cover,
                          placeholder: (context, url) => Container(
                            color: isDark ? AppColors.darkSurface : AppColors.neutral100,
                            child: const Center(child: CircularProgressIndicator()),
                          ),
                          errorWidget: (context, url, error) => Container(
                            color: isDark ? AppColors.darkSurface : AppColors.neutral100,
                            child: const Icon(Icons.broken_image, size: 48),
                          ),
                        ),
            ),
          ),
          const SizedBox(height: 16),

          Text(
            title,
            style: GoogleFonts.manrope(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: textPrimary,
            ),
          ),
          const SizedBox(height: 6),

          Row(
            children: [
              if (moment.locationName != null && moment.locationName!.isNotEmpty) ...[
                const Icon(Icons.location_on_rounded, color: Color(0xFFF35C38), size: 16),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    moment.locationName!,
                    style: GoogleFonts.manrope(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: textSecondary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 12),
              ],
              Icon(Icons.calendar_today_rounded, color: textSecondary, size: 14),
              const SizedBox(width: 4),
              Text(
                dateStr,
                style: GoogleFonts.manrope(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => MomentDetailScreen.single(moment: moment),
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFF35C38),
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
              ),
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
            child: Text(
              'Открыть момент →',
              style: GoogleFonts.manrope(
                fontWeight: FontWeight.w800,
                fontSize: 15,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PartnerDetailCard extends StatelessWidget {
  final UserModel partner;
  final LocationModel partnerLoc;
  final Position? myPos;
  final bool isDark;

  const _PartnerDetailCard({
    required this.partner,
    required this.partnerLoc,
    required this.myPos,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final bg = isDark ? AppColors.darkSurfaceElevated : Colors.white;
    final textPrimary = isDark ? AppColors.darkTextPrimary : const Color(0xFF1D1B20);
    final textSecondary = isDark ? AppColors.darkTextSecondary : const Color(0xFF7D7A74);
    final borderCol = isDark ? AppColors.darkBorder : const Color(0xFFFAF0EB);

    String distanceStr = 'Местоположение неизвестно';
    if (myPos != null) {
      final double distance = Geolocator.distanceBetween(
        myPos!.latitude,
        myPos!.longitude,
        partnerLoc.lat,
        partnerLoc.lng,
      );
      if (distance < 1000) {
        distanceStr = '${distance.toStringAsFixed(0)} м от тебя';
      } else {
        distanceStr = '${(distance / 1000).toStringAsFixed(1)} км от тебя';
      }
    }

    final diff = DateTime.now().difference(partnerLoc.updatedAt);
    String activeStatus;
    if (diff.inMinutes < 1) {
      activeStatus = 'Активен(а) сейчас';
    } else if (diff.inMinutes < 60) {
      activeStatus = 'Был(а) активен(а) ${diff.inMinutes} мин. назад';
    } else if (diff.inHours < 24) {
      activeStatus = 'Был(а) активен(а) ${diff.inHours} ч. назад';
    } else {
      activeStatus = 'Был(а) активен(а) ${diff.inDays} д. назад';
    }

    return Container(
      decoration: BoxDecoration(
        color: bg,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(28),
          topRight: Radius.circular(28),
        ),
      ),
      padding: const EdgeInsets.only(top: 12, left: 20, right: 20, bottom: 28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: textSecondary.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 20),

          Row(
            children: [
              AppAvatar(
                radius: 28,
                url: partner.avatarUrl,
                fallbackLetter: partner.name,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      partner.name,
                      style: GoogleFonts.manrope(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      activeStatus,
                      style: GoogleFonts.manrope(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isDark ? AppColors.darkSurface : const Color(0xFFFAF0EB),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isDark ? AppColors.darkBorder : const Color(0xFFFDECE5),
                width: 1.0,
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.directions_run_rounded,
                  color: Color(0xFFF35C38),
                  size: 24,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    distanceStr,
                    style: GoogleFonts.manrope(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          ElevatedButton.icon(
            onPressed: () async {
              if (myPos != null) {
                final url = Uri.parse(
                  'https://www.google.com/maps/dir/?api=1&origin=${myPos!.latitude},${myPos!.longitude}&destination=${partnerLoc.lat},${partnerLoc.lng}&travelmode=driving'
                );
                if (await canLaunchUrl(url)) {
                  await launchUrl(url, mode: LaunchMode.externalApplication);
                } else {
                  if (context.mounted) {
                    AppToast.show(context, 'Не удалось открыть карту 🗺️', isError: true);
                  }
                }
              } else {
                AppToast.show(context, 'Ваше текущее местоположение неизвестно 📍', isError: true);
              }
            },
            icon: const Icon(Icons.navigation_rounded, color: Colors.white, size: 20),
            label: Text(
              'Маршрут',
              style: GoogleFonts.manrope(
                fontWeight: FontWeight.w800,
                fontSize: 15,
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFF35C38),
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
              ),
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
          ),
        ],
      ),
    );
  }
}
