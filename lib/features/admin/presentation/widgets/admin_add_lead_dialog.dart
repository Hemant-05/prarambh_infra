import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/duplicate_lead_helper.dart';
import '../../../../core/utils/ui_helper.dart';
import '../providers/admin_lead_provider.dart';

class AdminAddLeadDialog extends StatefulWidget {
  const AdminAddLeadDialog({super.key});

  @override
  State<AdminAddLeadDialog> createState() => _AdminAddLeadDialogState();
}

class _AdminAddLeadDialogState extends State<AdminAddLeadDialog> {
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  bool _isSubmitting = false;

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_nameController.text.isEmpty || _phoneController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Name and Phone are required')),
      );
      return;
    }

    if (_phoneController.text.length != 10) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Mobile number must be exactly 10 digits')),
      );
      return;
    }

    final provider = context.read<AdminLeadProvider>();
    final phone = _phoneController.text.trim();
    final localMatch = DuplicateLeadHelper.findMatchingLeadByPhone([
      ...provider.leads,
      ...provider.unassignedLeads,
      ...provider.priorityLeads,
    ], phone);

    if (localMatch != null) {
      final rootNavigator = Navigator.of(context, rootNavigator: false);
      Navigator.pop(context);
      await DuplicateLeadHelper.showDuplicateLeadDialog(
        rootNavigator.context,
        phone: phone,
        existingLead: localMatch,
        isAdmin: true,
      );
      return;
    }

    setState(() => _isSubmitting = true);

    final data = {
      "client_name": _nameController.text.trim(),
      "client_number": phone,
      "source": "Generated", // Default source
      "stage": "suspecting", // Default stage
    };

    final success = await provider.addLead(data);

    if (mounted) {
      setState(() => _isSubmitting = false);
      if (success) {
        Navigator.pop(context, true); // Return true on success
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Lead added successfully!')),
        );
      } else {
        final errMsg = provider.errorMessage ?? 'Failed to add lead.';
        provider.clearError();
        if (errMsg.toLowerCase().contains('exist') ||
            errMsg.toLowerCase().contains('already') ||
            errMsg.toLowerCase().contains('duplicate')) {
          final rootContext = Navigator.of(context).context;
          Navigator.pop(context);
          await DuplicateLeadHelper.showDuplicateLeadDialog(
            rootContext,
            phone: phone,
            serverMessage: errMsg,
            isAdmin: true,
          );
        } else {
          UIHelper.showError(context, errMsg);
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryBlue = AppColors.getPrimaryBlue(context);

    return AlertDialog(
      backgroundColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Text(
        'Add New Lead',
        style: GoogleFonts.montserrat(
          fontWeight: FontWeight.bold,
          color: isDark ? Colors.white : Colors.black87,
        ),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _nameController,
            decoration: InputDecoration(
              labelText: 'Customer Name*',
              prefixIcon: const Icon(Icons.person_outline),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _phoneController,
            keyboardType: TextInputType.phone,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(10),
            ],
            decoration: InputDecoration(
              labelText: 'Mobile Number*',
              prefixIcon: const Icon(Icons.phone_outlined),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: primaryBlue,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          ),
          onPressed: _isSubmitting ? null : _submit,
          child: _isSubmitting
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                )
              : const Text('Add Lead', style: TextStyle(color: Colors.white)),
        ),
      ],
    );
  }
}
