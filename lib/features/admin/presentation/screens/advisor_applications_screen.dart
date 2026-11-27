import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:prarambh_infra/core/widgets/back_button.dart';
import 'package:prarambh_infra/features/admin/data/models/advisor_application_model.dart';
import 'package:prarambh_infra/features/admin/presentation/screens/review_application_screen.dart';
import 'package:provider/provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/full_screen_image_viewer.dart';
import '../providers/admin_advisor_provider.dart';
import 'package:prarambh_infra/features/admin/data/models/enquiry_model.dart';
import 'package:prarambh_infra/features/admin/presentation/providers/admin_enquiry_provider.dart';
import 'package:prarambh_infra/features/recruitment/presentation/providers/advisor_registration_provider.dart';
import 'package:prarambh_infra/features/recruitment/presentation/screens/advisor_registration_screen.dart';

class AdvisorApplicationsScreen extends StatefulWidget {
  final int initialIndex;
  const AdvisorApplicationsScreen({super.key, this.initialIndex = 0});

  @override
  State<AdvisorApplicationsScreen> createState() =>
      _AdvisorApplicationsScreenState();
}

class _AdvisorApplicationsScreenState extends State<AdvisorApplicationsScreen> {
  String _searchQuery = '';
  DateTimeRange? _selectedDateRange;
  String _selectedWorkType = 'All'; // 'All', 'Full-time', 'Part-time'

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AdminAdvisorProvider>().fetchPendingAndReviewingAdvisors();
      context.read<AdminEnquiryProvider>().fetchCareerEnquiries();
    });
  }

  void _showFilterSheet(BuildContext context, Color primaryBlue) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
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
                        'Filter Applications',
                        style: GoogleFonts.montserrat(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      TextButton(
                        onPressed: () {
                          setState(() {
                            _selectedDateRange = null;
                            _selectedWorkType = 'All';
                          });
                          Navigator.pop(context);
                        },
                        child: Text(
                          'Reset',
                          style: TextStyle(color: primaryBlue),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Work Type',
                    style: GoogleFonts.montserrat(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Colors.grey[700],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: ['All', 'Full-time', 'Part-time'].map((type) {
                      final isSelected = _selectedWorkType == type;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(type),
                          selected: isSelected,
                          onSelected: (selected) {
                            if (selected) {
                              setSheetState(() => _selectedWorkType = type);
                              setState(() => _selectedWorkType = type);
                            }
                          },
                          selectedColor: primaryBlue.withOpacity(0.1),
                          labelStyle: GoogleFonts.montserrat(
                            color: isSelected ? primaryBlue : Colors.grey[700],
                            fontSize: 12,
                            fontWeight: isSelected
                                ? FontWeight.bold
                                : FontWeight.normal,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Date Range',
                    style: GoogleFonts.montserrat(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Colors.grey[700],
                    ),
                  ),
                  const SizedBox(height: 12),
                  InkWell(
                    onTap: () async {
                      final picked = await showDateRangePicker(
                        context: context,
                        firstDate: DateTime(2020),
                        lastDate: DateTime.now(),
                        initialDateRange: _selectedDateRange,
                      );
                      if (picked != null) {
                        setSheetState(() => _selectedDateRange = picked);
                        setState(() => _selectedDateRange = picked);
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey[300]!),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.calendar_today,
                            size: 18,
                            color: Colors.grey,
                          ),
                          const SizedBox(width: 12),
                          Text(
                            _selectedDateRange == null
                                ? 'Select Date Range'
                                : '${_selectedDateRange!.start.toString().split(' ')[0]} - ${_selectedDateRange!.end.toString().split(' ')[0]}',
                            style: GoogleFonts.montserrat(fontSize: 14),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(context),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primaryBlue,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        'Apply Filters',
                        style: GoogleFonts.montserrat(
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

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = AppColors.getCardColor(context);
    final primaryBlue = AppColors.getPrimaryBlue(context);
    final advisorProvider = context.watch<AdminAdvisorProvider>();
    final enquiryProvider = context.watch<AdminEnquiryProvider>();

    // Common filter logic for advisors
    List<AdvisorApplicationModel> filterAdvisors(
      List<AdvisorApplicationModel> advisors,
    ) {
      return advisors.where((advisor) {
        // Search Filter
        final matchesSearch =
            _searchQuery.isEmpty ||
            advisor.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
            advisor.displayId.toLowerCase().contains(
              _searchQuery.toLowerCase(),
            ) ||
            advisor.city.toLowerCase().contains(_searchQuery.toLowerCase());

        // Work Type Filter
        bool matchesType = true;
        if (_selectedWorkType != 'All') {
          final normalizedAdvisorType =
              advisor.advisorType.toLowerCase().replaceAll('-', ' ');
          final normalizedSelectedType =
              _selectedWorkType.toLowerCase().replaceAll('-', ' ');
          matchesType = normalizedAdvisorType == normalizedSelectedType;
        }

        // Date Filter
        bool matchesDate = true;
        if (_selectedDateRange != null) {
          try {
            final appliedDate = DateTime.parse(advisor.appliedDate);
            matchesDate =
                appliedDate.isAfter(
                  _selectedDateRange!.start.subtract(const Duration(days: 1)),
                ) &&
                appliedDate.isBefore(
                  _selectedDateRange!.end.add(const Duration(days: 1)),
                );
          } catch (e) {
            matchesDate = false;
          }
        }

        return matchesSearch && matchesType && matchesDate;
      }).toList();
    }

    final allAdvisors = advisorProvider.advisors;
    final allReviewingAdvisors = advisorProvider.reviewingAdvisors;
    final filteredAdvisors = filterAdvisors(allAdvisors);
    final filteredReviewingAdvisors = filterAdvisors(allReviewingAdvisors);

    final filteredEnquiries = enquiryProvider.careerEnquiries.where((enquiry) {
      // Status Filter: Hide enquiries that are already handled/approved
      if (enquiry.status.toLowerCase() != 'pending') return false;

      // Search Filter
      bool matchesSearch = true;
      if (_searchQuery.isNotEmpty) {
        final query = _searchQuery.toLowerCase();
        matchesSearch = enquiry.name.toLowerCase().contains(query) ||
            enquiry.email.toLowerCase().contains(query) ||
            enquiry.city.toLowerCase().contains(query);
      }

      // Date Range Filter
      bool matchesDate = true;
      if (_selectedDateRange != null) {
        try {
          final createdAt = DateTime.parse(enquiry.createdAt);
          matchesDate = createdAt.isAfter(
                _selectedDateRange!.start.subtract(const Duration(days: 1)),
              ) &&
              createdAt.isBefore(
                _selectedDateRange!.end.add(const Duration(days: 1)),
              );
        } catch (_) {
          matchesDate = false;
        }
      }

      return matchesSearch && matchesDate;
    }).toList();

    return DefaultTabController(
      length: 3,
      initialIndex: widget.initialIndex,
      child: Scaffold(
        backgroundColor: isDark ? const Color(0xFF121212) : const Color(0xFFF8F9FA),
        appBar: AppBar(
          backgroundColor: isDark ? Theme.of(context).cardColor : primaryBlue,
          elevation: 0,
          leading: backButton(isDark: !isDark),
          title: Text(
            'Advisor Application',
            style: GoogleFonts.montserrat(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 18,
            ),
          ),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 8.0),
              child: IconButton(
                icon: const Icon(Icons.refresh, color: Colors.white),
                onPressed: () {
                  context.read<AdminAdvisorProvider>().fetchPendingAndReviewingAdvisors();
                  context.read<AdminEnquiryProvider>().fetchCareerEnquiries();
                },
              ),
            ),
          ],
        ),
        body: Column(
          children: [

              // --- Search and Filter Row ---
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 10,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Container(
                        height: 50,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        decoration: BoxDecoration(
                          color: isDark ? Colors.grey[850] : Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: Colors.grey.withOpacity(0.2),
                          ),
                        ),
                        child: TextField(
                          onChanged: (value) =>
                              setState(() => _searchQuery = value),
                          decoration: InputDecoration(
                            icon: const Icon(
                              Icons.search,
                              color: Colors.grey,
                              size: 20,
                            ),
                            hintText: 'Search advisors...',
                            hintStyle: GoogleFonts.montserrat(
                              color: Colors.grey,
                              fontSize: 13,
                            ),
                            border: InputBorder.none,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    GestureDetector(
                      onTap: () => _showFilterSheet(context, primaryBlue),
                      child: Container(
                        height: 50,
                        width: 50,
                        decoration: BoxDecoration(
                          color:
                              (_selectedDateRange != null ||
                                  _selectedWorkType != 'All')
                              ? primaryBlue
                              : (isDark ? Colors.grey[850] : Colors.white),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: Colors.grey.withOpacity(0.2),
                          ),
                        ),
                        child: Icon(
                          Icons.tune,
                          color:
                              (_selectedDateRange != null ||
                                  _selectedWorkType != 'All')
                              ? Colors.white
                              : Colors.grey,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // --- Applied Filters Indicator ---
              if (_selectedDateRange != null || _selectedWorkType != 'All')
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 5,
                  ),
                  child: Row(
                    children: [
                      if (_selectedWorkType != 'All')
                        _filterChip(
                          _selectedWorkType,
                          () => setState(() => _selectedWorkType = 'All'),
                        ),
                      if (_selectedDateRange != null)
                        _filterChip(
                          '${_selectedDateRange!.start.toString().split(' ')[0]}...',
                          () => setState(() => _selectedDateRange = null),
                        ),
                    ],
                  ),
                ),

              const SizedBox(height: 10),

              // --- TabBar ---
              TabBar(
                indicatorColor: primaryBlue,
                labelColor: primaryBlue,
                unselectedLabelColor: Colors.grey,
                labelStyle: GoogleFonts.montserrat(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
                isScrollable: true,
                tabAlignment: TabAlignment.start,
                tabs: const [
                  Tab(text: 'PENDING APPROVAL'),
                  Tab(text: 'REVIEWING'),
                  Tab(text: 'CAREER INQUIREY'),
                ],
              ),

              Expanded(
                child: TabBarView(
                  children: [
                    _buildAdvisorList(
                      filteredAdvisors,
                      advisorProvider.isLoading,
                      cardColor,
                      isDark,
                    ),
                    _buildAdvisorList(
                      filteredReviewingAdvisors,
                      advisorProvider.isLoading,
                      cardColor,
                      isDark,
                    ),
                    _buildCareerEnquiryList(
                      filteredEnquiries,
                      enquiryProvider.isLoading,
                      cardColor,
                      isDark,
                      primaryBlue,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
    );
  }

  Widget _filterChip(String label, VoidCallback onClear) {
    return Container(
      margin: const EdgeInsets.only(right: 8),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.blue.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: GoogleFonts.montserrat(
              fontSize: 10,
              color: Colors.blue,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(width: 4),
          GestureDetector(
            onTap: onClear,
            child: const Icon(Icons.close, size: 12, color: Colors.blue),
          ),
        ],
      ),
    );
  }

  Widget _buildAdvisorList(
    List<AdvisorApplicationModel> advisors,
    bool isLoading,
    Color cardColor,
    bool isDark,
  ) {
    if (isLoading) return const Center(child: CircularProgressIndicator());
    if (advisors.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.person_search, size: 60, color: Colors.grey[300]),
            const SizedBox(height: 16),
            Text(
              'No applications found',
              style: GoogleFonts.montserrat(color: Colors.grey),
            ),
          ],
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
      physics: const BouncingScrollPhysics(),
      itemCount: advisors.length,
      itemBuilder: (context, index) =>
          _buildAdvisorCard(advisors[index], cardColor, isDark),
    );
  }

  Widget _buildCareerEnquiryList(
    List<AdminCareerEnquiryModel> enquiries,
    bool isLoading,
    Color cardColor,
    bool isDark,
    Color primaryBlue,
  ) {
    if (isLoading) return const Center(child: CircularProgressIndicator());
    if (enquiries.isEmpty) {
      return Center(
        child: Text(
          'No web/app enquiries found',
          style: GoogleFonts.montserrat(color: Colors.grey),
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
      physics: const BouncingScrollPhysics(),
      itemCount: enquiries.length,
      itemBuilder: (context, index) =>
          _buildCareerInquiryCard(enquiries[index], isDark, primaryBlue),
    );
  }

  Widget _buildCareerInquiryCard(
    AdminCareerEnquiryModel enquiry,
    bool isDark,
    Color primaryBlue,
  ) {
    return _ExpandableCareerInquiryCard(
      enquiry: enquiry,
      isDark: isDark,
      primaryBlue: primaryBlue,
    );
  }

  Widget _buildAdvisorCard(
    AdvisorApplicationModel app,
    Color cardColor,
    bool isDark,
  ) {
    Color statusColor;
    Color statusBgColor;
    if (app.status == 'Pending') {
      statusColor = const Color(0xFFE65100);
      statusBgColor = const Color(0xFFFFF3E0);
    } else if (app.status == 'Docs Review') {
      statusColor = const Color(0xFFC62828);
      statusBgColor = const Color(0xFFFFEBEE);
    } else {
      statusColor = Colors.grey[700]!;
      statusBgColor = Colors.grey[200]!;
    }

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ReviewApplicationScreen(advisor: app),
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(12),
          border: Border(left: BorderSide(color: statusColor, width: 4)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.03),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Builder(
                builder: (context) {
                  final profileDoc = app.documents.where((d) => d.id == 'profile_photo').toList();
                  final profileUrl = profileDoc.isNotEmpty ? profileDoc.first.url : null;
                  
                  return InkWell(
                    onTap: () {
                      if (profileUrl != null) {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => FullScreenImageViewer(
                              imageUrl: profileUrl,
                              heroTag: 'admin_app_photo_${app.id}',
                            ),
                          ),
                        );
                      }
                    },
                    child: Hero(
                      tag: 'admin_app_photo_${app.id}',
                      child: CircleAvatar(
                        radius: 24,
                        backgroundColor: Colors.blue[100],
                        backgroundImage: profileUrl != null ? NetworkImage(profileUrl) : null,
                        child: profileUrl == null
                            ? Text(
                                app.name.isNotEmpty && app.name.length >= 2
                                    ? app.name.substring(0, 2).toUpperCase()
                                    : 'U',
                                style: GoogleFonts.montserrat(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.blue[900],
                                ),
                              )
                            : null,
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            app.name,
                            style: GoogleFonts.montserrat(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: isDark ? Colors.white : Colors.black,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: statusBgColor,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            app.status,
                            style: GoogleFonts.montserrat(
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                              color: statusColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.calendar_today_outlined,
                              size: 11,
                              color: Colors.grey[500],
                            ),
                            const SizedBox(width: 4),
                            Text(
                              app.appliedDate,
                              style: GoogleFonts.montserrat(
                                fontSize: 11,
                                color: Colors.grey[500],
                              ),
                            ),
                          ],
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.grey[100],
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            app.advisorType,
                            style: GoogleFonts.montserrat(
                              fontSize: 9,
                              color: Colors.grey[700],
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(Icons.chevron_right, color: Colors.grey, size: 20),
            ],
          ),
        ),
     ),
  );
  }
}

class _ExpandableCareerInquiryCard extends StatefulWidget {
  final AdminCareerEnquiryModel enquiry;
  final bool isDark;
  final Color primaryBlue;

  const _ExpandableCareerInquiryCard({
    required this.enquiry,
    required this.isDark,
    required this.primaryBlue,
  });

  @override
  State<_ExpandableCareerInquiryCard> createState() =>
      _ExpandableCareerInquiryCardState();
}

class _ExpandableCareerInquiryCardState
    extends State<_ExpandableCareerInquiryCard> {
  bool _isExpanded = false;

  void _launchDialer(String phone) async {
    final Uri url = Uri.parse("tel:$phone");
    if (await canLaunchUrl(url)) {
      await launchUrl(url);
    }
  }

  void _showDeleteConfirmation(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.red.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.warning_amber_rounded,
                  color: Colors.red, size: 32),
            ),
            const SizedBox(height: 16),
            Text(
              'Remove Enquiry?',
              style: GoogleFonts.montserrat(
                fontWeight: FontWeight.bold,
                fontSize: 18,
              ),
            ),
          ],
        ),
        content: Text(
          'Are you sure you want to remove this enquiry? This action cannot be undone.',
          textAlign: TextAlign.center,
          style: GoogleFonts.montserrat(
            fontSize: 14,
            color: Colors.grey[600],
          ),
        ),
        actions: [
          Row(
            children: [
              Expanded(
                child: TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(
                    'Cancel',
                    style: GoogleFonts.montserrat(
                      fontWeight: FontWeight.w600,
                      color: Colors.grey,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(context);
                    context
                        .read<AdminEnquiryProvider>()
                        .deleteCareerEnquiry(widget.enquiry.id.toString());
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Enquiry removed successfully')),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text(
                    'Remove',
                    style: GoogleFonts.montserrat(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: widget.isDark ? Colors.grey[900] : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: widget.primaryBlue.withOpacity(0.1)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header - Always Visible
          InkWell(
            onTap: () => setState(() => _isExpanded = !_isExpanded),
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 18,
                    backgroundColor: widget.primaryBlue.withOpacity(0.1),
                    child: Icon(
                      Icons.language,
                      color: widget.primaryBlue,
                      size: 16,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.enquiry.name,
                          style: GoogleFonts.montserrat(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            color: widget.isDark
                                ? Colors.white
                                : Colors.black87,
                          ),
                        ),
                        Text(
                          widget.enquiry.createdAt,
                          style: GoogleFonts.montserrat(
                            fontSize: 10,
                            color: Colors.grey,
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Dialer Icon
                  IconButton(
                    icon: Icon(
                      Icons.phone_forwarded,
                      color: widget.primaryBlue,
                      size: 20,
                    ),
                    onPressed: () => _launchDialer(widget.enquiry.phone),
                    tooltip: 'Call Candidate',
                  ),
                  Icon(
                    _isExpanded
                        ? Icons.keyboard_arrow_up
                        : Icons.keyboard_arrow_down,
                    color: Colors.grey,
                  ),
                ],
              ),
            ),
          ),

          // Expanded Content
          if (_isExpanded)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Divider(height: 1),
                  const SizedBox(height: 12),
                  _buildDetailRow(Icons.alternate_email, widget.enquiry.email),
                  const SizedBox(height: 4),
                  _buildDetailRow(Icons.phone_iphone, widget.enquiry.phone),
                  const SizedBox(height: 12),
                  Text(
                    'MESSAGE:',
                    style: GoogleFonts.montserrat(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: Colors.grey,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    widget.enquiry.description,
                    style: GoogleFonts.montserrat(
                      fontSize: 13,
                      color: widget.isDark ? Colors.white70 : Colors.black54,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _showDeleteConfirmation(context),
                          icon: const Icon(Icons.delete_outline, size: 18),
                          label: const Text('Remove'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.red,
                            side: const BorderSide(color: Colors.red),
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            textStyle: GoogleFonts.montserrat(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () {
                            context
                                .read<AdvisorRegistrationProvider>()
                                .preFillFromEnquiry(
                                  name: widget.enquiry.name,
                                  email: widget.enquiry.email,
                                  phone: widget.enquiry.phone,
                                  city: widget.enquiry.city,
                                );
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) =>
                                    const AdvisorRegistrationScreen(),
                              ),
                            );
                          },
                          icon: const Icon(
                            Icons.person_add_alt_1_outlined,
                            size: 18,
                            color: Colors.white,
                          ),
                          label: const Text('Fill Form'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: widget.primaryBlue,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            textStyle: GoogleFonts.montserrat(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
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
    );
  }

  Widget _buildDetailRow(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 14, color: Colors.grey[600]),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: GoogleFonts.montserrat(
              fontSize: 12,
              color: Colors.grey[700],
            ),
          ),
        ),
      ],
    );
  }
}
