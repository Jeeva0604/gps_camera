import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:latlong2/latlong.dart';
import 'package:share_plus/share_plus.dart';
import '../models/gps_photo_data.dart';
import '../services/review_service.dart';
import '../services/storage_service.dart';
import '../utils/app_design.dart';
import '../utils/toast_helper.dart';
import '../widgets/prominent_map_pin.dart';

class PreviewScreen extends StatefulWidget {
  final File photoFile;
  final GpsPhotoData gpsData;

  const PreviewScreen({
    super.key,
    required this.photoFile,
    required this.gpsData,
  });

  @override
  State<PreviewScreen> createState() => _PreviewScreenState();
}

class _PreviewScreenState extends State<PreviewScreen> {
  bool _isSaving = false;
  bool _isSaved = false;

  Future<void> _saveToGallery() async {
    if (_isSaving || _isSaved) return;

    setState(() {
      _isSaving = true;
    });

    final success = await StorageService.saveToGallery(widget.photoFile);

    if (!mounted) return;
    setState(() {
      _isSaving = false;
      _isSaved = success;
    });

    if (success) {
      ToastHelper.show('Photo saved to Downloads folder!');
      ReviewService.requestReviewAfterSave();
    } else {
      ToastHelper.show('Failed to save photo to Downloads.');
    }
  }

  static const String _playStoreUrl =
      'https://play.google.com/store/apps/details?id=com.jera.gps_camera';

  Future<void> _sharePhoto() async {
    await Share.shareXFiles(
      [XFile(widget.photoFile.path)],
      text:
          '📍 GPS Photo captured at ${widget.gpsData.formattedCoordinates} - ${widget.gpsData.fullAddress}\n\n📷 Captured with GPS Camera:\n$_playStoreUrl',
    );
  }

  void _showMetadataBottomSheet() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? AppDesign.darkSurface : Colors.white;
    final textPrimary =
        isDark ? AppDesign.darkTextPrimary : AppDesign.lightTextPrimary;
    final textSecondary =
        isDark ? AppDesign.darkTextSecondary : AppDesign.lightTextSecondary;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: cardBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 44,
                      height: 5,
                      decoration: BoxDecoration(
                        color: isDark ? Colors.white24 : Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(7),
                            decoration: BoxDecoration(
                              gradient: AppDesign.primaryGradient,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const HugeIcon(
                              icon: HugeIcons.strokeRoundedLocation01,
                              size: 18,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Location Snapshot',
                                style: TextStyle(
                                  color: textPrimary,
                                  fontSize: 16.5,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                'Embedded Photo Geodata',
                                style: TextStyle(
                                  color: textSecondary,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      IconButton(
                        icon: HugeIcon(
                          icon: HugeIcons.strokeRoundedCancel01,
                          color: textSecondary,
                          size: 20,
                        ),
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: SizedBox(
                      height: 180,
                      child: Stack(
                        children: [
                          FlutterMap(
                            options: MapOptions(
                              initialCenter: LatLng(
                                widget.gpsData.latitude,
                                widget.gpsData.longitude,
                              ),
                              initialZoom: 17.5,
                              interactionOptions: const InteractionOptions(
                                flags: InteractiveFlag.none,
                              ),
                            ),
                            children: [
                              TileLayer(
                                urlTemplate:
                                    'https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}',
                                userAgentPackageName: 'com.jera.gps_camera',
                                maxNativeZoom: 18,
                                fallbackUrl:
                                    'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                              ),
                            ],
                          ),
                          const Center(
                            child: ProminentMapPin(size: 28),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  _buildMetadataTile(
                    label: 'Coordinates',
                    value: widget.gpsData.formattedCoordinates,
                    icon: HugeIcons.strokeRoundedLocation01,
                    isDark: isDark,
                  ),
                  const SizedBox(height: 8),
                  _buildMetadataTile(
                    label: 'Address',
                    value: widget.gpsData.fullAddress,
                    icon: HugeIcons.strokeRoundedFlag01,
                    isDark: isDark,
                  ),
                  const SizedBox(height: 8),
                  _buildMetadataTile(
                    label: 'Captured Timestamp',
                    value: widget.gpsData.formattedDateTimeWithGmt,
                    icon: HugeIcons.strokeRoundedTime02,
                    isDark: isDark,
                  ),
                  if (widget.gpsData.altitude != 0.0) ...[
                    const SizedBox(height: 8),
                    _buildMetadataTile(
                      label: 'Altitude',
                      value:
                          '${widget.gpsData.altitude.toStringAsFixed(1)} m Above Sea Level',
                      icon: HugeIcons.strokeRoundedSatellite01,
                      isDark: isDark,
                    ),
                  ],
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildMetadataTile({
    required String label,
    required String value,
    required dynamic icon,
    required bool isDark,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: isDark ? AppDesign.darkCard : const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark ? AppDesign.darkBorder : AppDesign.lightBorder,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          HugeIcon(
            icon: icon,
            size: 18,
            color: AppDesign.accent,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: isDark
                        ? AppDesign.darkTextMuted
                        : AppDesign.lightTextMuted,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: isDark
                        ? AppDesign.darkTextPrimary
                        : AppDesign.lightTextPrimary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC);
    final textPrimary = isDark ? Colors.white : const Color(0xFF0F172A);

    isDark ? const Color(0xFF334155) : const Color(0xFFDCE7FC);
    final actionLabelColor =
        isDark ? const Color(0xFFCBD5E1) : const Color(0xFF1E293B);

    return Scaffold(
      backgroundColor: bgColor,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return Scrollbar(
              thumbVisibility: true,
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: constraints.maxHeight,
                  ),
                  child: IntrinsicHeight(
                    child: Column(
                      children: [
                        // Top App Bar
                        Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12.0, vertical: 8.0),
                          child: Row(
                            children: [
                              IconButton(
                                icon: HugeIcon(
                                  icon: HugeIcons.strokeRoundedArrowLeft01,
                                  color: textPrimary,
                                  size: 24,
                                ),
                                onPressed: () => Navigator.of(context).pop(),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'Image Preview',
                                style: TextStyle(
                                  color: textPrimary,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 18,
                                  letterSpacing: -0.3,
                                ),
                              ),
                              const Spacer(),
                              IconButton(
                                icon: HugeIcon(
                                  icon: HugeIcons.strokeRoundedMap,
                                  color: textPrimary,
                                  size: 24,
                                ),
                                onPressed: _showMetadataBottomSheet,
                              )
                            ],
                          ),
                        ),

                        // Main Image Container (takes flexible height, minimum 240 on small displays)
                        Expanded(
                          child: Container(
                            constraints: const BoxConstraints(minHeight: 240),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16.0, vertical: 4.0),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(20),
                              child: Container(
                                width: double.infinity,
                                color: isDark
                                    ? const Color(0xFF020617)
                                    : Colors.black,
                                child: InteractiveViewer(
                                  minScale: 0.8,
                                  maxScale: 4.0,
                                  child: Center(
                                    child: Image.file(
                                      widget.photoFile,
                                      fit: BoxFit.contain,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(height: 16),

                        // Bottom 4 Action Buttons Row: Download, Map Info, Share, Retake
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16.0),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              _buildActionSquareButton(
                                bgColor: const Color(0xFFDBEAFE),
                                icon: const HugeIcon(
                                  icon: HugeIcons.strokeRoundedMap,
                                  color: Color(0xFF2563EB),
                                  size: 26,
                                ),
                                label: 'Map Info',
                                labelColor: actionLabelColor,
                                onTap: _showMetadataBottomSheet,
                              ),
                              _buildActionSquareButton(
                                bgColor: const Color(0xFFEDE9FE),
                                icon: const HugeIcon(
                                  icon: HugeIcons.strokeRoundedShare08,
                                  color: Color(0xFF7C3AED),
                                  size: 26,
                                ),
                                label: 'Share',
                                labelColor: actionLabelColor,
                                onTap: _sharePhoto,
                              ),
                              _buildActionSquareButton(
                                bgColor: const Color(0xFFDCFCE7),
                                icon: const HugeIcon(
                                  icon: HugeIcons.strokeRoundedRefresh,
                                  color: Color(0xFF059669),
                                  size: 26,
                                ),
                                label: 'Retake',
                                labelColor: actionLabelColor,
                                onTap: () => Navigator.of(context).pop(),
                              ),
                              _buildActionSquareButton(
                                bgColor: _isSaved
                                    ? Colors.green
                                    : const Color(0xFF2563EB),
                                icon: _isSaving
                                    ? const SizedBox(
                                        width: 22,
                                        height: 22,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2.2,
                                          color: Colors.white,
                                        ),
                                      )
                                    : HugeIcon(
                                        icon: _isSaved
                                            ? HugeIcons.strokeRoundedCheck
                                            : HugeIcons.strokeRoundedDownload01,
                                        color: Colors.white,
                                        size: 26,
                                      ),
                                label: _isSaving
                                    ? 'Saving'
                                    : (_isSaved ? 'Saved' : 'Download'),
                                labelColor: actionLabelColor,
                                onTap: _saveToGallery,
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 16),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildActionSquareButton({
    required Color bgColor,
    required Widget icon,
    required String label,
    required Color labelColor,
    required VoidCallback onTap,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Material(
          color: bgColor,
          borderRadius: BorderRadius.circular(18),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(18),
            child: SizedBox(
              width: 72,
              height: 52,
              child: Center(child: icon),
            ),
          ),
        ),
        const SizedBox(height: 7),
        Text(
          label,
          style: TextStyle(
            color: labelColor,
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
