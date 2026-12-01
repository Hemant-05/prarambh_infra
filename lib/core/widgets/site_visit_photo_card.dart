import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../utils/location_helper.dart';
import 'full_screen_image_viewer.dart';

class SiteVisitPhotoCard extends StatefulWidget {
  final String imageUrl;
  final double? latitude;
  final double? longitude;
  final String? datetime;
  final String? initialAddress;
  final String heroTag;
  final double height;

  const SiteVisitPhotoCard({
    super.key,
    required this.imageUrl,
    this.latitude,
    this.longitude,
    this.datetime,
    this.initialAddress,
    required this.heroTag,
    this.height = 200,
  });

  @override
  State<SiteVisitPhotoCard> createState() => _SiteVisitPhotoCardState();
}

class _SiteVisitPhotoCardState extends State<SiteVisitPhotoCard> {
  String? _resolvedAddress;

  @override
  void initState() {
    super.initState();
    _resolveIfNeeded();
  }

  @override
  void didUpdateWidget(covariant SiteVisitPhotoCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.latitude != widget.latitude ||
        oldWidget.longitude != widget.longitude ||
        oldWidget.initialAddress != widget.initialAddress) {
      _resolvedAddress = null;
      _resolveIfNeeded();
    }
  }

  Future<void> _resolveIfNeeded() async {
    if (widget.initialAddress != null && widget.initialAddress!.isNotEmpty) {
      setState(() => _resolvedAddress = widget.initialAddress);
      return;
    }
    if (widget.latitude != null && widget.longitude != null) {
      final addr = await LocationHelper.resolveAddress(
        widget.latitude!,
        widget.longitude!,
      );
      if (mounted) {
        setState(() => _resolvedAddress = addr);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasCoords = widget.latitude != null && widget.longitude != null;
    final hasFooter =
        hasCoords || (widget.datetime != null && widget.datetime!.isNotEmpty);

    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Stack(
        children: [
          InkWell(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => FullScreenImageViewer(
                    imageUrl: widget.imageUrl,
                    heroTag: widget.heroTag,
                  ),
                ),
              );
            },
            child: Hero(
              tag: widget.heroTag,
              child: Image.network(
                widget.imageUrl,
                height: widget.height,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (c, e, s) => Container(
                  height: widget.height,
                  color: Colors.grey[200],
                  child: const Center(
                    child: Icon(Icons.broken_image, color: Colors.grey),
                  ),
                ),
              ),
            ),
          ),
          if (hasCoords)
            Positioned(
              top: 8,
              right: 8,
              child: Material(
                color: Colors.black.withValues(alpha: 0.65),
                shape: const CircleBorder(),
                child: IconButton(
                  icon: const Icon(
                    Icons.map_outlined,
                    color: Colors.white,
                    size: 20,
                  ),
                  tooltip: 'View Location on Map',
                  onPressed: () => LocationHelper.openInMaps(
                    context,
                    widget.latitude!,
                    widget.longitude!,
                  ),
                ),
              ),
            ),
          if (hasFooter)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                    colors: [
                      Colors.black.withValues(alpha: 0.85),
                      Colors.black.withValues(alpha: 0.55),
                    ],
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 1),
                      child: Icon(
                        Icons.location_on,
                        color: Colors.redAccent,
                        size: 14,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (hasCoords)
                            Text(
                              _resolvedAddress ??
                                  '${widget.latitude!.toStringAsFixed(6)}, ${widget.longitude!.toStringAsFixed(6)}',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.montserrat(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          if (widget.datetime != null &&
                              widget.datetime!.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 2),
                              child: Text(
                                widget.datetime!,
                                style: GoogleFonts.montserrat(
                                  color: Colors.white70,
                                  fontSize: 9,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
