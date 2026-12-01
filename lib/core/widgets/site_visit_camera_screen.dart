import 'dart:io';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../utils/location_helper.dart';

class SiteVisitCaptureResult {
  final File file;
  final double latitude;
  final double longitude;
  final String datetime;
  final String address;

  const SiteVisitCaptureResult({
    required this.file,
    required this.latitude,
    required this.longitude,
    required this.datetime,
    required this.address,
  });
}

class SiteVisitCameraScreen extends StatefulWidget {
  const SiteVisitCameraScreen({super.key});

  @override
  State<SiteVisitCameraScreen> createState() => _SiteVisitCameraScreenState();
}

class _SiteVisitCameraScreenState extends State<SiteVisitCameraScreen> {
  List<CameraDescription> _cameras = [];
  int _selectedCameraIndex = 0;
  CameraController? _controller;
  bool _isInitializingCamera = true;
  bool _isCapturing = false;
  String? _cameraError;

  DeviceLocationData? _locationData;
  bool _isLoadingLocation = true;
  String? _locationError;
  late String _formattedDateTime;

  @override
  void initState() {
    super.initState();
    _formattedDateTime = DateFormat(
      'yyyy-MM-dd HH:mm:ss',
    ).format(DateTime.now());
    _initCamera();
    _loadLocation();
  }

  Future<void> _initCamera({int? cameraIndex}) async {
    setState(() {
      _isInitializingCamera = true;
      _cameraError = null;
    });

    try {
      if (_cameras.isEmpty) {
        _cameras = await availableCameras();
      }
      if (_cameras.isEmpty) {
        setState(() {
          _cameraError = 'No camera found on this device.';
          _isInitializingCamera = false;
        });
        return;
      }

      if (cameraIndex != null) {
        _selectedCameraIndex = cameraIndex % _cameras.length;
      } else {
        final backIndex = _cameras.indexWhere(
          (c) => c.lensDirection == CameraLensDirection.back,
        );
        _selectedCameraIndex = backIndex >= 0 ? backIndex : 0;
      }

      final previousController = _controller;
      _controller = null;
      await previousController?.dispose();

      final controller = CameraController(
        _cameras[_selectedCameraIndex],
        ResolutionPreset.high,
        enableAudio: false,
      );
      await controller.initialize();

      if (!mounted) {
        await controller.dispose();
        return;
      }

      setState(() {
        _controller = controller;
        _isInitializingCamera = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _cameraError = 'Camera error: $e';
          _isInitializingCamera = false;
        });
      }
    }
  }

  Future<void> _switchCamera() async {
    if (_cameras.length < 2 || _isInitializingCamera || _isCapturing) return;
    final currentLens = _cameras[_selectedCameraIndex].lensDirection;
    final targetLens = currentLens == CameraLensDirection.back
        ? CameraLensDirection.front
        : CameraLensDirection.back;
    int nextIndex = _cameras.indexWhere((c) => c.lensDirection == targetLens);
    if (nextIndex < 0) {
      nextIndex = (_selectedCameraIndex + 1) % _cameras.length;
    }
    await _initCamera(cameraIndex: nextIndex);
  }

  Future<void> _loadLocation() async {
    setState(() {
      _isLoadingLocation = true;
      _locationError = null;
    });
    try {
      final loc = await LocationHelper.fetchCurrentLocationWithAddress();
      if (mounted) {
        setState(() {
          _locationData = loc;
          _isLoadingLocation = false;
          _formattedDateTime = DateFormat(
            'yyyy-MM-dd HH:mm:ss',
          ).format(DateTime.now());
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _locationError = e.toString().replaceAll('Exception: ', '');
          _isLoadingLocation = false;
        });
      }
    }
  }

  Future<void> _capturePhoto() async {
    if (_controller == null ||
        !_controller!.value.isInitialized ||
        _isCapturing) {
      return;
    }

    setState(() => _isCapturing = true);

    try {
      final xFile = await _controller!.takePicture();
      final nowStr = DateFormat('yyyy-MM-dd HH:mm:ss').format(DateTime.now());

      var loc = _locationData;
      if (loc == null) {
        try {
          loc = await LocationHelper.fetchCurrentLocationWithAddress();
        } catch (e) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(e.toString().replaceAll('Exception: ', '')),
                backgroundColor: Colors.red,
              ),
            );
            setState(() => _isCapturing = false);
          }
          return;
        }
      }

      if (loc == null) {
        if (mounted) setState(() => _isCapturing = false);
        return;
      }

      if (mounted) {
        Navigator.pop(
          context,
          SiteVisitCaptureResult(
            file: File(xFile.path),
            latitude: loc.latitude,
            longitude: loc.longitude,
            datetime: nowStr,
            address: loc.address,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Capture failed: $e')),
        );
        setState(() => _isCapturing = false);
      }
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (_isInitializingCamera)
              const Center(
                child: CircularProgressIndicator(color: Colors.white),
              )
            else if (_cameraError != null)
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    _cameraError!,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.montserrat(color: Colors.white),
                  ),
                ),
              )
            else if (_controller != null && _controller!.value.isInitialized)
              Center(child: CameraPreview(_controller!)),

            // Top bar: Back + Front/Rear Camera Switch
            Positioned(
              top: 12,
              left: 12,
              right: 12,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  CircleAvatar(
                    backgroundColor: Colors.black54,
                    child: IconButton(
                      icon: const Icon(Icons.close, color: Colors.white),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ),
                  if (_cameras.length > 1)
                    CircleAvatar(
                      backgroundColor: Colors.black54,
                      child: IconButton(
                        icon: const Icon(
                          Icons.cameraswitch_rounded,
                          color: Colors.white,
                        ),
                        tooltip: 'Switch Front / Rear Camera',
                        onPressed: _switchCamera,
                      ),
                    ),
                ],
              ),
            ),

            // Bottom Location Address + Capture Button
            Positioned(
              left: 16,
              right: 16,
              bottom: 20,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.72),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.white24),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.location_on,
                          color: Colors.redAccent,
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _isLoadingLocation
                              ? Text(
                                  'Fetching GPS location & address...',
                                  style: GoogleFonts.montserrat(
                                    color: Colors.white70,
                                    fontSize: 11,
                                  ),
                                )
                              : _locationError != null
                                  ? Text(
                                      _locationError!,
                                      style: GoogleFonts.montserrat(
                                        color: Colors.orangeAccent,
                                        fontSize: 11,
                                      ),
                                    )
                                  : Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          _locationData?.address ?? '',
                                          style: GoogleFonts.montserrat(
                                            color: Colors.white,
                                            fontSize: 11,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          '${_locationData?.latitude.toStringAsFixed(6)}, ${_locationData?.longitude.toStringAsFixed(6)}  •  $_formattedDateTime',
                                          style: GoogleFonts.montserrat(
                                            color: Colors.white70,
                                            fontSize: 10,
                                          ),
                                        ),
                                      ],
                                    ),
                        ),
                        if (!_isLoadingLocation)
                          InkWell(
                            onTap: _loadLocation,
                            child: const Padding(
                              padding: EdgeInsets.only(left: 8),
                              child: Icon(
                                Icons.refresh,
                                color: Colors.white70,
                                size: 18,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  GestureDetector(
                    onTap: _isCapturing ? null : _capturePhoto,
                    child: Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 4),
                        color: Colors.white24,
                      ),
                      child: Center(
                        child: _isCapturing
                            ? const CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 3,
                              )
                            : Container(
                                width: 54,
                                height: 54,
                                decoration: const BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Colors.white,
                                ),
                              ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
