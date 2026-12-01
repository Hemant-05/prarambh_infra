import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/excel_helper.dart';
import '../../../../core/widgets/back_button.dart';
import '../../../../core/utils/ui_helper.dart';
import '../providers/admin_recruitment_provider.dart';
import 'advisor_profile_screen.dart';

class AdminRecruitmentDashboardScreen extends StatefulWidget {
  const AdminRecruitmentDashboardScreen({super.key});

  @override
  State<AdminRecruitmentDashboardScreen> createState() =>
      _AdminRecruitmentDashboardScreenState();
}

class _AdminRecruitmentDashboardScreenState
    extends State<AdminRecruitmentDashboardScreen> {
  String selectedStatus = 'All';
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AdminRecruitmentProvider>().fetchDashboard();
    });
  }

  Future<void> _exportRecruitmentData() async {
    final provider = context.read<AdminRecruitmentProvider>();
    final records = await provider.fetchExportRecruitmentData();
    if (!mounted) return;

    if (records == null) {
      UIHelper.showError(
        context,
        provider.exportError ?? 'Failed to export recruitment data.',
      );
      return;
    }

    if (records.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No recruitment data available to export.'),
        ),
      );
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Generating Excel file...')),
    );

    final exported = await ExcelHelper.exportRecruitmentToExcel(records);
    if (!mounted) return;
    if (!exported) {
      UIHelper.showError(context, 'Failed to generate Excel file.');
    }
  }

  bool _matchesStatus(String rawStatus, String filter) {
    if (filter == 'All') return true;
    final s = rawStatus.trim().toLowerCase();
    final f = filter.trim().toLowerCase();
    if (f == 'terminated') {
      return s == 'suspended' || s == 'inactive' || s == 'terminated';
    }
    return s == f;
  }

  @override
  Widget build(BuildContext context) {
    final primaryBlue = Theme.of(context).primaryColor;
    final cardColor = Theme.of(context).cardColor;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = Theme.of(context).textTheme.titleLarge?.color;
    final secondaryTextColor = Theme.of(context).textTheme.bodySmall?.color;
    final provider = context.watch<AdminRecruitmentProvider>();

    Widget body;
    if (provider.isLoading) {
      body = const Center(child: CircularProgressIndicator());
    } else if (provider.hasError) {
      body = Center(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: UIHelper.buildInlineError(
            context: context,
            message: provider.errorMessage!,
            onRetry: () => provider.fetchDashboard(),
          ),
        ),
      );
    } else if (provider.dashboardData == null) {
      body = Center(
        child: Text(
          'No data available',
          style: GoogleFonts.montserrat(color: Colors.grey),
        ),
      );
    } else {
      final data = provider.dashboardData!;
      final filteredApplications = data.recentApplications
          .where((applicant) => _matchesStatus(applicant.status, selectedStatus))
          .toList();

      body = RefreshIndicator(
        onRefresh: () => provider.fetchDashboard(),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GridView.count(
                crossAxisCount: 2,
                crossAxisSpacing: 16,
                mainAxisSpacing: 16,
                shrinkWrap: true,
                childAspectRatio: 1.4,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  _buildStatCard(
                    'TOTAL',
                    data.totalRecruits.toString(),
                    'Advisors',
                    Icons.people_outline,
                    primaryBlue,
                    cardColor,
                    isDark,
                    filterValue: 'All',
                  ),
                  _buildStatCard(
                    'ACTIVE',
                    data.activeRecruits.toString(),
                    'Onboard',
                    Icons.check_circle_outline,
                    Colors.green,
                    cardColor,
                    isDark,
                    filterValue: 'Active',
                  ),
                  _buildStatCard(
                    'PENDING',
                    data.pendingApprovals.toString(),
                    'Verification',
                    Icons.pending_actions_outlined,
                    Colors.orange,
                    cardColor,
                    isDark,
                    filterValue: 'Pending',
                  ),
                  _buildStatCard(
                    'REVIEWING',
                    data.reviewing.toString(),
                    'In Process',
                    Icons.rate_review_outlined,
                    Colors.blue,
                    cardColor,
                    isDark,
                    filterValue: 'Reviewing',
                  ),
                  _buildStatCard(
                    'TERMINATED',
                    data.inactiveOrSuspended.toString(),
                    'Inactive',
                    Icons.block_outlined,
                    Colors.red,
                    cardColor,
                    isDark,
                    filterValue: 'Terminated',
                  ),
                ],
              ),
              const SizedBox(height: 30),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      'Applications (${filteredApplications.length})',
                      style: GoogleFonts.montserrat(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: textColor,
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: () => _showFilterSheet(context, primaryBlue),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: selectedStatus != 'All'
                            ? primaryBlue.withOpacity(0.1)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: selectedStatus != 'All'
                              ? primaryBlue
                              : primaryBlue.withOpacity(0.3),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.filter_list,
                            size: 16,
                            color: primaryBlue,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            selectedStatus,
                            style: GoogleFonts.montserrat(
                              fontSize: 12,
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
              const SizedBox(height: 16),
              if (filteredApplications.isEmpty)
                Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 40),
                    child: Text(
                      selectedStatus == 'All'
                          ? "No applications found"
                          : "No ${selectedStatus.toLowerCase()} advisors found",
                      style: GoogleFonts.montserrat(
                        color: secondaryTextColor,
                        fontSize: 14,
                      ),
                    ),
                  ),
                )
              else
                ...filteredApplications.map((applicant) {
                  final statusLower = applicant.status.trim().toLowerCase();
                  final bool isActive = statusLower == 'active';
                  final bool isReviewing = statusLower == 'reviewing';
                  final bool isTerminated = statusLower == 'suspended' ||
                      statusLower == 'inactive' ||
                      statusLower == 'terminated';
                  final Color statusColor = isActive
                      ? Colors.green
                      : isReviewing
                          ? Colors.blue
                          : isTerminated
                              ? Colors.red
                              : Colors.orange;
                  final String displayStatus = applicant.status.trim().isNotEmpty
                      ? applicant.status
                      : (isTerminated ? 'Suspended' : 'Pending');

                  return GestureDetector(
                    onTap: () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) =>
                              AdvisorProfileScreen(advisorId: applicant.id),
                        ),
                      );
                      if (context.mounted) {
                        context.read<AdminRecruitmentProvider>().fetchDashboard();
                      }
                    },
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: cardColor,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: AppColors.getBorderColor(context),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: isDark
                                ? Colors.black.withOpacity(0.2)
                                : Colors.black.withOpacity(0.02),
                            blurRadius: 5,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 22,
                            backgroundColor: primaryBlue.withOpacity(0.1),
                            child: Text(
                              applicant.initials,
                              style: GoogleFonts.montserrat(
                                fontWeight: FontWeight.bold,
                                color: primaryBlue,
                                fontSize: 14,
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  applicant.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.montserrat(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                    color: textColor,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  applicant.designation,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.montserrat(
                                    fontSize: 12,
                                    color: Theme.of(context)
                                        .textTheme
                                        .bodyMedium
                                        ?.color
                                        ?.withOpacity(0.7),
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                if (applicant.phone.isNotEmpty ||
                                    applicant.email.isNotEmpty ||
                                    applicant.advisorCode.isNotEmpty) ...[
                                  const SizedBox(height: 8),
                                  Row(
                                    children: [
                                      if (applicant.phone.isNotEmpty) ...[
                                        Icon(
                                          Icons.phone,
                                          size: 10,
                                          color: secondaryTextColor,
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          applicant.phone,
                                          style: GoogleFonts.montserrat(
                                            fontSize: 10,
                                            color: secondaryTextColor,
                                          ),
                                        ),
                                        if (applicant.email.isNotEmpty)
                                          const SizedBox(width: 12),
                                      ],
                                      if (applicant.email.isNotEmpty) ...[
                                        Icon(
                                          Icons.email,
                                          size: 10,
                                          color: secondaryTextColor,
                                        ),
                                        const SizedBox(width: 4),
                                        Expanded(
                                          child: Text(
                                            applicant.email,
                                            overflow: TextOverflow.ellipsis,
                                            style: GoogleFonts.montserrat(
                                              fontSize: 10,
                                              color: secondaryTextColor,
                                            ),
                                          ),
                                        ),
                                      ] else if (applicant.phone.isEmpty &&
                                          applicant.advisorCode.isNotEmpty) ...[
                                        Icon(
                                          Icons.badge_outlined,
                                          size: 10,
                                          color: secondaryTextColor,
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          applicant.advisorCode,
                                          style: GoogleFonts.montserrat(
                                            fontSize: 10,
                                            color: secondaryTextColor,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Column(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: statusColor.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  displayStatus,
                                  style: GoogleFonts.montserrat(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: statusColor,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                applicant.joinedDate,
                                style: GoogleFonts.montserrat(
                                  fontSize: 9,
                                  color: secondaryTextColor,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              const SizedBox(height: 80),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: isDark ? Theme.of(context).cardColor : primaryBlue,
        elevation: 0,
        leading: backButton(isDark: isDark),
        title: Text(
          provider.hasError ? 'Error' : 'Recruitment Portal',
          style: GoogleFonts.montserrat(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          provider.isExporting
              ? const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                  child: SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  ),
                )
              : IconButton(
                  icon: const Icon(Icons.download, color: Colors.white),
                  tooltip: 'Export Recruitment Data',
                  onPressed: _exportRecruitmentData,
                ),
        ],
      ),
      floatingActionButton: IconButton(
        onPressed: () async {
          await Navigator.pushNamed(context, '/advisor_registration');
          if (context.mounted) {
            context.read<AdminRecruitmentProvider>().fetchDashboard();
          }
        },
        icon: Container(
          height: 50,
          width: 50,
          decoration: BoxDecoration(
            color: primaryBlue,
            borderRadius: const BorderRadius.all(Radius.circular(18)),
            boxShadow: [
              BoxShadow(
                color: primaryBlue.withOpacity(0.3),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: const Icon(Icons.add, color: Colors.white, size: 28),
        ),
      ),
      body: body,
    );
  }

  Widget _buildStatCard(
    String title,
    String count,
    String subtitle,
    IconData icon,
    Color iconColor,
    Color cardColor,
    bool isDark, {
    required String filterValue,
  }) {
    final secondaryTextColor = Theme.of(context).textTheme.bodySmall?.color;
    final bool isSelected = selectedStatus == filterValue;

    return GestureDetector(
      onTap: () => setState(() => selectedStatus = filterValue),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected
                ? iconColor
                : AppColors.getBorderColor(context),
            width: isSelected ? 1.8 : 1.0,
          ),
          boxShadow: [
            BoxShadow(
              color: isDark
                  ? Colors.black.withOpacity(0.2)
                  : Colors.blue.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(
              children: [
                Icon(icon, size: 16, color: iconColor),
                const SizedBox(width: 6),
                Text(
                  title,
                  style: GoogleFonts.montserrat(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: secondaryTextColor,
                    letterSpacing: 0.5,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              count,
              style: GoogleFonts.montserrat(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Theme.of(context).textTheme.titleLarge?.color,
              ),
            ),
            Text(
              subtitle,
              style: GoogleFonts.montserrat(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: secondaryTextColor,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showFilterSheet(BuildContext context, Color primaryBlue) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Container(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Filter by Status',
                        style: GoogleFonts.montserrat(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).textTheme.titleLarge?.color,
                        ),
                      ),
                      TextButton(
                        onPressed: () {
                          setState(() => selectedStatus = 'All');
                          Navigator.pop(context);
                        },
                        child: Text(
                          'Reset',
                          style: GoogleFonts.montserrat(
                            color: primaryBlue,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      'All',
                      'Active',
                      'Pending',
                      'Reviewing',
                      'Terminated',
                      'Inactive',
                      'Suspended',
                    ].map((status) {
                          final isSelected = selectedStatus == status;
                          return GestureDetector(
                            onTap: () {
                              setSheetState(() => selectedStatus = status);
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                                vertical: 12,
                              ),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? primaryBlue
                                    : (Theme.of(context).brightness ==
                                            Brightness.dark
                                        ? Colors.grey[900]
                                        : Colors.grey[100]),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: isSelected
                                      ? primaryBlue
                                      : Colors.transparent,
                                ),
                              ),
                              child: Text(
                                status,
                                style: GoogleFonts.montserrat(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: isSelected
                                      ? Colors.white
                                      : (Theme.of(context).brightness ==
                                              Brightness.dark
                                          ? Colors.white70
                                          : Colors.black87),
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                  ),
                  const SizedBox(height: 32),
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton(
                      onPressed: () {
                        setState(() {}); // Trigger rebuild of screen
                        Navigator.pop(context);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primaryBlue,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        elevation: 0,
                      ),
                      child: Text(
                        'Apply Filters',
                        style: GoogleFonts.montserrat(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
