import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:prarambh_infra/features/admin/presentation/providers/admin_project_provider.dart';
import 'package:prarambh_infra/features/admin/presentation/providers/installment_provider.dart';
import 'package:prarambh_infra/features/auth/presentation/providers/auth_provider.dart';
import 'package:prarambh_infra/features/admin/data/models/installment_model.dart';
import 'package:prarambh_infra/features/admin/data/models/unit_model.dart';
import 'package:prarambh_infra/features/admin/data/models/deal_model.dart';
import 'package:prarambh_infra/features/admin/presentation/screens/advisor_profile_screen.dart';
import 'package:prarambh_infra/core/utils/pip_helper.dart';

class InstallmentDetailsScreen extends StatefulWidget {
  final UpcomingInstallmentModel installment;

  const InstallmentDetailsScreen({super.key, required this.installment});

  @override
  State<InstallmentDetailsScreen> createState() =>
      _InstallmentDetailsScreenState();
}

class _InstallmentDetailsScreenState extends State<InstallmentDetailsScreen> {
  DealModel? _deal;
  UnitModel? _unit;
  bool _isLoadingUnit = false;

  @override
  void initState() {
    super.initState();
    _fetchDetailedInfo();
  }

  Future<void> _fetchDetailedInfo() async {
    setState(() => _isLoadingUnit = true);
    try {
      final installmentRepo = context.read<InstallmentProvider>().repository;
      final projectProvider = context.read<AdminProjectProvider>();

      if (projectProvider.projects.isEmpty) {
        projectProvider.fetchProjects();
      }

      // 1. Fetch Deal to get Unit ID and Direct Deal Details
      final dealResponse = await installmentRepo.apiClient.getSingleDeal(
        widget.installment.dealId.toString(),
      );
      if (dealResponse['status'] == true && dealResponse['data'] != null) {
        final deal = DealModel.fromJson(dealResponse['data']);
        if (mounted) {
          setState(() {
            _deal = deal;
          });
        }

        // 2. Fetch Unit Details if available
        if (deal.unitId != 0) {
          final unit = await projectProvider.getUnitDetails(
            deal.unitId.toString(),
          );
          if (mounted) {
            setState(() {
              _unit = unit;
            });
          }
        }
      }
    } catch (e) {
      debugPrint('Error fetching unit/deal details: $e');
    } finally {
      if (mounted) {
        setState(() => _isLoadingUnit = false);
      }
    }
  }

  String? _getProjectNameFromId(int? projectId) {
    if (projectId == null) return null;
    try {
      final projects = context.read<AdminProjectProvider>().projects;
      final match = projects.where((p) => p.id == projectId);
      if (match.isNotEmpty) {
        return match.first.projectName;
      }
    } catch (_) {}
    return null;
  }

  String _getOrdinal(int number) {
    if (number >= 11 && number <= 13) {
      return '${number}th';
    }
    switch (number % 10) {
      case 1:
        return '${number}st';
      case 2:
        return '${number}nd';
      case 3:
        return '${number}rd';
      default:
        return '${number}th';
    }
  }

  String _formatPhoneForWhatsApp(String phone) {
    var digits = phone.replaceAll(RegExp(r'\D'), '');
    if (digits.startsWith('91') && digits.length > 10) {
      return digits;
    }
    if (digits.length == 10) {
      return '91$digits';
    }
    if (digits.startsWith('0') && digits.length == 11) {
      return '91${digits.substring(1)}';
    }
    return digits;
  }

  Future<void> _sendWhatsAppReminder() async {
    final clientPhone = widget.installment.clientNumber.trim();
    if (clientPhone.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Client contact number is not available')),
      );
      return;
    }

    final cleanPhone = _formatPhoneForWhatsApp(clientPhone);
    final formattedAmount = PipHelper.formatPip(
      double.tryParse(widget.installment.installmentAmount) ?? 0,
    );

    DateTime? dueDate;
    try {
      dueDate = DateTime.parse(widget.installment.installmentDate);
    } catch (_) {}
    final formattedDueDate = dueDate != null
        ? DateFormat('dd MMM, yyyy').format(dueDate)
        : widget.installment.installmentDate;

    final resolvedProject =
        widget.installment.projectName ??
        _deal?.projectName ??
        _getProjectNameFromId(_unit?.projectId) ??
        'N/A';

    final resolvedUnitNo = _unit?.unitNumber.isNotEmpty == true
        ? _unit!.unitNumber
        : (_unit?.plotNumber.isNotEmpty == true
              ? _unit!.plotNumber
              : (_deal?.unitNumber ?? widget.installment.unitNumber ?? 'N/A'));

    final resolvedPropType = _unit?.propertyType ?? 'N/A';
    final installmentOrdinal = _getOrdinal(
      widget.installment.installmentIndex + 1,
    );

    final statusText =
        widget.installment.installmentStatus.toLowerCase() == 'paid'
        ? 'Paid'
        : (widget.installment.isOverdue ? 'Overdue' : 'Due / Upcoming');

    final message =
        """Hello *${widget.installment.clientName.trim()}*,

Warm greetings from *Prarambh Infra*!

This is a gentle reminder regarding your upcoming property installment payment:

📋 *INSTALLMENT DETAILS*
━━━━━━━━━━━━━━━━━━━━━━
👤 *Client Name:* ${widget.installment.clientName.trim()}
📞 *Client Number:* ${widget.installment.clientNumber.trim()}
🏢 *Project Name:* $resolvedProject
🏠 *Unit / Plot No:* $resolvedUnitNo
🏷️ *Property Type:* $resolvedPropType
📄 *Reference Ref:* #INV-${widget.installment.dealId}-${widget.installment.installmentIndex}
🔢 *Installment:* $installmentOrdinal Installment
💰 *Installment Amount:* $formattedAmount
📅 *Due Date:* $formattedDueDate
📌 *Status:* $statusText
━━━━━━━━━━━━━━━━━━━━━━

Kindly ensure the payment is processed on or before *$formattedDueDate* to avoid any delays.

If you have already made this payment, kindly ignore this reminder or reply with your payment receipt.

For any queries, please feel free to contact:
*${widget.installment.advisorName.trim()}*
Advisor Code: ${widget.installment.advisorCode.trim()}
*Prarambh Infra*""";

    final waUrl = Uri.parse(
      "https://wa.me/$cleanPhone?text=${Uri.encodeComponent(message)}",
    );

    try {
      if (await canLaunchUrl(waUrl)) {
        await launchUrl(waUrl, mode: LaunchMode.externalApplication);
      } else {
        final fallbackUrl = Uri.parse(
          "whatsapp://send?phone=$cleanPhone&text=${Uri.encodeComponent(message)}",
        );
        if (await canLaunchUrl(fallbackUrl)) {
          await launchUrl(fallbackUrl, mode: LaunchMode.externalApplication);
        } else if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Could not open WhatsApp on this device'),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error opening WhatsApp: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final primaryBlue = Theme.of(context).primaryColor;
    final isAdmin =
        context.read<AuthProvider>().currentUser?.role.toLowerCase() == 'admin';

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: primaryBlue,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Installment Details',
          style: GoogleFonts.montserrat(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            _buildPropertyInfoCard(context),
            const SizedBox(height: 16),
            _buildFinancialSummaryCard(context),
            const SizedBox(height: 16),
            _buildClientDetailsCard(context),
            const SizedBox(height: 16),
            _buildAdvisorCommissionCard(context),
            const SizedBox(height: 16),
            _buildAdvisorDetailsCard(context, isAdmin),
            const SizedBox(height: 32),
            _buildActionButtons(context, isAdmin),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildPropertyInfoCard(BuildContext context) {
    final primaryBlue = Theme.of(context).primaryColor;

    final projectName =
        widget.installment.projectName ??
        _deal?.projectName ??
        _getProjectNameFromId(_unit?.projectId) ??
        'N/A';

    final unitNumber = _unit?.unitNumber.isNotEmpty == true
        ? _unit!.unitNumber
        : (_unit?.plotNumber.isNotEmpty == true
              ? _unit!.plotNumber
              : (_deal?.unitNumber ?? widget.installment.unitNumber ?? 'N/A'));

    return _buildBaseCard(
      context,
      title: 'Property details',
      icon: Icons.business,
      child: _isLoadingUnit
          ? Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 20),
                child: CircularProgressIndicator(
                  color: primaryBlue,
                  strokeWidth: 2,
                ),
              ),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: _buildDetailRow(
                        'PROJECT NAME',
                        projectName,
                        isBoldValue: true,
                      ),
                    ),
                    if (_unit != null && _unit!.saleCategory.isNotEmpty) ...[
                      const SizedBox(width: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: primaryBlue.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          _unit!.saleCategory.toUpperCase(),
                          style: GoogleFonts.montserrat(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: primaryBlue,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: _buildDetailRow(
                        'UNIT / PLOT NO',
                        unitNumber,
                        isBoldValue: true,
                      ),
                    ),
                    Expanded(
                      child: _buildDetailRow(
                        'PROPERTY TYPE',
                        _unit?.propertyType ?? 'N/A',
                        isBoldValue: true,
                      ),
                    ),
                  ],
                ),
                const Divider(height: 32),
                Row(
                  children: [
                    Expanded(
                      child: _buildDetailRow(
                        'AREA (SQFT)',
                        _unit?.areaSqft.toString() ?? 'N/A',
                        isBoldValue: true,
                      ),
                    ),
                    Expanded(
                      child: _buildDetailRow(
                        'RATE / SQFT',
                        _unit != null ? '₹${_unit!.ratePerSqft}' : 'N/A',
                        isBoldValue: true,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: _buildDetailRow(
                        'FACING',
                        _unit?.facing ?? 'N/A',
                        isBoldValue: true,
                      ),
                    ),
                    Expanded(
                      child: _buildDetailRow(
                        'DIMENSIONS',
                        _unit?.plotDimensions ?? 'N/A',
                        isBoldValue: true,
                      ),
                    ),
                  ],
                ),
              ],
            ),
    );
  }

  Widget _buildFinancialSummaryCard(BuildContext context) {
    final primaryBlue = Theme.of(context).primaryColor;
    final installmentNumber = _getOrdinal(
      widget.installment.installmentIndex + 1,
    ).toUpperCase();
    final isPaid = widget.installment.installmentStatus.toLowerCase() == 'paid';
    final isOverdue = widget.installment.isOverdue;

    return _buildBaseCard(
      context,
      title: 'Financial Summary',
      icon: Icons.account_balance_wallet_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'INSTALLMENT AMOUNT - ($installmentNumber INSTALLMENT)',
            style: GoogleFonts.montserrat(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: Colors.grey.shade500,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            PipHelper.formatPip(
              double.tryParse(widget.installment.installmentAmount) ?? 0,
            ),
            style: GoogleFonts.montserrat(
              fontSize: 32,
              fontWeight: FontWeight.bold,
              color: primaryBlue,
            ),
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildDetailRow(
                'DUE DATE',
                DateFormat(
                  'MMM dd, yyyy',
                ).format(DateTime.parse(widget.installment.installmentDate)),
                isBoldValue: true,
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    'STATUS',
                    style: GoogleFonts.montserrat(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: Colors.grey.shade500,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(
                        isPaid
                            ? Icons.check_circle
                            : (isOverdue
                                  ? Icons.warning_amber_rounded
                                  : Icons.pending_actions),
                        size: 16,
                        color: isPaid
                            ? Colors.green
                            : (isOverdue ? Colors.red : Colors.orange),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        isPaid
                            ? 'Paid'
                            : (isOverdue
                                  ? 'Overdue'
                                  : widget.installment.installmentStatus),
                        style: GoogleFonts.montserrat(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: isPaid
                              ? Colors.green
                              : (isOverdue ? Colors.red : Colors.orange),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildClientDetailsCard(BuildContext context) {
    final primaryBlue = Theme.of(context).primaryColor;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final clientName = widget.installment.clientName.trim();
    final clientNumber = widget.installment.clientNumber.trim();

    return _buildBaseCard(
      context,
      title: 'Client Details',
      icon: Icons.person_outline,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: primaryBlue.withOpacity(0.1),
                child: Text(
                  clientName.isNotEmpty ? clientName[0].toUpperCase() : 'C',
                  style: GoogleFonts.montserrat(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: primaryBlue,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      clientName.isNotEmpty ? clientName : 'N/A',
                      style: GoogleFonts.montserrat(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).textTheme.bodyMedium?.color,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      clientNumber.isNotEmpty
                          ? clientNumber
                          : 'No contact provided',
                      style: GoogleFonts.montserrat(
                        fontSize: 13,
                        color: isDark ? Colors.white60 : Colors.grey.shade600,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              if (clientNumber.isNotEmpty) ...[
                _circularIconButton(
                  context,
                  Icons.phone_outlined,
                  Colors.green,
                  () => launchUrl(Uri.parse('tel:$clientNumber')),
                  tooltip: 'Call Client',
                ),
                const SizedBox(width: 8),
                _circularIconButton(
                  context,
                  Icons.chat,
                  const Color(0xFF25D366),
                  _sendWhatsAppReminder,
                  tooltip: 'WhatsApp Reminder',
                ),
              ],
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFF25D366).withOpacity(0.08),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: const Color(0xFF25D366).withOpacity(0.2),
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.notifications_active_outlined,
                  color: Color(0xFF25D366),
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Send WhatsApp installment reminder with full property and due details',
                    style: GoogleFonts.montserrat(
                      fontSize: 11,
                      color: isDark ? Colors.white70 : Colors.black87,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: _sendWhatsAppReminder,
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: Text(
                    'REMIND',
                    style: GoogleFonts.montserrat(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF25D366),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAdvisorCommissionCard(BuildContext context) {
    final primaryBlue = Theme.of(context).primaryColor;

    return _buildBaseCard(
      context,
      title: 'Advisor Commission',
      icon: Icons.percent,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: primaryBlue.withOpacity(0.05),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: primaryBlue.withOpacity(0.1)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'PAYOUT AMOUNT',
              style: GoogleFonts.montserrat(
                fontSize: 10,
                fontWeight: FontWeight.bold,
                color: Colors.grey.shade500,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              PipHelper.formatPip(
                (double.tryParse(widget.installment.installmentAmount) ?? 0) *
                    0.02,
              ),
              style: GoogleFonts.montserrat(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: primaryBlue,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAdvisorDetailsCard(BuildContext context, bool isAdmin) {
    final primaryBlue = Theme.of(context).primaryColor;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final card = _buildBaseCard(
      context,
      title: 'Advisor Details',
      icon: Icons.badge_outlined,
      child: Row(
        children: [
          CircleAvatar(
            radius: 25,
            backgroundColor: primaryBlue.withOpacity(0.1),
            child: Text(
              widget.installment.advisorName.isNotEmpty
                  ? widget.installment.advisorName[0].toUpperCase()
                  : 'A',
              style: GoogleFonts.montserrat(
                fontWeight: FontWeight.bold,
                color: primaryBlue,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.installment.advisorName,
                style: GoogleFonts.montserrat(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                'ID: ${widget.installment.advisorCode}',
                style: GoogleFonts.montserrat(
                  fontSize: 12,
                  color: isDark ? Colors.white60 : Colors.grey.shade600,
                ),
              ),
            ],
          ),
        ],
      ),
    );

    if (!isAdmin) return card;

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) =>
                AdvisorProfileScreen(advisorId: widget.installment.advisorCode),
          ),
        );
      },
      child: card,
    );
  }

  Widget _circularIconButton(
    BuildContext context,
    IconData icon,
    Color color,
    VoidCallback onTap, {
    String? tooltip,
  }) {
    Widget button = InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: color.withOpacity(0.12),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, size: 18, color: color),
      ),
    );

    if (tooltip != null) {
      return Tooltip(message: tooltip, child: button);
    }
    return button;
  }

  Widget _buildActionButtons(BuildContext context, bool isAdmin) {
    final provider = context.watch<InstallmentProvider>();
    final primaryBlue = Theme.of(context).primaryColor;

    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: _sendWhatsAppReminder,
            icon: const Icon(Icons.chat, color: Colors.white, size: 20),
            label: Text(
              'SEND WHATSAPP REMINDER',
              style: GoogleFonts.montserrat(
                fontWeight: FontWeight.bold,
                fontSize: 14,
                letterSpacing: 0.5,
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF25D366),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              elevation: 0,
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => provider.downloadInvoice(widget.installment),
                icon: Icon(
                  Icons.download_rounded,
                  color: primaryBlue,
                  size: 18,
                ),
                label: Text(
                  'DOWNLOAD RECEIPT',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.montserrat(
                    fontWeight: FontWeight.bold,
                    color: primaryBlue,
                    fontSize: 12,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: primaryBlue),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ),
            if (isAdmin && widget.installment.installmentStatus != 'Paid') ...[
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () async {
                    final success = await provider.markAsPaid(
                      widget.installment.dealId,
                      widget.installment.installmentIndex,
                    );
                    if (success && context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Marked as paid successfully!'),
                        ),
                      );
                      Navigator.pop(context);
                    }
                  },
                  icon: provider.isLoading
                      ? const SizedBox.shrink()
                      : const Icon(
                          Icons.check_circle_outline,
                          color: Colors.white,
                          size: 18,
                        ),
                  label: provider.isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : Text(
                          'MARK PAID',
                          style: GoogleFonts.montserrat(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryBlue,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    elevation: 0,
                  ),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }

  Widget _buildBaseCard(
    BuildContext context, {
    required String title,
    required IconData icon,
    required Widget child,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryBlue = Theme.of(context).primaryColor;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: primaryBlue.withOpacity(0.3)),
        boxShadow: [
          BoxShadow(
            color: isDark ? Colors.black26 : Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: GoogleFonts.montserrat(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).textTheme.bodyMedium?.color,
                ),
              ),
              Icon(icon, color: primaryBlue, size: 20),
            ],
          ),
          const Divider(height: 24),
          child,
        ],
      ),
    );
  }

  Widget _buildDetailRow(
    String label,
    String value, {
    bool isBoldValue = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.montserrat(
            fontSize: 10,
            fontWeight: FontWeight.bold,
            color: Colors.grey.shade500,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: GoogleFonts.montserrat(
            fontSize: 15,
            fontWeight: isBoldValue ? FontWeight.bold : FontWeight.w500,
          ),
        ),
      ],
    );
  }
}
