import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:prarambh_infra/features/admin/presentation/providers/installment_provider.dart';
import 'package:prarambh_infra/features/auth/presentation/providers/auth_provider.dart';
import 'package:prarambh_infra/features/admin/data/models/installment_model.dart';
import 'package:prarambh_infra/features/advisor/presentation/screens/installment_details_screen.dart';
import 'package:prarambh_infra/core/utils/pip_helper.dart';

class UpcomingInstallmentsScreen extends StatefulWidget {
  const UpcomingInstallmentsScreen({super.key});

  @override
  State<UpcomingInstallmentsScreen> createState() => _UpcomingInstallmentsScreenState();
}

class _UpcomingInstallmentsScreenState extends State<UpcomingInstallmentsScreen> {
  DateTime? _selectedSingleDate;
  DateTimeRange? _selectedDateRange;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadInstallments();
    });
  }

  void _loadInstallments() {
    final advisorCode = context.read<AuthProvider>().currentUser?.advisorCode;
    context.read<InstallmentProvider>().fetchUpcomingInstallments(advisorCode: advisorCode);
  }

  DateTime? _tryParseDate(String dateStr) {
    try {
      return DateTime.parse(dateStr);
    } catch (_) {
      try {
        return DateFormat('yyyy-MM-dd').parse(dateStr);
      } catch (_) {
        try {
          return DateFormat('dd/MM/yyyy').parse(dateStr);
        } catch (_) {
          return null;
        }
      }
    }
  }

  List<UpcomingInstallmentModel> _getFilteredInstallments(List<UpcomingInstallmentModel> all) {
    if (_selectedSingleDate == null && _selectedDateRange == null) {
      return all;
    }
    return all.where((item) {
      final dueDate = _tryParseDate(item.installmentDate);
      if (dueDate == null) return false;

      final dueDay = DateTime(dueDate.year, dueDate.month, dueDate.day);

      if (_selectedSingleDate != null) {
        final singleDay = DateTime(
          _selectedSingleDate!.year,
          _selectedSingleDate!.month,
          _selectedSingleDate!.day,
        );
        return dueDay.isAtSameMomentAs(singleDay);
      }

      if (_selectedDateRange != null) {
        final startDay = DateTime(
          _selectedDateRange!.start.year,
          _selectedDateRange!.start.month,
          _selectedDateRange!.start.day,
        );
        final endDay = DateTime(
          _selectedDateRange!.end.year,
          _selectedDateRange!.end.month,
          _selectedDateRange!.end.day,
        );
        return (dueDay.isAtSameMomentAs(startDay) || dueDay.isAfter(startDay)) &&
            (dueDay.isAtSameMomentAs(endDay) || dueDay.isBefore(endDay));
      }

      return true;
    }).toList();
  }

  void _clearDateFilter() {
    setState(() {
      _selectedSingleDate = null;
      _selectedDateRange = null;
    });
  }

  Future<void> _pickSingleDate() async {
    final initialDate = _selectedSingleDate ?? DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
      helpText: 'SELECT INSTALLMENT DUE DATE',
      confirmText: 'APPLY',
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(context).colorScheme.copyWith(
                  primary: Theme.of(context).primaryColor,
                  onPrimary: Colors.white,
                ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        _selectedSingleDate = picked;
        _selectedDateRange = null;
      });
    }
  }

  Future<void> _pickDateRange() async {
    final picked = await showDateRangePicker(
      context: context,
      initialDateRange: _selectedDateRange ??
          (_selectedSingleDate != null
              ? DateTimeRange(start: _selectedSingleDate!, end: _selectedSingleDate!)
              : null),
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
      helpText: 'SELECT DUE DATE RANGE',
      confirmText: 'APPLY',
      saveText: 'APPLY',
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(context).colorScheme.copyWith(
                  primary: Theme.of(context).primaryColor,
                  onPrimary: Colors.white,
                ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        _selectedDateRange = picked;
        _selectedSingleDate = null;
      });
    }
  }

  void _showDateFilterOptions() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hasFilter = _selectedSingleDate != null || _selectedDateRange != null;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) {
        return Container(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 30),
          decoration: BoxDecoration(
            color: Theme.of(context).scaffoldBackgroundColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 20),
                  decoration: BoxDecoration(
                    color: Colors.grey.withOpacity(0.3),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Filter by Date',
                    style: GoogleFonts.montserrat(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).textTheme.bodyLarge?.color,
                    ),
                  ),
                  if (hasFilter)
                    TextButton.icon(
                      onPressed: () {
                        Navigator.pop(context);
                        _clearDateFilter();
                      },
                      icon: const Icon(Icons.refresh, size: 16, color: Colors.red),
                      label: Text(
                        'Clear Filter',
                        style: GoogleFonts.montserrat(
                          color: Colors.red,
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Choose a single date or date range to view upcoming installments.',
                style: GoogleFonts.montserrat(
                  fontSize: 12,
                  color: isDark ? Colors.white60 : Colors.grey.shade600,
                ),
              ),
              const SizedBox(height: 18),
              _buildFilterOptionCard(
                context: context,
                icon: Icons.calendar_today,
                title: 'Particular Date',
                subtitle: _selectedSingleDate != null
                    ? 'Selected: ${DateFormat('dd MMM, yyyy').format(_selectedSingleDate!)}'
                    : 'Pick a specific installment due date',
                isSelected: _selectedSingleDate != null,
                onTap: () {
                  Navigator.pop(context);
                  _pickSingleDate();
                },
              ),
              const SizedBox(height: 12),
              _buildFilterOptionCard(
                context: context,
                icon: Icons.date_range,
                title: 'Date Range',
                subtitle: _selectedDateRange != null
                    ? 'Selected: ${DateFormat('dd MMM').format(_selectedDateRange!.start)} - ${DateFormat('dd MMM, yyyy').format(_selectedDateRange!.end)}'
                    : 'Pick a date range between two dates',
                isSelected: _selectedDateRange != null,
                onTap: () {
                  Navigator.pop(context);
                  _pickDateRange();
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildFilterOptionCard({
    required BuildContext context,
    required IconData icon,
    required String title,
    required String subtitle,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryBlue = Theme.of(context).primaryColor;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected
              ? primaryBlue.withOpacity(isDark ? 0.25 : 0.08)
              : Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? primaryBlue : Colors.grey.withOpacity(0.2),
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: isSelected ? primaryBlue : primaryBlue.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                icon,
                color: isSelected ? Colors.white : primaryBlue,
                size: 20,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.montserrat(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: isSelected ? primaryBlue : Theme.of(context).textTheme.bodyLarge?.color,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: GoogleFonts.montserrat(
                      fontSize: 12,
                      color: isDark ? Colors.white60 : Colors.grey.shade600,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right,
              color: isSelected ? primaryBlue : Colors.grey,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<InstallmentProvider>();
    final primaryBlue = Theme.of(context).primaryColor;
    final filteredInstallments = _getFilteredInstallments(provider.upcomingInstallments);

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
          'Upcoming Installment',
          style: GoogleFonts.montserrat(
            fontWeight: FontWeight.bold,
            fontSize: 18,
            color: Colors.white,
          ),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          _loadInstallments();
        },
        color: primaryBlue,
        child: Column(
          children: [
            _buildHeader(context, provider, filteredInstallments),
            Expanded(
              child: provider.isLoading
                  ? Center(child: CircularProgressIndicator(color: primaryBlue))
                  : provider.error != null
                      ? Center(child: Text(provider.error!, style: GoogleFonts.montserrat(color: Colors.red)))
                      : provider.upcomingInstallments.isEmpty
                          ? _buildEmptyState(context)
                          : filteredInstallments.isEmpty
                              ? _buildFilteredEmptyState(context)
                              : _buildInstallmentList(context, filteredInstallments),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, InstallmentProvider provider, List<UpcomingInstallmentModel> filteredList) {
    final primaryBlue = Theme.of(context).primaryColor;
    // amountFormatter replaced with PipHelper
    final isFilterActive = _selectedSingleDate != null || _selectedDateRange != null;

    double totalAmount = 0;
    String nextDue = "N/A";

    if (filteredList.isNotEmpty) {
      totalAmount = filteredList.fold(0, (sum, item) => sum + (double.tryParse(item.installmentAmount) ?? 0));
      final firstDate = _tryParseDate(filteredList.first.installmentDate);
      if (firstDate != null) {
        nextDue = DateFormat('MMM dd').format(firstDate);
      }
    } else if (!isFilterActive && provider.upcomingInstallments.isNotEmpty) {
      totalAmount = provider.upcomingInstallments.fold(0, (sum, item) => sum + (double.tryParse(item.installmentAmount) ?? 0));
      final firstDate = _tryParseDate(provider.upcomingInstallments.first.installmentDate);
      if (firstDate != null) {
        nextDue = DateFormat('MMM dd').format(firstDate);
      }
    }

    String dateLabel = 'Next due: $nextDue';
    if (_selectedSingleDate != null) {
      dateLabel = DateFormat('dd MMM, yyyy').format(_selectedSingleDate!);
    } else if (_selectedDateRange != null) {
      dateLabel = '${DateFormat('dd MMM').format(_selectedDateRange!.start)} - ${DateFormat('dd MMM').format(_selectedDateRange!.end)}';
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 26),
      decoration: BoxDecoration(
        color: primaryBlue,
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(30),
          bottomRight: Radius.circular(30),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: _buildCalendarChip(context, isFilterActive, dateLabel),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildTotalChip(context, 'Total: ${PipHelper.formatPip(totalAmount)}'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCalendarChip(BuildContext context, bool isFilterActive, String label) {
    return InkWell(
      onTap: _showDateFilterOptions,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: isFilterActive
              ? Colors.white.withOpacity(0.28)
              : Colors.white.withOpacity(0.15),
          borderRadius: BorderRadius.circular(8),
          border: isFilterActive
              ? Border.all(color: Colors.white.withOpacity(0.6), width: 1.2)
              : null,
        ),
        child: Row(
          children: [
            Icon(
              isFilterActive ? Icons.calendar_month : Icons.calendar_today,
              color: Colors.white,
              size: 16,
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                label,
                style: GoogleFonts.montserrat(
                  fontSize: 11,
                  color: Colors.white,
                  fontWeight: isFilterActive ? FontWeight.w600 : FontWeight.w500,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (isFilterActive)
              GestureDetector(
                onTap: _clearDateFilter,
                child: const Padding(
                  padding: EdgeInsets.only(left: 4),
                  child: Icon(Icons.close, color: Colors.white, size: 16),
                ),
              )
            else
              const Icon(Icons.arrow_drop_down, color: Colors.white70, size: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildTotalChip(BuildContext context, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.15),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          const Icon(Icons.account_balance_wallet, color: Colors.white, size: 16),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              label,
              style: GoogleFonts.montserrat(
                fontSize: 11,
                color: Colors.white,
                fontWeight: FontWeight.w500,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilteredEmptyState(BuildContext context) {
    final primaryBlue = Theme.of(context).primaryColor;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.event_busy, size: 70, color: Colors.grey.shade400),
            const SizedBox(height: 16),
            Text(
              'No installments found',
              style: GoogleFonts.montserrat(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.grey.shade600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'No upcoming installments match the selected date or date range.',
              textAlign: TextAlign.center,
              style: GoogleFonts.montserrat(
                color: Colors.grey.shade500,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: _clearDateFilter,
              icon: const Icon(Icons.clear, size: 16, color: Colors.white),
              label: Text(
                'Clear Filter',
                style: GoogleFonts.montserrat(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryBlue,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInstallmentList(BuildContext context, List<UpcomingInstallmentModel> installments) {
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
      itemCount: installments.length,
      itemBuilder: (context, index) {
        return _buildInstallmentCard(context, installments[index]);
      },
    );
  }

  Widget _buildInstallmentCard(BuildContext context, UpcomingInstallmentModel installment) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryBlue = Theme.of(context).primaryColor;
    // amountFormatter replaced with PipHelper
    
    final dueDate = DateTime.parse(installment.installmentDate);
    final daysRemaining = dueDate.difference(DateTime.now()).inDays;
    final isOverdue = installment.isOverdue;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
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
              Row(
                children: [
                  Icon(
                    isOverdue ? Icons.warning_amber_rounded : Icons.info_outline,
                    color: isOverdue ? Colors.orange : primaryBlue,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    isOverdue ? 'Overdue' : 'Due in $daysRemaining days',
                    style: GoogleFonts.montserrat(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: isOverdue ? Colors.orange : (isDark ? Colors.white70 : Colors.black54),
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: primaryBlue.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  DateFormat('MMM dd, yyyy').format(dueDate),
                  style: GoogleFonts.montserrat(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: primaryBlue,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            installment.projectName ?? 'Unit: ${installment.unitNumber ?? "N/A"}',
            style: GoogleFonts.montserrat(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Theme.of(context).textTheme.bodyMedium?.color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Ref: #INV-${installment.dealId}-${installment.installmentIndex}',
            style: GoogleFonts.montserrat(
              fontSize: 12,
              color: isDark ? Colors.white60 : Colors.grey.shade600,
            ),
          ),
          const Divider(height: 32),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'INSTALLMENT AMOUNT',
                    style: GoogleFonts.montserrat(
                      fontSize: 10,
                      letterSpacing: 0.5,
                      fontWeight: FontWeight.bold,
                      color: isDark ? Colors.white38 : Colors.grey.shade500,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    PipHelper.formatPip(double.tryParse(installment.installmentAmount) ?? 0),
                    style: GoogleFonts.montserrat(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: primaryBlue,
                    ),
                  ),
                ],
              ),
              OutlinedButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => InstallmentDetailsScreen(installment: installment),
                    ),
                  );
                },
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: primaryBlue),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                ),
                child: Text(
                  'View Details',
                  style: GoogleFonts.montserrat(
                    color: primaryBlue,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.event_available, size: 80, color: Colors.grey.shade300),
          const SizedBox(height: 16),
          Text(
            'No upcoming installments',
            style: GoogleFonts.montserrat(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.grey.shade500,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'You are all caught up!',
            style: GoogleFonts.montserrat(
              color: Colors.grey.shade400,
            ),
          ),
        ],
      ),
    );
  }
}
