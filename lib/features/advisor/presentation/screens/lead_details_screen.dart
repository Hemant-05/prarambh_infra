import 'dart:convert';
import 'package:intl/intl.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:prarambh_infra/core/widgets/back_button.dart';
import 'package:prarambh_infra/features/advisor/presentation/providers/advisor_lead_provider.dart';
import 'package:prarambh_infra/features/advisor/presentation/providers/advisor_profile_provider.dart';
import 'package:prarambh_infra/features/advisor/presentation/screens/advisor_unit_details_screen.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'dart:async';
import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'package:dio/dio.dart';
import 'package:prarambh_infra/core/utils/image_picker_helper.dart';
import 'package:prarambh_infra/core/utils/file_download_helper.dart';
import 'package:prarambh_infra/core/widgets/property_browser_sheet.dart';
import 'package:prarambh_infra/core/widgets/site_visit_camera_screen.dart';
import 'package:prarambh_infra/core/widgets/site_visit_photo_card.dart';

import 'package:prarambh_infra/features/advisor/utils/token_receipt_generator.dart';
import '../../../../core/utils/ui_helper.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../admin/data/models/lead_models.dart';
import '../../../admin/data/models/project_model.dart';
import '../../../admin/data/models/unit_model.dart';
import '../../../admin/data/models/deal_model.dart';
import '../../../admin/presentation/providers/admin_lead_provider.dart';
import '../../../admin/presentation/providers/admin_project_provider.dart';
import '../../../admin/presentation/providers/admin_deal_provider.dart';
import '../../../admin/presentation/screens/deal_management_screen.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../advisor/data/models/advisor_profile_model.dart';
import '../../../admin/presentation/screens/advisor_profile_screen.dart'
    as admin;
import '../../../advisor/presentation/screens/lead_notes_full_screen.dart';
import 'package:prarambh_infra/core/utils/pip_helper.dart';

class LeadDetailsScreen extends StatefulWidget {
  final LeadModel lead;
  final bool isAdmin;

  const LeadDetailsScreen({
    super.key,
    required this.lead,
    required this.isAdmin,
  });

  @override
  State<LeadDetailsScreen> createState() => _LeadDetailsScreenState();
}

class _LeadDetailsScreenState extends State<LeadDetailsScreen> {
  late LeadModel _currentLead;
  late String currentStage;
  late int attemptCounter;
  String? rejectionReason;
  bool _isLoading = false;

  // Priority toggle
  late bool _isPriorityToggle;

  // Selected property state (full objects for rich display)
  UnitModel? _selectedUnit;
  ProjectModel? _selectedProject;

  String? selectedProperty;
  int? selectedPropertyId; // Now specifically used as Project ID
  int? selectedUnitId; // New field for Unit ID
  String? visitDate;
  String? meetingPoint;
  String? _capturedSiteVisitAddress;

  // Booking State Variables
  final bool _isPendingVerification = false;
  final bool _isDealVerified = false;
  String? _generatedTokenId;
  final TextEditingController _tokenAmountCtrl = TextEditingController();
  final String _paymentMode = 'Online';

  final TextEditingController noteController = TextEditingController();
  final List<Map<String, String>> _noteHistory = [];





  bool _isFetchingPropertyDetails = false;

  @override
  void initState() {
    super.initState();
    _currentLead = widget.lead;
    currentStage = _currentLead.stage.toLowerCase();
    attemptCounter = _currentLead.communicationAttempt;
    _isPriorityToggle = _currentLead.isPriority;
    selectedProperty = _currentLead.unitId > 0
        ? "Unit ID: ${_currentLead.unitId}"
        : null;
    selectedPropertyId = _currentLead.propertyId > 0
        ? _currentLead.propertyId
        : null;
    selectedUnitId = _currentLead.unitId > 0 ? _currentLead.unitId : null;
    visitDate = _currentLead.reminder.isNotEmpty ? _currentLead.reminder : null;
    meetingPoint = _currentLead.meetingPoint.isNotEmpty
        ? _currentLead.meetingPoint
        : null;

    if (_currentLead.notes.isNotEmpty) {
      _parseLeadNotes(_currentLead.notes);
      // Sort history to ensure latest is always on top
      _noteHistory.sort((a, b) {
        final d1 = DateTime.tryParse(a['date'] ?? '') ?? DateTime(1970);
        final d2 = DateTime.tryParse(b['date'] ?? '') ?? DateTime(1970);
        return d2.compareTo(d1);
      });
    }

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (selectedUnitId != null && selectedUnitId! > 0) {
        _isFetchingPropertyDetails = true;
        try {
          final provider = context.read<AdminProjectProvider>();
          final unit = await provider.getUnitDetails(selectedUnitId.toString());

          ProjectModel? proj;
          try {
            proj = await provider.getProjectDetails(unit.projectId.toString());
          } catch (_) {
            // Fallback to searching in list if single fetch fails
            if (provider.projects.isEmpty) {
              await provider.fetchProjects();
            }
            try {
              proj = provider.projects.firstWhere(
                (p) => p.id == unit.projectId,
              );
            } catch (_) {}
          }

          if (mounted) {
            setState(() {
              _selectedUnit = unit;
              if (proj != null) {
                _selectedProject = proj;
                selectedProperty =
                    "${proj.projectName} (${unit.towerName} - ${unit.unitNumber})";
              } else {
                selectedProperty = "Unit ID: ${unit.id}";
              }
            });
          }
        } catch (e) {
          debugPrint('Error fetching property data: $e');
        } finally {
          _isFetchingPropertyDetails = false;
        }
      }

      if (currentStage == "completed" || currentStage == "close") {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          // Optimized: Fetch ONLY the deal for this specific lead
          context.read<AdminDealProvider>().fetchDealByLeadId(
            widget.lead.id.toString(),
          );
        });
      }
    });
  }

  @override
  void dispose() {
    noteController.dispose();
    _tokenAmountCtrl.dispose();
    super.dispose();
  }

  // ======================================================================
  // ACTIONS & CORE LOGIC
  // ======================================================================
  Future<void> _launchWhatsApp() async {
    if (_isFetchingPropertyDetails) {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (c) => const Center(child: CircularProgressIndicator()),
      );
      while (_isFetchingPropertyDetails) {
        await Future.delayed(const Duration(milliseconds: 100));
      }
      if (mounted) Navigator.pop(context); // Close dialog
    }

    String message;
    if (_selectedUnit != null && _selectedProject != null) {
      final unit = _selectedUnit!;
      final project = _selectedProject!;
      final price = unit.calculatedPrice;
      final priceStr = price >= 10000000
          ? '₹${(price / 10000000).toStringAsFixed(2)} Cr'
          : price >= 100000
          ? '₹${(price / 100000).toStringAsFixed(2)} L'
          : '₹${price.toStringAsFixed(0)}';
      message =
          """🏠 *Property Detail from Prarambh Infra*

Project: ${project.projectName}
Unit: ${unit.towerName} - ${unit.unitNumber.isNotEmpty
              ? unit.unitNumber
              : unit.plotNumber.isNotEmpty
              ? unit.plotNumber
              : 'NA'}
Configuration: ${unit.configuration}
Floor: ${unit.floorNumber}
Facing: ${unit.facing}
Area: ${unit.areaSqft.toStringAsFixed(0)} sq.ft
💰 Price: $priceStr

Please feel free to contact us for more information.""";
    } else if (selectedProperty != null) {
      message =
          "Hello! Here are the details for $selectedProperty as discussed.";
    } else {
      message =
          "Hello! Greetings from Prarambh Infra. How can we help you today?\n\nWe have a great proposal for you. Please let us know when is a good time to discuss.";
    }

    final Uri url = Uri.parse(
      "https://wa.me/91${_currentLead.clientNumber}?text=${Uri.encodeComponent(message)}",
    );
    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open WhatsApp')),
        );
      }
    }
  }

  Future<void> _togglePriority() async {
    final newPriority = !_isPriorityToggle;
    setState(() => _isPriorityToggle = newPriority);
    final extraData = {
      'is_priority': newPriority ? 1 : 0,
      'communication_attempt': attemptCounter,
      'property_id':
          _selectedProject?.id.toString() ??
          selectedPropertyId?.toString() ??
          '0',
      'unit_id':
          _selectedUnit?.id.toString() ?? selectedUnitId?.toString() ?? '0',
      'reminder': visitDate ?? '',
      'meeting_point': meetingPoint ?? '',
    };
    bool success = false;
    if (widget.isAdmin) {
      success = await context.read<AdminLeadProvider>().updateLeadStage(
        _currentLead.id,
        currentStage,
        extraData: extraData,
      );
    } else {
      final advisorCode =
          context.read<AuthProvider>().currentUser?.advisorCode ?? '';
      success = await context.read<AdvisorLeadProvider>().updateLeadStage(
        _currentLead.id,
        currentStage,
        advisorCode,
        extraData: extraData,
      );
    }
    if (!success && mounted) setState(() => _isPriorityToggle = !newPriority);
  }

  Future<void> _launchDialer() async {
    final Uri url = Uri.parse("tel:+91${_currentLead.clientNumber}");
    if (await canLaunchUrl(url)) {
      await launchUrl(url);
    } else {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Could not open Dialer')));
      }
    }
  }

  void _triggerLocalNotification(String title, String body) {
    OverlayEntry? overlayEntry;
    overlayEntry = OverlayEntry(
      builder: (context) => Positioned(
        top: MediaQuery.of(context).padding.top + 10,
        left: 16,
        right: 16,
        child: Material(
          color: Colors.transparent,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: const Color(0xFF1F2937),
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.2),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.getPrimaryBlue(context),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.notifications,
                    color: Colors.white,
                    size: 16,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        body,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(
                    Icons.close,
                    color: Colors.white54,
                    size: 18,
                  ),
                  onPressed: () => overlayEntry?.remove(),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    Overlay.of(context).insert(overlayEntry);
    Future.delayed(const Duration(seconds: 4), () {
      if (overlayEntry?.mounted ?? false) overlayEntry?.remove();
    });
  }

  Future<void> _updateStageInDb(
    String newStage, {
    String? note,
    String? reason,
  }) async {
    if (note != null && note.isNotEmpty) {
      setState(() {
        _noteHistory.insert(0, {
          "date": DateTime.now().toString().split('.')[0],
          "note": note,
        });
      });

      // Explicitly call the API to save the note persistently
      try {
        if (widget.isAdmin) {
          await context.read<AdminLeadProvider>().addLeadNote(
            _currentLead.id,
            note,
            DateTime.now().toString(),
          );
        } else {
          final advisorCode =
              context.read<AuthProvider>().currentUser?.advisorCode ?? '';
          await context.read<AdvisorLeadProvider>().addLeadNote(
            _currentLead.id,
            note,
            DateTime.now().toString(),
            advisorCode,
            currentStage,
          );
        }
      } catch (e) {
        debugPrint('Failed to sync note: $e');
      }
    }

    final stageLower = newStage.toLowerCase();
    final shouldUnmarkPriority = stageLower == 'booking' ||
        stageLower == 'pending_verification' ||
        stageLower == 'completed';

    final extraData = {
      "communication_attempt": attemptCounter,
      "property_id":
          _selectedProject?.id.toString() ??
          selectedPropertyId?.toString() ??
          '0',
      "unit_id":
          _selectedUnit?.id.toString() ?? selectedUnitId?.toString() ?? '0',
      "reminder": visitDate ?? '',
      "meeting_point": meetingPoint ?? '',
      "reason": reason ?? rejectionReason ?? '',
    };

    if (shouldUnmarkPriority) {
      extraData["is_priority"] = 0;
    }

    if (note != null && note.isNotEmpty) {
      extraData["notes"] = jsonEncode(_noteHistory);
    }

    bool success = false;

    // Switch between Admin and Advisor provider based on role
    if (widget.isAdmin) {
      final provider = context.read<AdminLeadProvider>();
      success = await provider.updateLeadStage(
        _currentLead.id,
        newStage,
        extraData: extraData,
      );
    } else {
      final provider = context.read<AdvisorLeadProvider>();
      final authProvider = context.read<AuthProvider>();
      final advisorCode = authProvider.currentUser?.advisorCode ?? '';
      success = await provider.updateLeadStage(
        _currentLead.id,
        newStage,
        advisorCode,
        extraData: extraData,
      );
    }

    if (success && mounted) {
      setState(() {
        currentStage = newStage.toLowerCase();
        if (shouldUnmarkPriority) {
          _isPriorityToggle = false;
        }
      });
      if (shouldUnmarkPriority) {
        try {
          context.read<AdminLeadProvider>().removeLeadFromPriority(_currentLead.id);
        } catch (_) {}
      }
    }
  }

  void _incrementAttemptAndCheck(String reason) {
    int maxAttempts = (currentStage == 'site visit' || currentStage == 'follow up') ? 10 : 5;
    setState(() => attemptCounter++);

    if (attemptCounter >= maxAttempts) {
      setState(() {
        currentStage = 'closed';
        rejectionReason = "Max attempts ($maxAttempts) reached. Last: $reason";
      });
      _updateStageInDb(
        'closed',
        reason:
            "System Auto-Closed: Max attempts reached ($maxAttempts). Last Reason: $reason",
        note: "System Auto-Closed\nReason : Max attempts reached.",
      );
      _triggerLocalNotification(
        "Lead Closed Automatically",
        "Maximum communication attempts ($maxAttempts) reached.",
      );
    } else {
      _updateStageInDb(
        currentStage,
        note: "Call not connected\nReason : $reason",
      );
    }
  }

  Future<void> _addNoteToHistory() async {
    if (noteController.text.isNotEmpty) {
      String newNote = noteController.text;
      noteController.clear();

      setState(() {
        _noteHistory.insert(0, {
          "date": DateTime.now().toString().split('.')[0],
          "note": newNote,
        });
      });

      bool success = false;
      if (widget.isAdmin) {
        success = await context.read<AdminLeadProvider>().addLeadNote(
          _currentLead.id,
          newNote,
          DateTime.now().toString(),
        );
      } else {
        final advisorCode =
            context.read<AuthProvider>().currentUser?.advisorCode ?? '';
        success = await context.read<AdvisorLeadProvider>().addLeadNote(
          _currentLead.id,
          newNote,
          DateTime.now().toString(),
          advisorCode,
          currentStage,
        );
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              success
                  ? "Note added successfully"
                  : "Failed to add note on server",
            ),
          ),
        );
      }
    }
  }

  void _showCascadedPropertySheet(
    Function(String, int, UnitModel, ProjectModel) onSelect,
  ) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color.from(alpha: 0, red: 0, green: 0, blue: 0),
      builder: (ctx) => PropertyBrowserSheet(onSelect: onSelect),
    );
  }

  // ======================================================================
  // BUILD METHOD
  // ======================================================================
  @override
  Widget build(BuildContext context) {
    final primaryBlue = AppColors.getPrimaryBlue(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? const Color(0xFF121212) : const Color(0xFFF3F4F6);
    final cardColor = isDark ? Colors.grey[900]! : Colors.white;
    final textColor = isDark ? Colors.white : Colors.black87;

    Color statusColor = primaryBlue;
    if (currentStage == "closed") statusColor = Colors.grey;
    if (currentStage == "site visit") statusColor = Colors.orange;
    if (currentStage == "follow up") statusColor = Colors.purple;
    if (currentStage == "booking" || currentStage == "pending_verification") {
      statusColor = Colors.green;
    }
    if (currentStage == "completed") {
      statusColor = Colors.green.shade700;
    }

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: isDark ? Theme.of(context).cardColor : primaryBlue,
        elevation: 0,
        centerTitle: true,
        leading: backButton(isDark: !isDark),
        title: Text(
          'Client Pipeline',
          style: GoogleFonts.montserrat(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        actions: [
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              currentStage == 'closed'
                  ? 'DEAD LEAD'
                  : currentStage == 'completed'
                  ? 'COMPLETED'
                  : currentStage.toUpperCase(),
              style: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            physics: const BouncingScrollPhysics(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (widget.isAdmin && widget.lead.advisorCode.isNotEmpty) ...[
                  Consumer<AdvisorProfileProvider>(
                    builder: (context, profileProvider, _) {
                      if (profileProvider.isLoading) {
                        return _buildAdvisorSkeleton(cardColor);
                      }
                      if (profileProvider.profile != null) {
                        return _buildAdvisorInfoCard(
                          profileProvider.profile!,
                          cardColor,
                          primaryBlue,
                          textColor,
                        );
                      }
                      return const SizedBox.shrink();
                    },
                  ),
                  const SizedBox(height: 24),
                ],

                if (currentStage == "completed" || currentStage == "close")
                  Column(
                    children: [
                      _buildCompletedView(isDark),
                      const SizedBox(height: 24),
                    ],
                  ),

                _buildClientInfoCard(cardColor, primaryBlue, textColor),
                const SizedBox(height: 24),

                if ([
                  'suspecting',
                  'prospecting',
                  'site visit',
                  'follow up',
                ].contains(currentStage))
                  _buildAttemptCounter(cardColor, primaryBlue),

                if (currentStage == "suspecting")
                  _buildSuspectingActions(primaryBlue),
                if (currentStage == "closed" || currentStage == "dead")
                  _buildRejectionInfo(),

                // Unified Sections: Property & Notes (Shown if property exists or for all stages)
                if (selectedPropertyId != null)
                  _buildClickablePropertyCard(selectedProperty!),

                _buildNoteHistorySection(),
                const SizedBox(height: 24),

                if (currentStage == "prospecting")
                  _buildProspectingInfo(primaryBlue),
                if (currentStage == "site visit")
                  _buildSiteVisitInfo(primaryBlue),
                if (currentStage == "follow up")
                  _buildFollowUpInfo(primaryBlue, cardColor),
                if (currentStage == "booking" ||
                    currentStage == "pending_verification")
                  _buildBookingFlow(primaryBlue, cardColor),
              ],
            ),
          ),
          if (_isLoading)
            Container(
              color: Colors.black26,
              child: const Center(child: CircularProgressIndicator()),
            ),
        ],
      ),
    );
  }

  // ======================================================================
  // Robust Recursive Note Parsing
  // ======================================================================
  void _parseLeadNotes(String raw) {
    if (raw.isEmpty || raw == '[]' || raw == 'null') return;

    // Clean up basic string artifacts if any
    String cleaned = raw.trim();
    if (cleaned.endsWith(',')) {
      cleaned = cleaned.substring(0, cleaned.length - 1).trim();
    }
    if (cleaned.startsWith('"') && cleaned.endsWith('"')) {
      cleaned = cleaned.substring(1, cleaned.length - 1).replaceAll(r'\"', '"');
    }

    // Fix trailing commas before closing brackets which breaks jsonDecode
    cleaned = cleaned.replaceAll(RegExp(r',\s*\]'), ']');
    // Fix unescaped literal newlines inside strings which breaks jsonDecode
    cleaned = cleaned.replaceAll('\n', '\\n').replaceAll('\r', '\\r');

    try {
      // 1. Try Standard JSON Decoding
      final decoded = jsonDecode(cleaned);
      if (decoded is List) {
        for (var item in decoded) {
          if (item is Map) {
            String note = (item['note'] ?? item['title'] ?? '').toString();
            String date = (item['date'] ?? item['time'] ?? '').toString();

            if (note.isNotEmpty) {
              _addUniqueNote(note, date);
            }
          }
        }
        return;
      }
    } catch (_) {
      // 2. Fallback to Regex for malformed strings (handles both quoted and unquoted)
      final regex = RegExp(
        r'\{"?\s*(?:note|title|date|time)\s*"?\s*:\s*"?([\s\S]*?)"?\s*,\s*"?\s*(?:note|title|date|time)\s*"?\s*:\s*"?([\s\S]*?)"?\s*\}',
      );
      final matches = regex.allMatches(cleaned);

      if (matches.isNotEmpty) {
        for (var match in matches) {
          String val1 = match.group(1)?.trim() ?? '';
          String val2 = match.group(2)?.trim() ?? '';
          String matchText = match.group(0)!;

          String note = '';
          String date = '';

          if (matchText.contains('note:') || matchText.contains('"note"')) {
            bool isNoteFirst =
                matchText.indexOf(RegExp(r'note|title')) <
                matchText.indexOf(RegExp(r'date|time'));
            if (isNoteFirst) {
              note = val1;
              date = val2;
            } else {
              note = val2;
              date = val1;
            }
          } else if (matchText.contains('title:') ||
              matchText.contains('"title"')) {
            bool isTitleFirst =
                matchText.indexOf(RegExp(r'title')) <
                matchText.indexOf(RegExp(r'time|date'));
            if (isTitleFirst) {
              note = val1;
              date = val2;
            } else {
              note = val2;
              date = val1;
            }
          }

          if (note.isNotEmpty) {
            // Unescape newline characters from the regex extraction
            note = note.replaceAll('\\n', '\n').replaceAll('\\r', '\r');
            _addUniqueNote(note, date);
          }
        }
        return;
      }
    }

    if (cleaned.isNotEmpty && cleaned != '[]') {
      _addUniqueNote(cleaned, _currentLead.createdAt);
    }
  }

  void _addUniqueNote(String note, String date) {
    if (note.trim().isEmpty) return;
    // Basic de-duplication
    final alreadyExists = _noteHistory.any(
      (n) => n['note'] == note && n['date'] == date,
    );
    if (!alreadyExists) {
      _noteHistory.add({"note": note, "date": date});
    }
  }

  String _formatNoteDate(String dateStr) {
    try {
      if (dateStr.isEmpty) return 'Recent';
      final parts = dateStr.split(' ');
      if (parts.length >= 2) {
        // Handle YYYY-MM-DD HH:MM:SS
        final dateObj = DateTime.tryParse(dateStr);
        if (dateObj != null) {
          final months = [
            'Jan',
            'Feb',
            'Mar',
            'Apr',
            'May',
            'Jun',
            'Jul',
            'Aug',
            'Sep',
            'Oct',
            'Nov',
            'Dec',
          ];
          String hour = dateObj.hour > 12
              ? (dateObj.hour - 12).toString()
              : dateObj.hour.toString();
          if (hour == '0') hour = '12';
          final ampm = dateObj.hour >= 12 ? 'PM' : 'AM';
          final minute = dateObj.minute.toString().padLeft(2, '0');
          return '${months[dateObj.month - 1]} ${dateObj.day}, $hour:$minute $ampm';
        }
      }
      return dateStr; // Fallback to raw string
    } catch (_) {
      return dateStr;
    }
  }

  // ======================================================================
  // NEW SITE VISIT FEATURES: PHOTO & LOCATION
  // ======================================================================
  Future<void> _pickAndUploadSiteVisitPhoto() async {
    final SiteVisitCaptureResult? result =
        await Navigator.push<SiteVisitCaptureResult>(
          context,
          MaterialPageRoute(builder: (_) => const SiteVisitCameraScreen()),
        );

    if (result == null || !mounted) return;

    setState(() => _isLoading = true);
    try {
      bool success = false;

      final data = <String, dynamic>{
        'site_visit_photo': await MultipartFile.fromFile(result.file.path),
        'site_visit_latitude': result.latitude,
        'site_visit_longitude': result.longitude,
        'site_visit_datetime': result.datetime,
      };

      if (widget.isAdmin) {
        success = await context.read<AdminLeadProvider>().updateLeadStage(
          _currentLead.id,
          currentStage,
          extraData: data,
        );
      } else {
        final advisorCode =
            context.read<AuthProvider>().currentUser?.advisorCode ?? '';
        success = await context.read<AdvisorLeadProvider>().updateLeadStage(
          _currentLead.id,
          currentStage,
          advisorCode,
          extraData: data,
        );
      }

      if (success && mounted) {
        final updatedLeads = widget.isAdmin
            ? context.read<AdminLeadProvider>().leads
            : context.read<AdvisorLeadProvider>().leads;
        final freshLead = updatedLeads.firstWhere(
          (l) => l.id == _currentLead.id,
          orElse: () => _currentLead,
        );

        setState(() {
          _capturedSiteVisitAddress = result.address;
          _currentLead = LeadModel(
            id: freshLead.id,
            clientName: freshLead.clientName,
            clientNumber: freshLead.clientNumber,
            advisorCode: freshLead.advisorCode,
            source: freshLead.source,
            clientAge: freshLead.clientAge,
            clientOccupation: freshLead.clientOccupation,
            leadCategory: freshLead.leadCategory,
            leadPotential: freshLead.leadPotential,
            clientAddress: freshLead.clientAddress,
            ownsHouse: freshLead.ownsHouse,
            annualIncome: freshLead.annualIncome,
            keyDecisionMaker: freshLead.keyDecisionMaker,
            isPriority: freshLead.isPriority,
            siteVisitPhoto: freshLead.siteVisitPhoto.isNotEmpty
                ? freshLead.siteVisitPhoto
                : _currentLead.siteVisitPhoto,
            siteVisitLatitude: freshLead.siteVisitLatitude ?? result.latitude,
            siteVisitLongitude:
                freshLead.siteVisitLongitude ?? result.longitude,
            siteVisitDatetime: freshLead.siteVisitDatetime.isNotEmpty
                ? freshLead.siteVisitDatetime
                : result.datetime,
            stage: freshLead.stage,
            propertyId: freshLead.propertyId,
            unitId: freshLead.unitId,
            callOutCome: freshLead.callOutCome,
            reason: freshLead.reason,
            notes: freshLead.notes,
            reminder: freshLead.reminder,
            meetingPoint: freshLead.meetingPoint,
            communicationAttempt: freshLead.communicationAttempt,
            createdAt: freshLead.createdAt,
            updatedAt: freshLead.updatedAt,
            description: freshLead.description,
            advisorName: freshLead.advisorName,
          );
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Site visit photo & location uploaded!')),
        );
      }
    } catch (e) {
      debugPrint('Upload Photo Error: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showEditLocationDialog() {
    final ctrl = TextEditingController(text: meetingPoint);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Edit Meeting Point"),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(hintText: "Enter meetup location"),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: () async {
              final newLoc = ctrl.text.trim();
              if (newLoc.isEmpty) return;

              Navigator.pop(ctx);
              setState(() => meetingPoint = newLoc);
              await _updateStageInDb(
                currentStage,
                note: "Updated location to: $newLoc",
              );
            },
            child: const Text("Update"),
          ),
        ],
      ),
    );
  }

  // bool _isLoading = false;

  // ======================================================================
  // VISUAL COMPONENTS
  // ======================================================================
  Widget _buildClientInfoCard(
    Color cardColor,
    Color primaryBlue,
    Color textColor,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: primaryBlue.withOpacity(0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _currentLead.clientName,
                        style: GoogleFonts.montserrat(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: textColor,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '+91 ${_currentLead.clientNumber}',
                        style: GoogleFonts.montserrat(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: primaryBlue,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Icon(
                            Icons.language,
                            size: 14,
                            color: Colors.grey[600],
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'Source: ${_currentLead.source}',
                            style: GoogleFonts.montserrat(
                              fontSize: 12,
                              color: Colors.grey[600],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          if ([
                            'booking',
                            'pending_verification',
                            'site visit',
                          ].contains(currentStage)) ...[
                            GestureDetector(
                              onTap: _togglePriority,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: _isPriorityToggle
                                      ? Colors.amber.withOpacity(0.15)
                                      : Colors.grey.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(20),
                                  border: _isPriorityToggle
                                      ? Border.all(color: Colors.amber.shade300)
                                      : Border.all(color: Colors.grey.shade300),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      _isPriorityToggle
                                          ? Icons.star
                                          : Icons.star_border,
                                      color: _isPriorityToggle
                                          ? Colors.amber
                                          : Colors.grey.shade600,
                                      size: 14,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      "Priority",
                                      style: GoogleFonts.montserrat(
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                        color: _isPriorityToggle
                                            ? Colors.amber.shade700
                                            : Colors.grey.shade700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                          ],
                          GestureDetector(
                            onTap: _showEditLeadSheet,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: primaryBlue.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: primaryBlue.withOpacity(0.3),
                                ),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.edit,
                                    color: primaryBlue,
                                    size: 14,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    "Edit Details",
                                    style: GoogleFonts.montserrat(
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                      color: primaryBlue,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Row(
                  children: [
                    GestureDetector(
                      onTap: _launchDialer,
                      child: _buildCircleAction(Icons.call, Colors.green),
                    ),
                    const SizedBox(width: 12),
                    GestureDetector(
                      onTap: _launchWhatsApp,
                      child: _buildCircleAction(
                        Icons.message,
                        const Color(0xFF25D366),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Divider(height: 1, color: Colors.grey.shade200),
          Theme(
            data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
            child: ExpansionTile(
              initiallyExpanded: false,
              title: Text(
                'PERSONAL INFORMATION',
                style: GoogleFonts.montserrat(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey[600],
                  letterSpacing: 1,
                ),
              ),
              children: [
                Padding(
                  padding: const EdgeInsets.only(
                    left: 20,
                    right: 20,
                    bottom: 20,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: _buildInfoItem(
                              'Potential',
                              _currentLead.leadPotential,
                              textColor,
                            ),
                          ),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Category',
                                  style: GoogleFonts.montserrat(
                                    fontSize: 11,
                                    color: Colors.grey[500],
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.blue.shade50,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    _currentLead.leadCategory,
                                    style: GoogleFonts.montserrat(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: primaryBlue,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          Expanded(
                            child: _buildInfoItem(
                              'Age',
                              _currentLead.clientAge != 'N/A'
                                  ? '${_currentLead.clientAge} Yrs'
                                  : 'N/A',
                              textColor,
                            ),
                          ),
                          Expanded(
                            child: _buildInfoItem(
                              'Occupation',
                              _currentLead.clientOccupation,
                              textColor,
                              icon: Icons.work,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          Expanded(
                            child: _buildInfoItem(
                              'Annual Income',
                              _currentLead.annualIncome,
                              textColor,
                            ),
                          ),
                          Expanded(
                            child: _buildInfoItem(
                              'Owns House',
                              _currentLead.ownsHouse == '1' ? 'Yes' : 'No',
                              textColor,
                              icon: Icons.home,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Decision Maker',
                                  style: GoogleFonts.montserrat(
                                    fontSize: 11,
                                    color: Colors.grey[500],
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    Icon(
                                      _currentLead.keyDecisionMaker
                                          ? Icons.check_circle
                                          : Icons.cancel,
                                      size: 16,
                                      color: _currentLead.keyDecisionMaker
                                          ? Colors.green
                                          : Colors.red,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      _currentLead.keyDecisionMaker
                                          ? 'Yes'
                                          : 'No',
                                      style: GoogleFonts.montserrat(
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                        color: textColor,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      if (selectedUnitId != null && selectedUnitId! > 0) ...[
                        const SizedBox(height: 20),
                        Divider(color: Colors.grey.shade200),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: _buildInfoItem(
                                'Project',
                                _selectedProject?.projectName ?? 'Loading...',
                                textColor,
                                icon: Icons.apartment,
                              ),
                            ),
                            Expanded(
                              child: _buildInfoItem(
                                'Unit (Block - No)',
                                _selectedUnit != null
                                    ? "${_selectedUnit!.towerName} - ${_selectedUnit!.unitNumber}"
                                    : 'Loading...',
                                textColor,
                                icon: Icons.grid_view_rounded,
                              ),
                            ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 20),
                      Divider(color: Colors.grey.shade200),
                      const SizedBox(height: 16),
                      Text(
                        'Residential Address',
                        style: GoogleFonts.montserrat(
                          fontSize: 11,
                          color: Colors.grey[500],
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.location_on, size: 18, color: primaryBlue),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _currentLead.clientAddress,
                              style: GoogleFonts.montserrat(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: textColor,
                                height: 1.4,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAdvisorInfoCard(
    AdvisorProfileModel profile,
    Color cardColor,
    Color primaryBlue,
    Color textColor,
  ) {
    return InkWell(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) =>
              admin.AdvisorProfileScreen(advisorId: profile.advisorCode),
        ),
      ),
      child: Container(
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.grey.shade200),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 34,
                    backgroundColor: primaryBlue.withOpacity(0.1),
                    backgroundImage: profile.profilePhoto.isNotEmpty
                        ? NetworkImage(profile.profilePhoto)
                        : null,
                    child: profile.profilePhoto.isEmpty
                        ? Icon(Icons.person, color: primaryBlue, size: 28)
                        : null,
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          profile.fullName,
                          style: GoogleFonts.montserrat(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: textColor,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: primaryBlue.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            profile.advisorCode,
                            style: GoogleFonts.montserrat(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: primaryBlue,
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          profile.designation,
                          style: GoogleFonts.montserrat(
                            fontSize: 11,
                            color: Colors.grey[600],
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.arrow_forward_ios,
                    size: 14,
                    color: Colors.grey[400],
                  ),
                  const SizedBox(width: 8),
                  Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () async {
                        final Uri telUri = Uri.parse('tel:${profile.phone}');
                        if (await canLaunchUrl(telUri)) {
                          await launchUrl(telUri);
                        }
                      },
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.green.withOpacity(0.1),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.call,
                          color: Colors.green,
                          size: 20,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: Colors.grey.shade200),
            Theme(
              data: Theme.of(
                context,
              ).copyWith(dividerColor: Colors.transparent),
              child: ExpansionTile(
                initiallyExpanded: false,
                title: Text(
                  'ADVISOR DETAILS',
                  style: GoogleFonts.montserrat(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: Colors.grey[600],
                    letterSpacing: 1,
                  ),
                ),
                children: [
                  Padding(
                    padding: const EdgeInsets.only(
                      left: 20,
                      right: 20,
                      bottom: 20,
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: _buildInfoItem(
                                'Advisor Type',
                                profile.advisorType,
                                textColor,
                                icon: Icons.badge_outlined,
                              ),
                            ),
                            Expanded(
                              child: _buildInfoItem(
                                'Slab Rate',
                                PipHelper.formatPip(double.tryParse(profile.slab) ?? 0),
                                textColor,
                                icon: Icons.percent,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        _buildInfoItem(
                          'Contact Number',
                          '+91 ${profile.phone}',
                          textColor,
                          icon: Icons.phone_android,
                        ),
                      ],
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

  Widget _buildAdvisorSkeleton(Color cardColor) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        children: [
          CircleAvatar(radius: 28, backgroundColor: Colors.grey.shade100),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  height: 16,
                  width: 120,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  height: 12,
                  width: 80,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCircleAction(IconData icon, Color color) => Container(
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    child: Icon(icon, color: Colors.white, size: 20),
  );

  Widget _buildInfoItem(
    String label,
    String value,
    Color textColor, {
    IconData? icon,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.montserrat(fontSize: 11, color: Colors.grey[500]),
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            if (icon != null) ...[
              Icon(icon, size: 14, color: Colors.grey[600]),
              const SizedBox(width: 6),
            ],
            Expanded(
              child: Text(
                value.isEmpty ? 'N/A' : value,
                style: GoogleFonts.montserrat(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: textColor,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildAttemptCounter(Color cardColor, Color primaryBlue) {
    int max = (currentStage == 'site visit' || currentStage == 'follow up') ? 10 : 5;
    return Container(
      margin: const EdgeInsets.only(bottom: 24),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            "Communication Attempts",
            style: GoogleFonts.montserrat(
              fontWeight: FontWeight.bold,
              fontSize: 13,
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.blue.shade50,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              "$attemptCounter / $max",
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
                color: primaryBlue,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNoteHistorySection() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryBlue = AppColors.getPrimaryBlue(context);
    final notesToShow = _noteHistory.take(2).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: primaryBlue.withOpacity(0.1),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Icon(
                Icons.speaker_notes_outlined,
                color: primaryBlue,
                size: 16,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              'Advisor Notes',
              style: GoogleFonts.montserrat(
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
            const Spacer(),
            if (_noteHistory.length > 2)
              TextButton(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => LeadNotesFullScreen(
                      lead: _currentLead,
                      noteHistory: _noteHistory,
                    ),
                  ),
                ),
                child: Text(
                  'View All (${_noteHistory.length})',
                  style: GoogleFonts.montserrat(
                    fontSize: 12,
                    color: primaryBlue,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        if (_noteHistory.isEmpty)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 24),
            width: double.infinity,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: isDark ? Colors.grey[850] : Colors.grey.shade50,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isDark ? Colors.white10 : Colors.grey.shade200,
              ),
            ),
            child: Column(
              children: [
                Icon(
                  Icons.notes_rounded,
                  color: Colors.grey.shade400,
                  size: 28,
                ),
                const SizedBox(height: 8),
                Text(
                  'No notes yet. Add your first note below.',
                  style: GoogleFonts.montserrat(
                    color: Colors.grey.shade500,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          )
        else
          ...notesToShow.map((note) {
            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: isDark ? Colors.grey[850] : Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isDark ? Colors.grey[800]! : Colors.grey.shade200,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.access_time,
                        size: 14,
                        color: Colors.grey.shade400,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        _formatNoteDate(note['date'] ?? ''),
                        style: GoogleFonts.montserrat(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Colors.grey.shade500,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    note['note'] ?? '',
                    style: GoogleFonts.montserrat(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: isDark ? Colors.white : Colors.black87,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            );
          }),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: isDark ? Colors.grey[900] : Colors.grey.shade50,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: isDark ? Colors.grey[800]! : Colors.grey.shade300,
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: noteController,
                  style: GoogleFonts.montserrat(fontSize: 13),
                  decoration: InputDecoration(
                    hintText: 'Add a professional note...',
                    hintStyle: GoogleFonts.montserrat(
                      color: Colors.grey.shade500,
                      fontSize: 13,
                    ),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 14,
                    ),
                  ),
                ),
              ),
              Container(
                margin: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: primaryBlue,
                  shape: BoxShape.circle,
                ),
                child: IconButton(
                  onPressed: _addNoteToHistory,
                  icon: const Icon(
                    Icons.arrow_upward_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                  padding: const EdgeInsets.all(8),
                  constraints: const BoxConstraints(),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSuspectingActions(Color primaryBlue) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "Call Outcome",
          style: GoogleFonts.montserrat(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: Theme.of(context).brightness == Brightness.dark
                ? Colors.white
                : Colors.black87,
          ),
        ),
        const SizedBox(height: 16),
        _buildActionTile(
          Icons.call_missed,
          Colors.orange,
          "Called, Not Connected",
          "Switch off / Busy / No Answer.",
          () => _showNotConnectedSheet(),
        ),
        _buildActionTile(
          Icons.thumb_down_off_alt,
          Colors.red,
          "Not Interested",
          "Client declined.",
          () => _showNotInterestedSheet(),
        ),
        _buildActionTile(
          Icons.psychology,
          primaryBlue,
          "Thinking / Interested",
          "Needs time or info.",
          () => _showInterestedSheet(),
        ),
        _buildActionTile(
          Icons.location_on,
          Colors.amber.shade700,
          "Schedule Site Visit",
          "Wants to see property.",
          () => _showSiteVisitSheet(),
        ),
      ],
    );
  }

  Widget _buildCompletedView(bool isDark) {
    return Consumer<AdminDealProvider>(
      builder: (context, provider, _) {
        if (provider.isLoading) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(20),
              child: CircularProgressIndicator(),
            ),
          );
        }

        final deal = provider.currentDeal;

        if (deal == null) {
          return Container(
            width: double.infinity,
            padding: const EdgeInsets.all(32),
            decoration: BoxDecoration(
              color: isDark
                  ? Colors.green.withOpacity(0.1)
                  : Colors.green.shade50,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.green.withOpacity(0.3)),
            ),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: const BoxDecoration(
                    color: Colors.green,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.check, color: Colors.white, size: 32),
                ),
                const SizedBox(height: 20),
                Text(
                  "Lead Successfully Completed",
                  textAlign: TextAlign.center,
                  style: GoogleFonts.montserrat(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: isDark
                        ? Colors.green.shade300
                        : Colors.green.shade800,
                  ),
                ),
              ],
            ),
          );
        }

        return _buildDealProgressView(deal, isDark);
      },
    );
  }

  Widget _buildDealProgressView(DealModel deal, bool isDark) {
    final primaryBlue = AppColors.getPrimaryBlue(context);
    final cardColor = isDark ? Colors.grey[900]! : Colors.white;
    final textColor = isDark ? Colors.white : Colors.black87;

    double totalAmt = double.tryParse(deal.paymentAmount ?? '0') ?? 0;
    double paidAmt = 0;

    for (var inst in deal.installments) {
      if (inst['status'] == 'Paid') {
        paidAmt += double.tryParse(inst['amount']?.toString() ?? '0') ?? 0;
      }
    }

    double progress = totalAmt > 0 ? (paidAmt / totalAmt) : 0;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: primaryBlue.withOpacity(0.3)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(Icons.monetization_on, color: primaryBlue),
                  const SizedBox(width: 8),
                  Text(
                    "Deal Status: ${deal.dealStatus.toUpperCase()}",
                    style: GoogleFonts.montserrat(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: primaryBlue,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: deal.stage == 'close'
                      ? Colors.green.withOpacity(0.1)
                      : (deal.stage == 'ongoing'
                            ? Colors.blue.withOpacity(0.1)
                            : Colors.orange.withOpacity(0.1)),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  deal.stage == 'close'
                      ? 'FULLY PAID'
                      : (deal.stage == 'ongoing' ? 'ONGOING' : 'PENDING'),
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: deal.stage == 'close'
                        ? Colors.green
                        : (deal.stage == 'ongoing'
                              ? Colors.blue
                              : Colors.orange),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Progress Bar
          Text(
            "Payment Progress",
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: isDark ? Colors.white70 : Colors.grey[700],
            ),
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 10,
              backgroundColor: isDark ? Colors.grey[800] : Colors.grey[200],
              valueColor: const AlwaysStoppedAnimation<Color>(Colors.green),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                "Paid: ${PipHelper.formatPip(paidAmt)}",
                style: const TextStyle(
                  fontSize: 12,
                  color: Colors.green,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                "Total: ${PipHelper.formatPip(totalAmt)}",
                style: TextStyle(
                  fontSize: 12,
                  color: isDark ? Colors.white54 : Colors.grey[600],
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Installments Details
          Text(
            "Installment Plan",
            style: GoogleFonts.montserrat(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: textColor,
            ),
          ),
          const SizedBox(height: 12),
          if (deal.installments.isEmpty)
            Text(
              "No installment plan generated yet.",
              style: TextStyle(
                fontSize: 12,
                color: isDark ? Colors.white54 : Colors.grey[600],
              ),
            )
          else
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: deal.installments.length,
              itemBuilder: (context, index) {
                final inst = deal.installments[index];
                bool isPaid = inst['status'] == 'Paid';
                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: isDark ? Colors.grey[850] : Colors.grey[50],
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: isPaid
                          ? Colors.green.withOpacity(0.3)
                          : Colors.orange.withOpacity(0.3),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: isPaid
                              ? Colors.green.withOpacity(0.1)
                              : Colors.orange.withOpacity(0.1),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          isPaid ? Icons.check : Icons.access_time,
                          size: 16,
                          color: isPaid ? Colors.green : Colors.orange,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "Amount: ${PipHelper.formatPip(double.tryParse(inst['amount']?.toString() ?? '0') ?? 0)}",
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: textColor,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              "Due Date: ${inst['date']}",
                              style: TextStyle(
                                fontSize: 11,
                                color: isDark
                                    ? Colors.white60
                                    : Colors.grey[600],
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: isPaid ? Colors.green : Colors.orange,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          inst['status'] ?? 'Pending',
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _buildProspectingInfo(Color primaryBlue) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (visitDate != null) _buildReminderBanner(),
        const SizedBox(height: 12),
        Text(
          "Update Status",
          style: GoogleFonts.montserrat(
            fontSize: 14,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        _buildActionTile(
          Icons.call_missed,
          Colors.orange,
          "Called, Not Connected",
          "Increment attempt & set reminder",
          () => _showNotConnectedSheet(),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => _showNotInterestedSheet(),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.red,
                  side: const BorderSide(color: Colors.red),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                child: const Text("Dead Lead"),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton(
                onPressed: () => _showSiteVisitSheet(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.amber.shade700,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                child: const Text(
                  "Schedule Visit",
                  style: TextStyle(color: Colors.white),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSiteVisitInfo(Color primaryBlue) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = isDark ? Colors.grey[850] : Colors.white;
    final borderColor = isDark ? Colors.grey[800]! : Colors.grey.shade200;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: cardColor,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: borderColor),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    "Meetup Details",
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      color: isDark ? Colors.white : Colors.black87,
                    ),
                  ),
                  if (!widget.isAdmin)
                    GestureDetector(
                      onTap: _showEditLocationDialog,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: primaryBlue.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.edit, color: primaryBlue, size: 12),
                            const SizedBox(width: 4),
                            Text(
                              "Edit",
                              style: TextStyle(
                                color: primaryBlue,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Icon(Icons.alarm, color: Colors.amber, size: 18),
                  const SizedBox(width: 8),
                  Text(
                    visitDate ?? "Scheduled",
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: isDark ? Colors.white70 : Colors.black87,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(Icons.location_on, color: Colors.red, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      meetingPoint ?? "Meeting Point Unset",
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: isDark ? Colors.white70 : Colors.black87,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Site Visit Photo Section
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: cardColor,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: borderColor),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    "Site Visit Photo",
                    style: GoogleFonts.montserrat(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                      color: isDark ? Colors.white : Colors.black87,
                    ),
                  ),
                  Row(
                    children: [
                      if (_currentLead.siteVisitPhoto.isNotEmpty)
                        IconButton(
                          onPressed: () {
                            FileDownloadHelper().downloadFile(
                              context: context,
                              url: _currentLead.siteVisitPhoto,
                              fileName:
                                  "SiteVisit_${_currentLead.clientName.replaceAll(' ', '_')}.jpg",
                            );
                          },
                          icon: Icon(
                            Icons.download_rounded,
                            color: primaryBlue,
                            size: 20,
                          ),
                          tooltip: 'Download Photo',
                        ),
                      if (!widget.isAdmin)
                        IconButton(
                          onPressed: _pickAndUploadSiteVisitPhoto,
                          icon: Icon(
                            Icons.add_a_photo,
                            color: primaryBlue,
                            size: 20,
                          ),
                          tooltip: 'Upload/Change Photo',
                        ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (_currentLead.siteVisitPhoto.isNotEmpty)
                SiteVisitPhotoCard(
                  imageUrl: _currentLead.siteVisitPhoto,
                  latitude: _currentLead.siteVisitLatitude,
                  longitude: _currentLead.siteVisitLongitude,
                  datetime: _currentLead.siteVisitDatetime,
                  initialAddress: _capturedSiteVisitAddress,
                  heroTag: 'lead_site_visit_${_currentLead.id}',
                  height: 200,
                )
              else if (!widget.isAdmin)
                InkWell(
                  onTap: _pickAndUploadSiteVisitPhoto,
                  child: Container(
                    height: 100,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: isDark ? Colors.grey[800] : Colors.grey[50],
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: borderColor,
                        style: BorderStyle.solid,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.camera_alt,
                          color: Colors.grey[400],
                          size: 30,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          "Upload Photo with Client",
                          style: TextStyle(
                            color: isDark ? Colors.white38 : Colors.grey[500],
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              else
                const Text(
                  "No photo uploaded.",
                  style: TextStyle(color: Colors.grey, fontSize: 12),
                ),
            ],
          ),
        ),
        const SizedBox(height: 24),

        _buildActionTile(
          Icons.call_missed,
          Colors.orange,
          "Called, Not Connected",
          "Switch off / Busy / No Answer.",
          () => _showNotConnectedSheet(),
        ),
        const SizedBox(height: 10),
        _buildActionTile(
          Icons.refresh,
          Colors.blue,
          "Reschedule Visit",
          "Select new date and time.",
          () => _showSiteVisitSheet(),
        ),
        const SizedBox(height: 20),

        SizedBox(
          width: double.infinity,
          height: 50,
          child: ElevatedButton.icon(
            onPressed: () async {
              if (!widget.isAdmin && _currentLead.siteVisitPhoto.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Please upload a site visit photo before proceeding to follow up.',
                    ),
                    backgroundColor: Colors.red,
                  ),
                );
                return;
              }

              _updateStageInDb("follow up", note: "Site visit completed. Lead moved to Follow Up stage.");
            },
            style: ElevatedButton.styleFrom(
              backgroundColor:
                  (!widget.isAdmin && _currentLead.siteVisitPhoto.isEmpty)
                  ? Colors.grey
                  : const Color(0xFF7C3AED), // distinct vibrant purple for Follow - Up
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            icon: const Icon(Icons.follow_the_signs, color: Colors.white),
            label: const Text(
              "Follow - Up",
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
            ),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          height: 50,
          child: TextButton(
            onPressed: () => _showNotInterestedSheet(),
            child: const Text(
              "Not Interested (Dead Lead)",
              style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
            ),
          ),
        ),
      ],
    );
  }

  // ======================================================================
  // FOLLOW UP STAGE
  // ======================================================================
  Widget _buildFollowUpInfo(Color primaryBlue, Color cardColor) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final borderColor = isDark ? Colors.grey[700]! : Colors.grey[200]!;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.purple.withOpacity(0.3), width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.purple.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.follow_the_signs, color: Colors.purple, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Follow Up Stage',
                      style: GoogleFonts.montserrat(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: Colors.purple,
                      ),
                    ),
                    Text(
                      'Site visit done. Nurture client towards booking.',
                      style: GoogleFonts.montserrat(
                        fontSize: 11,
                        color: isDark ? Colors.white54 : Colors.grey[600],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Divider(color: borderColor),
          const SizedBox(height: 12),

          Text(
            'ACTIONS',
            style: GoogleFonts.montserrat(
              fontWeight: FontWeight.bold,
              fontSize: 11,
              color: Colors.grey[500],
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 12),

          // Call Client
          _buildActionTile(
            Icons.phone_rounded,
            Colors.green,
            'Call Client',
            'Log a call attempt with this client.',
            () async {
              final Uri url = Uri.parse('tel:${_currentLead.clientNumber}');
              if (await canLaunchUrl(url)) {
                await launchUrl(url);
                // Show post-call logging sheet
                if (mounted) _showNotConnectedSheet();
              }
            },
          ),
          const SizedBox(height: 10),

          // Schedule New Site Visit
          _buildActionTile(
            Icons.add_location_alt_outlined,
            Colors.blue,
            'Schedule Another Site Visit',
            'Book a new unit visit for this client.',
            () => _showSiteVisitSheet(),
          ),
          
          const SizedBox(height: 20),

          Divider(color: borderColor),
          const SizedBox(height: 16),

          // Mark as Booking (client confirmed) – advisor only
          if (!widget.isAdmin) ...[
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                onPressed: () async {
                  final confirm = await showDialog<bool>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: Text(
                        'Confirm Booking',
                        style: GoogleFonts.montserrat(fontWeight: FontWeight.bold),
                      ),
                      content: Text(
                        'Is the client confirmed and ready to book? This will create a booking and send it for admin verification.',
                        style: GoogleFonts.montserrat(fontSize: 13),
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(ctx, false),
                          child: const Text('Cancel'),
                        ),
                        ElevatedButton(
                          onPressed: () => Navigator.pop(ctx, true),
                          style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
                          child: const Text('Yes, Book Now', style: TextStyle(color: Colors.white)),
                        ),
                      ],
                    ),
                  );

                  if (confirm != true || !mounted) return;

                  try {
                    final dealProvider = context.read<AdminDealProvider>();
                    final authProvider = context.read<AuthProvider>();

                    final bool dealSuccess = await dealProvider.initiateDeal(
                      clientName: _currentLead.clientName,
                      clientNumber: _currentLead.clientNumber,
                      clientEmail: '',
                      advisorCode: authProvider.currentUser?.advisorCode ?? '',
                      leadId: _currentLead.id.toString(),
                      propertyId: _selectedProject?.id.toString() ?? selectedPropertyId?.toString() ?? '0',
                      unitId: _selectedUnit?.id.toString() ?? selectedUnitId?.toString() ?? '0',
                    );

                    if (!dealSuccess) {
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Failed to create booking. Please select a Project and Unit first.'),
                            backgroundColor: Colors.red,
                          ),
                        );
                      }
                      return;
                    }
                  } catch (e) {
                    debugPrint('Failed to create booking from Follow Up: $e');
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
                      );
                    }
                    return;
                  }

                  _updateStageInDb(
                    'pending_verification',
                    note: 'Client confirmed interest after Follow Up. Booking submitted for admin verification.',
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                icon: const Icon(Icons.check_circle_outline, color: Colors.white),
                label: Text(
                  'Client Confirmed – Mark as Booking',
                  style: GoogleFonts.montserrat(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Mark as Dead Lead
            SizedBox(
              width: double.infinity,
              height: 50,
              child: TextButton.icon(
                onPressed: () => _showNotInterestedSheet(),
                icon: const Icon(Icons.cancel_outlined, color: Colors.red),
                label: Text(
                  'Not Interested – Mark as Dead Lead',
                  style: GoogleFonts.montserrat(
                    color: Colors.red,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ======================================================================
  // BOOKING FLOW
  // ======================================================================
  Widget _buildBookingFlow(Color primaryBlue, Color cardColor) {
    if (widget.isAdmin) {
      return _buildAdminTokenCollectionFlow();
    } else {
      return _buildAdvisorDocumentUploadFlow(primaryBlue);
    }
  }

  Widget _buildAdminTokenCollectionFlow() {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: Colors.orange, width: 1),
        borderRadius: BorderRadius.circular(12),
        color: Colors.orange.withOpacity(0.1),
      ),
      padding: const EdgeInsets.all(30),
      alignment: Alignment.center,
      child: Column(
        children: [
          const Icon(Icons.timer, color: Colors.orange, size: 40),
          const SizedBox(height: 20),
          const Text(
            "Booking Verification Pending",
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          const Text(
            "Verify the site visit and booking details to complete this lead.",
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton.icon(
              onPressed: () => _updateStageInDb("completed", note: "Booking verified by Admin. Lead successfully completed."),
              icon: const Icon(Icons.check_circle_outline, color: Colors.white),
              label: const Text(
                "Verify & Mark as Booking Success",
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAdvisorDocumentUploadFlow(Color primaryBlue) {
    if (currentStage == 'pending_verification' || currentStage == 'booking') {
      return _buildPendingVerificationView();
    }

    return const SizedBox.shrink();
  }



  Widget _buildVerifiedDealView() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.green.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.check_circle, color: Colors.green),
              SizedBox(width: 8),
              Text(
                "Deal Verified & Tokenized",
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  color: Colors.green,
                ),
              ),
            ],
          ),
          const Divider(height: 30),
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text("Token ID", style: TextStyle(color: Colors.grey)),
                Text(
                  "#$_generatedTokenId",
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text("Amount", style: TextStyle(color: Colors.grey)),
                Text(
                  PipHelper.formatPip(double.tryParse(_tokenAmountCtrl.text) ?? 0),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () async {
                _triggerLocalNotification("Generating PDF", "Please wait...");
                final file = await TokenReceiptGenerator.generateAndSaveReceipt(
                  customerName: _currentLead.clientName,
                  mobileNumber: _currentLead.clientNumber,
                  projectName: _selectedProject?.projectName ?? 'N/A',
                  unitNumber: _selectedUnit?.unitNumber ?? _selectedUnit?.plotNumber ?? 'N/A',
                  dimensions: 'N/A', // Update if fields available
                  buildUpArea: 'N/A', // Update if fields available
                  tokenAmount: _tokenAmountCtrl.text,
                  modeOfPayment: _paymentMode,
                  dueDate: 'N/A',
                  status: 'Received',
                  tokenId: _generatedTokenId ?? 'Unknown',
                );
                if (file != null) {
                  _triggerLocalNotification("Download Complete", "Receipt saved at \${file.path}");
                } else {
                  if (context.mounted) {
                    UIHelper.showError(context, "Failed to generate receipt PDF.");
                  }
                }
              },
              icon: const Icon(Icons.download, size: 18),
              label: const Text("Download Receipt"),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton.icon(
              onPressed: () {
                DealModel newDeal = DealModel(
                  id: int.parse(_currentLead.id),
                  clientName: _currentLead.clientName,
                  clientNumber: _currentLead.clientNumber,
                  advisorCode: _currentLead.advisorCode,
                  clientEmail : '',
                  clientAdharFront: '',
                  clientAdharBack: '',
                  clientPanFront: '',
                  clientPanBack: '',
                  propertyId: _selectedProject?.id ?? selectedPropertyId ?? 0,
                  unitId: _selectedUnit?.id ?? selectedUnitId ?? 0,
                  stage: 'booking',
                  leadId: int.parse(_currentLead.id),
                  isResale: false,
                  notes: [],
                  dealStatus: 'verified',
                  tokenPaymentMode: _paymentMode,
                  paymentStatus: 'Pending',
                  createdAt: DateTime.now().toString(),
                  updatedAt: DateTime.now().toString(),
                  propertyDocs: [],
                  installments: [],
                );

                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => DealManagementScreen(
                      deal: newDeal,
                      isReraApproved: false,
                    ),
                  ),
                );
              },
              icon: const Icon(Icons.tune, color: Colors.white),
              label: const Text(
                "Configure Payment Plan",
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue.shade800,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPendingVerificationView() {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: Colors.orange, width: 1),
        borderRadius: BorderRadius.circular(12),
        color: Colors.orange.withOpacity(0.1),
      ),
      padding: const EdgeInsets.all(30),
      alignment: Alignment.center,
      child: const Column(
        children: [
          Icon(Icons.timer, color: Colors.orange, size: 40),
          SizedBox(height: 20),
          Text(
            "Booking Verification Pending",
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          SizedBox(height: 8),
          Text(
            "The administration is reviewing the site visit and booking details.",
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey),
          ),
        ],
      ),
    );
  }

  Widget _buildRejectionInfo() {
    final reasonText = (rejectionReason != null && rejectionReason!.isNotEmpty)
        ? rejectionReason!
        : (_currentLead.reason.isNotEmpty
            ? _currentLead.reason
            : "Marked as Not Interested / Dead Lead");

    return Container(
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.only(bottom: 16),
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.red.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.red.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Colors.red.shade100,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.cancel_outlined, color: Colors.red, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Lead Marked as Dead",
                      style: GoogleFonts.montserrat(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                        color: Colors.red.shade800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      "This lead is currently inactive.",
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.red.shade700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(10),
            width: double.infinity,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.red.shade100),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Reason:",
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: Colors.grey.shade600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  reasonText,
                  style: const TextStyle(
                    fontSize: 13,
                    color: Colors.black87,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 44,
            child: ElevatedButton.icon(
              onPressed: () => _showReopenLeadDialog(),
              icon: const Icon(Icons.replay, color: Colors.white, size: 18),
              label: const Text(
                "Reopen Lead",
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF16A34A),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                elevation: 0,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showReopenLeadDialog() {
    String selectedTargetStage = 'prospecting';
    final noteController = TextEditingController();

    showDialog(
      context: context,
      builder: (dialogCtx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: Colors.green.shade50,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.replay, color: Colors.green, size: 22),
                  ),
                  const SizedBox(width: 10),
                  const Text(
                    "Reopen Lead",
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                  ),
                ],
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "Select which stage to return this lead to:",
                      style: TextStyle(fontSize: 13, color: Colors.black87),
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      value: selectedTargetStage,
                      decoration: InputDecoration(
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 12,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: 'prospecting',
                          child: Text('Prospecting (Recommended)'),
                        ),
                        DropdownMenuItem(
                          value: 'suspecting',
                          child: Text('Suspecting'),
                        ),
                        DropdownMenuItem(
                          value: 'follow up',
                          child: Text('Follow Up'),
                        ),
                      ],
                      onChanged: (val) {
                        if (val != null) {
                          setDialogState(() => selectedTargetStage = val);
                        }
                      },
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      "Reopen Note / Reason:",
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: noteController,
                      maxLines: 3,
                      decoration: InputDecoration(
                        hintText: "e.g., Client contacted again, interested in visiting...",
                        hintStyle: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade400,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        contentPadding: const EdgeInsets.all(12),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogCtx),
                  child: const Text("Cancel"),
                ),
                ElevatedButton(
                  onPressed: () async {
                    final reasonStr = noteController.text.trim();
                    final stageCapitalized = selectedTargetStage == 'follow up'
                        ? 'Follow Up'
                        : (selectedTargetStage[0].toUpperCase() +
                            selectedTargetStage.substring(1));
                    final userRole = widget.isAdmin ? 'Admin' : 'Advisor';
                    final noteMessage =
                        "Lead reopened by $userRole and moved to $stageCapitalized.${reasonStr.isNotEmpty ? ' Note: $reasonStr' : ''}";

                    Navigator.pop(dialogCtx);

                    setState(() {
                      currentStage = selectedTargetStage.toLowerCase();
                      attemptCounter = 0;
                      rejectionReason = '';
                    });

                    await _updateStageInDb(
                      selectedTargetStage,
                      note: noteMessage,
                      reason: '',
                    );

                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            "Lead reopened and moved to $stageCapitalized successfully.",
                          ),
                          backgroundColor: Colors.green,
                        ),
                      );
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: const Text(
                    "Reopen Lead",
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // ======================================================================
  // BOTTOM SHEETS
  // ======================================================================
  Widget _buildActionTile(
    IconData icon,
    Color color,
    String title,
    String subtitle,
    VoidCallback onTap,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Card(
      elevation: 0,
      color: isDark ? Colors.grey[850] : Colors.white,
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(
          color: isDark ? Colors.grey[800]! : Colors.grey.shade200,
        ),
      ),
      child: ListTile(
        onTap: onTap,
        leading: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Icon(icon, color: color),
        ),
        title: Text(
          title,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 14,
            color: isDark ? Colors.white : Colors.black87,
          ),
        ),
        subtitle: Text(
          subtitle,
          style: TextStyle(
            fontSize: 12,
            color: isDark ? Colors.white60 : Colors.grey,
          ),
        ),
        trailing: Icon(
          Icons.chevron_right,
          color: isDark ? Colors.white38 : Colors.grey,
        ),
      ),
    );
  }

  Widget _buildClickablePropertyCard(String propName) {
    final primaryBlue = AppColors.getPrimaryBlue(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return GestureDetector(
      onTap: _selectedUnit != null && _selectedProject != null
          ? () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => AdvisorUnitDetailsScreen(
                  unit: _selectedUnit!,
                  project: _selectedProject!,
                ),
              ),
            )
          : null,
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              primaryBlue.withOpacity(0.08),
              primaryBlue.withOpacity(0.03),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: primaryBlue.withOpacity(0.25)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: primaryBlue.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      'INTERESTED PROPERTY',
                      style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                        color: primaryBlue,
                      ),
                    ),
                  ),
                  const Spacer(),
                  if (_selectedUnit != null)
                    Icon(Icons.open_in_new, size: 14, color: primaryBlue),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                propName,
                style: GoogleFonts.montserrat(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                  color: isDark ? Colors.white : Colors.black87,
                ),
              ),
              if (_selectedUnit != null) ...[
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      () {
                        final price = _selectedUnit!.calculatedPrice;
                        return price >= 10000000
                            ? '₹${(price / 10000000).toStringAsFixed(2)} Cr'
                            : '₹${(price / 100000).toStringAsFixed(2)} L';
                      }(),
                      style: GoogleFonts.montserrat(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: primaryBlue,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color:
                            _selectedUnit!.availabilityStatus.toLowerCase() ==
                                'available'
                            ? Colors.green.shade50
                            : Colors.red.shade50,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color:
                              _selectedUnit!.availabilityStatus.toLowerCase() ==
                                  'available'
                              ? Colors.green.shade200
                              : Colors.red.shade200,
                        ),
                      ),
                      child: Text(
                        _selectedUnit!.availabilityStatus,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color:
                              _selectedUnit!.availabilityStatus.toLowerCase() ==
                                  'available'
                              ? Colors.green.shade700
                              : Colors.red.shade700,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _unitChip(IconData icon, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11, color: color),
          const SizedBox(width: 4),
          Text(
            label.isEmpty ? 'N/A' : label,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReminderBanner() {
    if (visitDate == null) return const SizedBox.shrink();

    String dateStr = visitDate!;
    String timeStr = '';

    try {
      final parsedDate = DateTime.parse(visitDate!);
      dateStr = DateFormat('MMM dd, yyyy').format(parsedDate);
      timeStr = DateFormat('hh:mm a').format(parsedDate);
    } catch (e) {
      final parts = visitDate!.split(' ');
      if (parts.length >= 2) {
        dateStr = parts[0];
        timeStr = parts.sublist(1).join(' ');
      }
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? Colors.blue.withOpacity(0.1) : Colors.blue.shade50,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? Colors.blue.withOpacity(0.3) : Colors.blue.shade200,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.blue.withOpacity(0.2),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.notifications_active,
                  size: 16,
                  color: Colors.blue,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                "Upcoming Follow-up",
                style: GoogleFonts.montserrat(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : Colors.black87,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    vertical: 12,
                    horizontal: 12,
                  ),
                  decoration: BoxDecoration(
                    color: Theme.of(context).cardColor,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey.withOpacity(0.15)),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.calendar_today,
                        size: 16,
                        color: Colors.grey.shade600,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          dateStr,
                          style: GoogleFonts.montserrat(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: isDark ? Colors.white : Colors.black87,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (timeStr.isNotEmpty) ...[
                const SizedBox(width: 12),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      vertical: 12,
                      horizontal: 12,
                    ),
                    decoration: BoxDecoration(
                      color: Theme.of(context).cardColor,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey.withOpacity(0.15)),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.access_time,
                          size: 16,
                          color: Colors.grey.shade600,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            timeStr,
                            style: GoogleFonts.montserrat(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: isDark ? Colors.white : Colors.black87,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Future<String?> _showDateTimePicker(BuildContext context) async {
    DateTime tempDate = DateTime.now();
    TimeOfDay tempTime = TimeOfDay.now();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: isDark ? Colors.grey[900] : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (context, setSheetState) => Container(
          height: 550,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: isDark ? Colors.grey[900] : Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    "Select Date",
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                      color: isDark ? Colors.white : Colors.black87,
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(ctx),
                    icon: Icon(
                      Icons.close,
                      color: isDark ? Colors.white70 : Colors.black54,
                    ),
                  ),
                ],
              ),
              Expanded(
                child: Theme(
                  data: Theme.of(context).copyWith(
                    colorScheme: ColorScheme.fromSeed(
                      seedColor: Colors.blue,
                      brightness: isDark ? Brightness.dark : Brightness.light,
                    ),
                  ),
                  child: CalendarDatePicker(
                    initialDate: tempDate,
                    firstDate: DateTime.now(),
                    lastDate: DateTime.now().add(const Duration(days: 365)),
                    onDateChanged: (d) => setSheetState(() => tempDate = d),
                  ),
                ),
              ),
              InkWell(
                onTap: () async {
                  final t = await showTimePicker(
                    context: context,
                    initialTime: tempTime,
                  );
                  if (t != null) setSheetState(() => tempTime = t);
                },
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: isDark ? Colors.grey[850] : Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        "Time:",
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: isDark ? Colors.white70 : Colors.black87,
                        ),
                      ),
                      Text(
                        tempTime.format(context),
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.blue,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    String f =
                        "${tempDate.year}-${tempDate.month.toString().padLeft(2, '0')}-${tempDate.day.toString().padLeft(2, '0')} ${tempTime.hour.toString().padLeft(2, '0')}:${tempTime.minute.toString().padLeft(2, '0')}:00";
                    Navigator.pop(ctx, f);
                  },
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.blue),
                  child: const Text(
                    "Confirm",
                    style: TextStyle(color: Colors.white),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showNotConnectedSheet() {
    String? localReminder;
    String? selectedReason;
    final List<String> reasons = [
      "Switch Off",
      "Busy",
      "Not Answered",
      "Call Later",
      "Network Issue",
    ];
    final isDark = Theme.of(context).brightness == Brightness.dark;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: isDark ? Colors.grey[900] : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (context, setSheetState) => Padding(
          padding: EdgeInsets.only(
            left: 24,
            right: 24,
            top: 24,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: isDark
                          ? Colors.orange.withOpacity(0.1)
                          : Colors.orange.shade50,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.call_missed, color: Colors.orange),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    "Call Not Connected",
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: isDark ? Colors.white : Colors.black87,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Text(
                "Select Reason",
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white60 : Colors.grey,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: reasons.map((reason) {
                  bool isSelected = selectedReason == reason;
                  return ChoiceChip(
                    label: Text(reason),
                    selected: isSelected,
                    onSelected: (val) => setSheetState(
                      () => selectedReason = val ? reason : null,
                    ),
                    selectedColor: Colors.blue,
                    backgroundColor: isDark ? Colors.grey[850] : Colors.white,
                    labelStyle: TextStyle(
                      color: isSelected
                          ? Colors.white
                          : (isDark ? Colors.white70 : Colors.black87),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 24),
              Text(
                "Follow-up Reminder (Optional)",
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white60 : Colors.grey,
                ),
              ),
              const SizedBox(height: 12),
              InkWell(
                onTap: () async {
                  String? r = await _showDateTimePicker(context);
                  if (r != null) setSheetState(() => localReminder = r);
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    color: isDark ? Colors.grey[850] : const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isDark ? Colors.grey[800]! : Colors.grey.shade300,
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.alarm, size: 20, color: Colors.blue),
                      const SizedBox(width: 12),
                      Text(
                        localReminder ?? "Set Date & Time",
                        style: TextStyle(
                          color: localReminder != null
                              ? (isDark ? Colors.white : Colors.black87)
                              : Colors.grey,
                          fontWeight: localReminder != null
                              ? FontWeight.bold
                              : FontWeight.normal,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  onPressed: () {
                    if (selectedReason == null) return;
                    visitDate = localReminder;
                    _incrementAttemptAndCheck(selectedReason!);
                    Navigator.pop(ctx);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.orange,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    "Save & Update Counter",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showSiteVisitSheet() {
    String? localSelectedProp = selectedProperty;
    String? localVisitDate;
    TextEditingController meetingPointCtrl = TextEditingController(
      text: meetingPoint,
    );
    final isDark = Theme.of(context).brightness == Brightness.dark;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: isDark ? Colors.grey[900] : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (context, setSheetState) => Padding(
          padding: EdgeInsets.only(
            left: 24,
            right: 24,
            top: 24,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: isDark
                          ? Colors.orange.withOpacity(0.1)
                          : Colors.orange.shade50,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.location_on, color: Colors.orange),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    "Schedule Site Visit",
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: isDark ? Colors.white : Colors.black87,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Text(
                "Select Property",
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white60 : Colors.grey,
                ),
              ),
              const SizedBox(height: 8),
              InkWell(
                onTap: () => _showCascadedPropertySheet(
                  (prop, unitId, unit, project) => setSheetState(() {
                    localSelectedProp = prop;
                    selectedPropertyId = project.id;
                    selectedUnitId = unit.id;
                    _selectedUnit = unit;
                    _selectedProject = project;
                  }),
                ),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    color: isDark ? Colors.grey[850] : Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isDark ? Colors.grey[800]! : Colors.grey.shade300,
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.apartment, color: Colors.blue, size: 20),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          localSelectedProp ?? "Select Project & Unit",
                          style: TextStyle(
                            fontWeight: localSelectedProp != null
                                ? FontWeight.bold
                                : FontWeight.normal,
                            color: localSelectedProp != null
                                ? (isDark ? Colors.white70 : Colors.black87)
                                : Colors.grey,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const Icon(Icons.arrow_drop_down, color: Colors.grey),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                "Date & Time",
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white60 : Colors.grey,
                ),
              ),
              const SizedBox(height: 8),
              InkWell(
                onTap: () async {
                  String? t = await _showDateTimePicker(context);
                  if (t != null) setSheetState(() => localVisitDate = t);
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    color: isDark ? Colors.grey[850] : Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isDark ? Colors.grey[800]! : Colors.grey.shade300,
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.calendar_month,
                        color: Colors.orange,
                        size: 20,
                      ),
                      const SizedBox(width: 12),
                      Text(
                        localVisitDate ?? "Select Date & Time",
                        style: TextStyle(
                          fontWeight: localVisitDate != null
                              ? FontWeight.bold
                              : FontWeight.normal,
                          color: localVisitDate != null
                              ? (isDark ? Colors.white70 : Colors.black87)
                              : Colors.grey,
                        ),
                      ),
                      const Spacer(),
                      const Icon(Icons.arrow_drop_down, color: Colors.grey),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: meetingPointCtrl,
                style: TextStyle(color: isDark ? Colors.white : Colors.black87),
                decoration: InputDecoration(
                  labelText: "Meeting Point (Optional)",
                  labelStyle: TextStyle(
                    color: isDark ? Colors.white60 : Colors.grey,
                  ),
                  border: const OutlineInputBorder(),
                  enabledBorder: OutlineInputBorder(
                    borderSide: BorderSide(
                      color: isDark ? Colors.grey[800]! : Colors.grey.shade300,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  onPressed: () {
                    if (localSelectedProp == null || localVisitDate == null) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Please select Property and Date.'),
                        ),
                      );
                      return;
                    }

                    selectedProperty = localSelectedProp;
                    visitDate = localVisitDate;
                    meetingPoint = meetingPointCtrl.text;

                    bool isReschedule = (currentStage == 'site visit');

                    if (isReschedule) {
                      setState(() => attemptCounter++);
                      if (attemptCounter >= 10) {
                        setState(() {
                          currentStage = 'dead';
                          rejectionReason =
                              "Max attempts (10) reached during reschedule.";
                        });
                        _updateStageInDb(
                          'dead',
                          note:
                              "System Auto-Closed: Max attempts (10) reached while rescheduling.",
                        );
                        Navigator.pop(ctx);
                        _triggerLocalNotification(
                          "Lead Closed Automatically",
                          "Maximum communication attempts (10) reached.",
                        );
                        return;
                      }
                    } else {
                      setState(() => attemptCounter = 0);
                    }

                    String title = isReschedule
                        ? "Rescheduled visit"
                        : "Scheduled visit";
                    String noteText =
                        "$title\ndate : $visitDate\nlocation:   $selectedProperty.\n Meeting point: $meetingPoint";

                    _updateStageInDb("site visit", note: noteText);
                    Navigator.pop(ctx);

                    _triggerLocalNotification(
                      isReschedule ? "Visit Rescheduled" : "Visit Scheduled",
                      "With client at $localSelectedProp",
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.orange,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    "Confirm Visit",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showNotInterestedSheet() {
    String? selectedReason;
    final List<String> reasons = [
      "Already bought",
      "Just browsing",
      "Budget Issue",
      "Location Issue",
      "Others",
    ];
    TextEditingController notesCtrl = TextEditingController();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    showModalBottomSheet(
      backgroundColor: isDark ? Colors.grey[900] : Colors.white,
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (context, setSheetState) => Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                "Mark as Not Interested",
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : Colors.black87,
                ),
              ),
              const SizedBox(height: 16),
              Theme(
                data: Theme.of(context).copyWith(
                  canvasColor: isDark ? Colors.grey[850] : Colors.white,
                ),
                child: DropdownButtonFormField<String>(
                  initialValue: selectedReason,
                  dropdownColor: isDark ? Colors.grey[850] : Colors.white,
                  style: TextStyle(
                    color: isDark ? Colors.white70 : Colors.black87,
                  ),
                  items: reasons
                      .map(
                        (e) => DropdownMenuItem(
                          value: e,
                          child: Text(
                            e,
                            style: TextStyle(
                              color: isDark ? Colors.white : Colors.black87,
                            ),
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (v) => setSheetState(() => selectedReason = v),
                  decoration: InputDecoration(
                    labelText: "Reason",
                    labelStyle: TextStyle(
                      color: isDark ? Colors.white60 : Colors.grey,
                    ),
                    border: const OutlineInputBorder(),
                    enabledBorder: OutlineInputBorder(
                      borderSide: BorderSide(
                        color: isDark
                            ? Colors.grey[800]!
                            : Colors.grey.shade300,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: notesCtrl,
                style: TextStyle(color: isDark ? Colors.white : Colors.black87),
                decoration: InputDecoration(
                  labelText: "Notes",
                  labelStyle: TextStyle(
                    color: isDark ? Colors.white60 : Colors.grey,
                  ),
                  border: const OutlineInputBorder(),
                  enabledBorder: OutlineInputBorder(
                    borderSide: BorderSide(
                      color: isDark ? Colors.grey[800]! : Colors.grey.shade300,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    if (selectedReason == null) return;
                    rejectionReason = "$selectedReason - ${notesCtrl.text}";
                    _updateStageInDb(
                      "dead",
                      reason: rejectionReason,
                      note:
                          "Not Interested\nReason : $selectedReason\nNote : ${notesCtrl.text}",
                    );
                    Navigator.pop(ctx);
                  },
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                  child: const Text(
                    "Confirm Dead Lead",
                    style: TextStyle(color: Colors.white),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showInterestedSheet() {
    String? localProp = selectedProperty;
    String? localReminder;
    TextEditingController localNoteCtrl = TextEditingController();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: isDark ? Colors.grey[900] : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          left: 24,
          right: 24,
          top: 24,
          bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
        ),
        child: StatefulBuilder(
          builder: (context, setSheetState) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: isDark
                          ? Colors.blue.withOpacity(0.1)
                          : Colors.blue.shade50,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.psychology, color: Colors.blue),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    "Mark as Interested",
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: isDark ? Colors.white : Colors.black87,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              InkWell(
                onTap: () => _showCascadedPropertySheet(
                  (prop, unitId, unit, project) => setSheetState(() {
                    localProp = prop;
                    selectedPropertyId = project.id;
                    selectedUnitId = unit.id;
                    _selectedUnit = unit;
                    _selectedProject = project;
                  }),
                ),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    color: isDark ? Colors.grey[850] : Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isDark ? Colors.grey[800]! : Colors.grey.shade300,
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.apartment, color: Colors.blue, size: 20),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          localProp ?? "Select Project & Unit",
                          style: TextStyle(
                            fontWeight: localProp != null
                                ? FontWeight.bold
                                : FontWeight.normal,
                            color: localProp != null
                                ? (isDark ? Colors.white70 : Colors.black87)
                                : Colors.grey,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Icon(Icons.arrow_drop_down, color: Colors.grey),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: localNoteCtrl,
                maxLines: 2,
                style: TextStyle(color: isDark ? Colors.white : Colors.black87),
                decoration: InputDecoration(
                  hintText: "Add Advisor Note...",
                  hintStyle: TextStyle(
                    color: isDark ? Colors.white38 : Colors.grey,
                  ),
                  fillColor: isDark
                      ? Colors.grey[850]
                      : const Color(0xFFF8FAFC),
                  filled: true,
                  border: OutlineInputBorder(
                    borderSide: BorderSide.none,
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              InkWell(
                onTap: () async {
                  String? t = await _showDateTimePicker(context);
                  if (t != null) setSheetState(() => localReminder = t);
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: isDark
                        ? Colors.blue.withOpacity(0.15)
                        : Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.alarm, size: 18, color: Colors.blue),
                      const SizedBox(width: 12),
                      Text(
                        localReminder ?? "Set Follow-up Reminder",
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.blue,
                        ),
                      ),
                      const Spacer(),
                      if (localReminder == null)
                        const Icon(Icons.add, size: 16, color: Colors.blue),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  onPressed: () {
                    attemptCounter = 0;
                    selectedProperty = localProp;
                    visitDate = localReminder;
                    noteController.text = localNoteCtrl.text;
                    _updateStageInDb(
                      "prospecting",
                      note:
                          "Marked Interested\nProject : $localProp\nNote : ${localNoteCtrl.text}",
                    );
                    Navigator.pop(ctx);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    "Move to Prospecting",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showEditLeadSheet() {
    final primaryBlue = AppColors.getPrimaryBlue(context);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _EditLeadForm(
        lead: _currentLead,
        primaryBlue: primaryBlue,
        isAdmin: widget.isAdmin,
        onSuccess: (updatedLead) {
          setState(() {
            _currentLead = updatedLead;
          });
        },
      ),
    );
  }
}

// ======================================================================
// EDIT LEAD FORM (THE NEW BOTTOM SHEET)
// ======================================================================
class _EditLeadForm extends StatefulWidget {
  final LeadModel lead;
  final Color primaryBlue;
  final bool isAdmin;
  final Function(LeadModel) onSuccess;

  const _EditLeadForm({
    required this.lead,
    required this.primaryBlue,
    required this.isAdmin,
    required this.onSuccess,
  });

  @override
  State<_EditLeadForm> createState() => _EditLeadFormState();
}

class _EditLeadFormState extends State<_EditLeadForm> {
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _ageCtrl = TextEditingController();
  final _occCtrl = TextEditingController();
  final _incomeCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();

  String _category = 'A';
  String _potential = 'Warm';
  String _ownsHouse = 'No';
  String _decisionMaker = 'No';
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _nameCtrl.text = widget.lead.clientName;
    _phoneCtrl.text = widget.lead.clientNumber;
    _ageCtrl.text = widget.lead.clientAge == 'N/A' ? '' : widget.lead.clientAge;
    _occCtrl.text = widget.lead.clientOccupation == 'N/A'
        ? ''
        : widget.lead.clientOccupation;
    _incomeCtrl.text = widget.lead.annualIncome == 'N/A'
        ? ''
        : widget.lead.annualIncome;
    _addressCtrl.text = widget.lead.clientAddress == 'N/A'
        ? ''
        : widget.lead.clientAddress;

    if (['A', 'B', 'C'].contains(widget.lead.leadCategory.toUpperCase())) {
      _category = widget.lead.leadCategory.toUpperCase();
    }
    if (['Hot', 'Warm', 'Cold'].contains(widget.lead.leadPotential)) {
      _potential = widget.lead.leadPotential;
    }
    _ownsHouse =
        (widget.lead.ownsHouse == '1' ||
            widget.lead.ownsHouse.toLowerCase() == 'yes')
        ? 'Yes'
        : 'No';
    _decisionMaker = widget.lead.keyDecisionMaker ? 'Yes' : 'No';
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _ageCtrl.dispose();
    _occCtrl.dispose();
    _incomeCtrl.dispose();
    _addressCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      decoration: BoxDecoration(
        color: isDark ? Colors.grey[900] : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
        top: 20,
        left: 20,
        right: 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Update Client Details',
                style: GoogleFonts.montserrat(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          const Divider(),
          Flexible(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: _buildTextField('Client Name', _nameCtrl),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: _buildTextField(
                          'Phone Number',
                          _phoneCtrl,
                          isNumber: true,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: _buildTextField('Age', _ageCtrl, isNumber: true),
                      ),
                      const SizedBox(width: 16),
                      Expanded(child: _buildTextField('Occupation', _occCtrl)),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: _buildTextField('Annual Income', _incomeCtrl),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: _buildDropdown(
                          'Decision Maker?',
                          _decisionMaker,
                          ['Yes', 'No'],
                          (v) => setState(() => _decisionMaker = v!),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: _buildDropdown('Category', _category, [
                          'A',
                          'B',
                          'C',
                        ], (v) => setState(() => _category = v!)),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: _buildDropdown(
                          'Potential',
                          _potential,
                          ['Hot', 'Warm', 'Cold'],
                          (v) => setState(() => _potential = v!),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: _buildDropdown(
                          'Owns House?',
                          _ownsHouse,
                          ['Yes', 'No'],
                          (v) => setState(() => _ownsHouse = v!),
                        ),
                      ),
                      const SizedBox(width: 16),
                      const Expanded(child: SizedBox()),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: _buildTextField(
                          'Full Address',
                          _addressCtrl,
                          maxLines: 2,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _isSaving
                          ? null
                          : () async {
                              setState(() => _isSaving = true);

                              final data = {
                                "client_name": _nameCtrl.text,
                                "client_number": _phoneCtrl.text,
                                "source": widget.lead.source,
                                "client_age": _ageCtrl.text,
                                "client_occupation": _occCtrl.text,
                                "lead_category": _category,
                                "lead_potential": _potential,
                                "client_address": _addressCtrl.text,
                                "owns_house": _ownsHouse == 'Yes' ? 1 : 0,
                                "annual_income": _incomeCtrl.text,
                                "key_decision_maker": _decisionMaker == 'Yes'
                                    ? 1
                                    : 0,
                              };

                              bool success = false;
                              try {
                                if (widget.isAdmin) {
                                  final provider = context
                                      .read<AdminLeadProvider>();
                                  success = await provider.updateLeadStage(
                                    widget.lead.id,
                                    widget.lead.stage,
                                    extraData: data,
                                  );
                                } else {
                                  final provider = context
                                      .read<AdvisorLeadProvider>();
                                  final advisorCode =
                                      context
                                          .read<AuthProvider>()
                                          .currentUser
                                          ?.advisorCode ??
                                      '';
                                  success = await provider.updateLeadStage(
                                    widget.lead.id,
                                    widget.lead.stage,
                                    advisorCode,
                                    extraData: data,
                                  );
                                }
                              } finally {
                                if (mounted) setState(() => _isSaving = false);
                              }

                              if (success && mounted) {
                                LeadModel updatedLead = LeadModel(
                                  id: widget.lead.id,
                                  clientName: _nameCtrl.text,
                                  clientNumber: _phoneCtrl.text,
                                  advisorCode: widget.lead.advisorCode,
                                  source: widget.lead.source,
                                  clientAge: _ageCtrl.text,
                                  clientOccupation: _occCtrl.text,
                                  leadCategory: _category,
                                  leadPotential: _potential,
                                  clientAddress: _addressCtrl.text,
                                  description: widget.lead.description,
                                  ownsHouse: _ownsHouse,
                                  annualIncome: _incomeCtrl.text,
                                  keyDecisionMaker: _decisionMaker == 'Yes',
                                  isPriority: widget.lead.isPriority,
                                  siteVisitPhoto: widget.lead.siteVisitPhoto,
                                  stage: widget.lead.stage,
                                  propertyId: widget.lead.propertyId,
                                  callOutCome: widget.lead.callOutCome,
                                  reason: widget.lead.reason,
                                  notes: widget.lead.notes,
                                  reminder: widget.lead.reminder,
                                  meetingPoint: widget.lead.meetingPoint,
                                  communicationAttempt:
                                      widget.lead.communicationAttempt,
                                  createdAt: widget.lead.createdAt,
                                  updatedAt: widget.lead.updatedAt,
                                  unitId: widget.lead.unitId,
                                );
                                widget.onSuccess(updatedLead);
                                Navigator.pop(context);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Client details updated successfully!',
                                    ),
                                  ),
                                );
                              }
                            },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: widget.primaryBlue,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 0,
                      ),
                      child: _isSaving
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                          : const Text(
                              'Save Changes',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTextField(
    String label,
    TextEditingController controller, {
    bool isNumber = false,
    int maxLines = 1,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.montserrat(
            fontSize: 10,
            fontWeight: FontWeight.bold,
            color: isDark ? Colors.white60 : Colors.grey[600],
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          maxLines: maxLines,
          keyboardType: isNumber ? TextInputType.number : TextInputType.text,
          style: GoogleFonts.montserrat(
            fontSize: 13,
            color: isDark ? Colors.white : Colors.black87,
          ),
          decoration: InputDecoration(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 10,
            ),
            filled: true,
            fillColor: isDark
                ? Colors.grey[850]
                : Colors.grey.withOpacity(0.05),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(
                color: isDark ? Colors.grey[800]! : Colors.grey.shade300,
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(
                color: isDark ? Colors.grey[800]! : Colors.grey.shade300,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDropdown(
    String label,
    String value,
    List<String> items,
    ValueChanged<String?> onChanged,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.montserrat(
            fontSize: 10,
            fontWeight: FontWeight.bold,
            color: isDark ? Colors.white60 : Colors.grey[600],
          ),
        ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: isDark ? Colors.grey[850] : Colors.grey.withOpacity(0.05),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isDark ? Colors.grey[800]! : Colors.grey.shade300,
            ),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: value,
              isExpanded: true,
              dropdownColor: isDark ? Colors.grey[850] : Colors.white,
              icon: const Icon(Icons.keyboard_arrow_down, color: Colors.grey),
              style: GoogleFonts.montserrat(
                fontSize: 13,
                color: isDark ? Colors.white : Colors.black87,
              ),
              items: items
                  .map(
                    (item) => DropdownMenuItem(
                      value: item,
                      child: Text(
                        item,
                        style: TextStyle(
                          color: isDark ? Colors.white : Colors.black87,
                        ),
                      ),
                    ),
                  )
                  .toList(),
              onChanged: onChanged,
            ),
          ),
        ),
      ],
    );
  }
}
