import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../features/admin/data/models/lead_models.dart';
import '../../features/advisor/presentation/screens/lead_details_screen.dart';
import '../theme/app_colors.dart';

class DuplicateLeadHelper {
  static String _normalizePhone(String raw) {
    final digits = raw.replaceAll(RegExp(r'\D'), '');
    if (digits.length > 10) {
      return digits.substring(digits.length - 10);
    }
    return digits;
  }

  static LeadModel? findMatchingLeadByPhone(
    Iterable<LeadModel> leads,
    String phone,
  ) {
    final target = _normalizePhone(phone);
    if (target.isEmpty) return null;
    for (final lead in leads) {
      if (_normalizePhone(lead.clientNumber) == target) {
        return lead;
      }
    }
    return null;
  }

  static Future<void> showDuplicateLeadDialog(
    BuildContext context, {
    required String phone,
    LeadModel? existingLead,
    String? serverMessage,
    required bool isAdmin,
  }) async {
    final primaryBlue = AppColors.getPrimaryBlue(context);
    final stageLabel = existingLead == null
        ? ''
        : (existingLead.stage.toLowerCase() == 'suspecting'
              ? 'Suspect'
              : existingLead.stage.toLowerCase() == 'prospecting'
              ? 'Prospect'
              : existingLead.stage);

    final String message = existingLead != null
        ? 'This mobile number ($phone) already exists for client "${existingLead.clientName}"'
              '${stageLabel.isNotEmpty ? ' (Stage: $stageLabel)' : ''}'
              '${isAdmin && existingLead.advisorName.isNotEmpty ? ' • Advisor: ${existingLead.advisorName}' : ''}.'
        : (serverMessage != null && serverMessage.trim().isNotEmpty
              ? serverMessage.trim()
              : 'This mobile number ($phone) already exists in the system.');

    await showDialog<void>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            const Icon(Icons.warning_amber_rounded, color: Colors.orange),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Mobile Number Already Exists',
                style: GoogleFonts.montserrat(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        content: Text(
          message,
          style: GoogleFonts.montserrat(fontSize: 13, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: const Text('Close'),
          ),
          if (existingLead != null)
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(backgroundColor: primaryBlue),
              onPressed: () {
                Navigator.pop(dialogCtx);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        LeadDetailsScreen(lead: existingLead, isAdmin: isAdmin),
                  ),
                );
              },
              icon: const Icon(
                Icons.person_search_outlined,
                color: Colors.white,
                size: 18,
              ),
              label: const Text(
                'View Client',
                style: TextStyle(color: Colors.white),
              ),
            ),
        ],
      ),
    );
  }
}
