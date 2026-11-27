import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:prarambh_infra/features/admin/presentation/widgets/share_profile_sheet.dart';
import 'package:provider/provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/full_screen_image_viewer.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../providers/advisor_profile_provider.dart';
import '../../data/models/advisor_profile_model.dart';
import 'package:prarambh_infra/core/utils/pip_helper.dart';
import 'advisor_edit_profile_screen.dart';

class AdvisorProfileScreen extends StatefulWidget {
  final bool isEmbedded;

  const AdvisorProfileScreen({super.key, this.isEmbedded = false});

  @override
  State<AdvisorProfileScreen> createState() => _AdvisorProfileScreenState();
}

class _AdvisorProfileScreenState extends State<AdvisorProfileScreen> {
  AdvisorProfileModel? leaderModel;
  bool _leaderFetched = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final advisorCode =
          context.read<AuthProvider>().currentUser?.advisorCode ?? '';
      if (advisorCode.isNotEmpty) {
        await context.read<AdvisorProfileProvider>().fetchProfileByCode(advisorCode);
        if (mounted) {
          final profile = context.read<AdvisorProfileProvider>().profile;
          final leaderId = profile?.leaderId ?? '';
          if (leaderId.isNotEmpty && leaderId != 'null') {
            await _fetchLeaderById(leaderId);
          } else {
            setState(() => _leaderFetched = true);
          }
        }
      }
    });
  }

  Future<void> _fetchLeaderById(String id) async {
    final model = await context.read<AdvisorProfileProvider>().fetchAdvisorById(id);
    if (mounted) {
      setState(() {
        leaderModel = model;
        _leaderFetched = true;
      });
    }
  }

  void _shareProfile(AdvisorProfileModel p) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => ShareProfileSheet(profile: p),
    );
  }

  @override
  Widget build(BuildContext context) {
    final primaryBlue = Theme.of(context).primaryColor;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final provider = context.watch<AdvisorProfileProvider>();

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: provider.isLoading || provider.profile == null || !_leaderFetched
          ? Center(child: CircularProgressIndicator(color: primaryBlue))
          : RefreshIndicator(
              onRefresh: () async {
                final code =
                    context.read<AuthProvider>().currentUser?.advisorCode ?? '';
                await provider.fetchProfileByCode(code);
              },
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  _buildProfileHeader(
                    context,
                    provider.profile!,
                    primaryBlue,
                    isDark,
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.all(20),
                    sliver: SliverList(
                      delegate: SliverChildListDelegate([
                        _buildExpandableSection(
                          context: context,
                          title: "Personal Information",
                          icon: Icons.person_outline,
                          primaryBlue: primaryBlue,
                          isDark: isDark,
                          isExpanded: true,
                          children: [
                            _buildInfoRow(
                              context,
                              "Date of Birth",
                              provider.profile!.dob,
                              Icons.calendar_month_outlined,
                              isDark,
                            ),
                            _buildInfoRow(
                              context,
                              "Gender",
                              provider.profile!.gender,
                              Icons.wc_outlined,
                              isDark,
                            ),
                            _buildInfoRow(
                              context,
                              "Advisor Type",
                              provider.profile!.advisorType,
                              Icons.badge_outlined,
                              isDark,
                            ),
                            _buildInfoRow(
                              context,
                              "Commission Slab",
                              PipHelper.formatPip(double.tryParse(provider.profile!.slab) ?? 0),
                              Icons.percent,
                              isDark,
                            ),
                            _buildInfoRow(
                              context,
                              "Father Name",
                              provider.profile!.fatherName,
                              Icons.family_restroom,
                              isDark,
                            ),
                            _buildInfoRow(
                              context,
                              "Occupation",
                              provider.profile!.occupation,
                              Icons.work_outline,
                              isDark,
                            ),
                            _buildInfoRow(
                              context,
                              "Marital Status",
                              provider.profile!.maritalStatus,
                              Icons.favorite_border,
                              isDark,
                            ),
                            _buildInfoRow(
                              context,
                              "Nationality",
                              provider.profile!.nationality,
                              Icons.flag_outlined,
                              isDark,
                              isLast: true,
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        _buildExpandableSection(
                          context: context,
                          title: "Professional Details",
                          icon: Icons.work_history_outlined,
                          primaryBlue: primaryBlue,
                          isDark: isDark,
                          children: [
                            _buildInfoRow(
                              context,
                              "Application No",
                              provider.profile!.applicationNumber,
                              Icons.assignment_outlined,
                              isDark,
                            ),
                            _buildInfoRow(
                              context,
                              "Primary Profession",
                              provider.profile!.primaryProfession,
                              Icons.work,
                              isDark,
                            ),
                            _buildInfoRow(
                              context,
                              "Qualification",
                              provider.profile!.qualification,
                              Icons.school_outlined,
                              isDark,
                            ),
                            _buildInfoRow(
                              context,
                              "Branch Code",
                              provider.profile!.branchCode,
                              Icons.account_tree_outlined,
                              isDark,
                            ),
                            _buildInfoRow(
                              context,
                              "Branch Location",
                              provider.profile!.branchLocation,
                              Icons.location_city_outlined,
                              isDark,
                            ),
                            _buildInfoRow(
                              context,
                              "Head Office",
                              provider.profile!.headOffice,
                              Icons.business_outlined,
                              isDark,
                              isLast: true,
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        _buildExpandableSection(
                          context: context,
                          title: "Leader Details",
                          icon: Icons.account_balance_outlined,
                          primaryBlue: primaryBlue,
                          isDark: isDark,
                          children: leaderModel == null
                              ? [
                                  Padding(
                                    padding: const EdgeInsets.symmetric(vertical: 12),
                                    child: Text(
                                      'No leader assigned',
                                      style: GoogleFonts.montserrat(
                                        color: Colors.grey,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ),
                                ]
                              : [
                                  _buildInfoRow(
                                    context,
                                    "Leader Name",
                                    leaderModel!.fullName,
                                    Icons.person,
                                    isDark,
                                  ),
                                  _buildInfoRow(
                                    context,
                                    "Designation",
                                    leaderModel!.designation,
                                    Icons.work,
                                    isDark,
                                  ),
                                  _buildInfoRow(
                                    context,
                                    "Leader Code",
                                    leaderModel!.advisorCode,
                                    Icons.code,
                                    isDark,
                                  ),
                                  _buildInfoRow(
                                    context,
                                    "Number",
                                    leaderModel!.phone,
                                    Icons.phone,
                                    isDark,
                                    isLast: true,
                                  ),
                                ],
                        ),
                        const SizedBox(height: 16),
                        _buildExpandableSection(
                          context: context,
                          title: "Contact Details",
                          icon: Icons.contact_mail_outlined,
                          primaryBlue: primaryBlue,
                          isDark: isDark,
                          children: [
                            _buildInfoRow(
                              context,
                              "Email",
                              provider.profile!.email,
                              Icons.email_outlined,
                              isDark,
                            ),
                            _buildInfoRow(
                              context,
                              "Phone",
                              "+91 ${provider.profile!.phone}",
                              Icons.phone_outlined,
                              isDark,
                            ),
                            _buildInfoRow(
                              context,
                              "City",
                              provider.profile!.city,
                              Icons.location_city_outlined,
                              isDark,
                            ),
                            _buildInfoRow(
                              context,
                              "State",
                              "${provider.profile!.state} - ${provider.profile!.pincode}",
                              Icons.map_outlined,
                              isDark,
                            ),
                            _buildInfoRow(
                              context,
                              "Address",
                              provider.profile!.address,
                              Icons.home_outlined,
                              isDark,
                              isLast: true,
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        _buildExpandableSection(
                          context: context,
                          title: "Identity & KYC",
                          icon: Icons.fingerprint,
                          primaryBlue: primaryBlue,
                          isDark: isDark,
                          children: [
                            _buildInfoRow(
                              context,
                              "Aadhaar No",
                              provider.profile!.aadhaar,
                              Icons.credit_card,
                              isDark,
                            ),
                            _buildInfoRow(
                              context,
                              "PAN Number",
                              provider.profile!.pan,
                              Icons.credit_card_outlined,
                              isDark,
                              isLast: true,
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        _buildExpandableSection(
                          context: context,
                          title: "Bank Details",
                          icon: Icons.account_balance_outlined,
                          primaryBlue: primaryBlue,
                          isDark: isDark,
                          children: [
                            _buildInfoRow(
                              context,
                              "Bank Name",
                              provider.profile!.bankName,
                              Icons.account_balance,
                              isDark,
                            ),
                            _buildInfoRow(
                              context,
                              "Account No",
                              provider.profile!.accNumber,
                              Icons.numbers,
                              isDark,
                            ),
                            _buildInfoRow(
                              context,
                              "IFSC Code",
                              provider.profile!.ifsc,
                              Icons.tag,
                              isDark,
                              isLast: true,
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        _buildExpandableSection(
                          context: context,
                          title: "Nominee Details",
                          icon: Icons.group_outlined,
                          primaryBlue: primaryBlue,
                          isDark: isDark,
                          children: [
                            _buildInfoRow(
                              context,
                              "Nominee Name",
                              provider.profile!.nomineeName,
                              Icons.person,
                              isDark,
                            ),
                            _buildInfoRow(
                              context,
                              "Relationship",
                              provider.profile!.relationship,
                              Icons.handshake_outlined,
                              isDark,
                            ),
                            _buildInfoRow(
                              context,
                              "Nominee Age",
                              provider.profile!.nomineePhone,
                              Icons.phone,
                              isDark,
                              isLast: true,
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        _buildExpandableSection(
                          context: context,
                          title: "Reference Person",
                          icon: Icons.person_search_outlined,
                          primaryBlue: primaryBlue,
                          isDark: isDark,
                          children: [
                            if (provider.profile!.referencePersons.isEmpty)
                              Padding(
                                padding: const EdgeInsets.symmetric(vertical: 12),
                                child: Text('No references provided', style: GoogleFonts.montserrat(color: Colors.grey, fontSize: 13)),
                              ),
                            for (int i = 0; i < provider.profile!.referencePersons.length; i++) ...[
                              if (i > 0) const Divider(height: 16),
                              Padding(
                                padding: const EdgeInsets.symmetric(vertical: 8),
                                child: Text('Reference ${i + 1}', style: GoogleFonts.montserrat(fontWeight: FontWeight.bold, fontSize: 13, color: Theme.of(context).textTheme.bodyLarge?.color)),
                              ),
                              _buildInfoRow(
                                context,
                                "Reference Name",
                                provider.profile!.referencePersons[i]['name'] ?? 'N/A',
                                Icons.person_outline,
                                isDark,
                              ),
                              _buildInfoRow(
                                context,
                                "Contact Number",
                                provider.profile!.referencePersons[i]['contact_number'] ?? 'N/A',
                                Icons.phone_outlined,
                                isDark,
                              ),
                              _buildInfoRow(
                                context,
                                "Address",
                                provider.profile!.referencePersons[i]['address'] ?? 'N/A',
                                Icons.home_outlined,
                                isDark,
                                isLast: i == provider.profile!.referencePersons.length - 1,
                              ),
                            ]
                          ],
                        ),
                        const SizedBox(height: 16),
                        _buildExpandableSection(
                          context: context,
                          title: "Key Documents",
                          icon: Icons.folder_shared_outlined,
                          primaryBlue: primaryBlue,
                          isDark: isDark,
                          children: [
                            _buildDocumentRow(context, "Aadhar Card (Front)", provider.profile!.addressCardFrontPhoto, primaryBlue),
                            _buildDocumentRow(context, "Aadhar Card (Back)", provider.profile!.addressCardBackPhoto, primaryBlue),
                            _buildDocumentRow(context, "PAN Card (Front)", provider.profile!.panCardPhoto, primaryBlue),
                            _buildDocumentRow(context, "Bank Passbook", provider.profile!.panCardBackPhoto, primaryBlue, isLast: true),
                          ],
                        ),
                        const SizedBox(height: 40), // Bottom Padding
                      ]),
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  // --- HEADER WIDGET ---
  Widget _buildProfileHeader(
    BuildContext context,
    AdvisorProfileModel profile,
    Color primaryBlue,
    bool isDark,
  ) {
    final cardColor = Theme.of(context).cardColor;
    final textColor = Theme.of(context).textTheme.bodyLarge?.color;
    final secondaryTextColor = Theme.of(context).textTheme.bodySmall?.color;
    final double topOffset = widget.isEmbedded ? 0.0 : MediaQuery.of(context).padding.top;

    return SliverToBoxAdapter(
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.topCenter,
        children: [
          // Background Gradient Curve
          Container(
            height: 180 + topOffset,
            width: double.infinity,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [primaryBlue, primaryBlue.withOpacity(0.8)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: const BorderRadius.only(
                bottomLeft: Radius.circular(40),
                bottomRight: Radius.circular(40),
              ),
            ),
          ),

          // Top Action Buttons (shown only when opened standalone; embedded tab uses Dashboard AppBar)
          if (!widget.isEmbedded) ...[
            Positioned(
              top: MediaQuery.of(context).padding.top + 8,
              left: 10,
              child: IconButton(
                icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white),
                onPressed: () => Navigator.pop(context),
                tooltip: 'Back',
              ),
            ),
            Positioned(
              top: MediaQuery.of(context).padding.top + 8,
              right: 10,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: const Icon(Icons.share_outlined, color: Colors.white),
                    onPressed: () => _shareProfile(profile),
                    tooltip: 'Share Profile',
                  ),
                  IconButton(
                    icon: const Icon(Icons.edit_note, color: Colors.white, size: 28),
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => AdvisorEditProfileScreen(profile: profile),
                      ),
                    ),
                    tooltip: 'Edit Profile',
                  ),
                ],
              ),
            ),
          ],

          // Overlapping Profile Card
          Container(
            margin: EdgeInsets.only(top: 80 + topOffset, left: 20, right: 20),
            padding: const EdgeInsets.fromLTRB(20, 60, 20, 20),
            decoration: BoxDecoration(
              color: cardColor,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.getBorderColor(context)),
              boxShadow: [
                BoxShadow(
                  color: isDark
                      ? Colors.black.withOpacity(0.3)
                      : Colors.black.withOpacity(0.08),
                  blurRadius: 15,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              children: [
                // Removed old edit button from here
                Text(
                  profile.fullName,
                  style: GoogleFonts.montserrat(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: textColor,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  profile.designation.toUpperCase(),
                  style: GoogleFonts.montserrat(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: primaryBlue,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: primaryBlue.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.badge_outlined,
                            size: 14,
                            color: primaryBlue,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            profile.advisorCode,
                            style: GoogleFonts.montserrat(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: primaryBlue,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.green.withOpacity(isDark ? 0.2 : 0.1),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.circle,
                            size: 10,
                            color: Colors.green,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            profile.status,
                            style: GoogleFonts.montserrat(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: isDark
                                  ? Colors.greenAccent
                                  : Colors.green[700],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  "Joined on ${profile.joinedDate}",
                  style: GoogleFonts.montserrat(
                    fontSize: 12,
                    color: secondaryTextColor,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),

          // Floating Avatar
          Positioned(
            top: 20 + topOffset,
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: Theme.of(context).scaffoldBackgroundColor,
                shape: BoxShape.circle,
              ),
              child: InkWell(
                onTap: () {
                  if (profile.profilePhoto.isNotEmpty) {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => FullScreenImageViewer(
                          imageUrl: profile.profilePhoto,
                          heroTag: 'profile_photo_header',
                        ),
                      ),
                    );
                  }
                },
                child: Hero(
                  tag: 'profile_photo_header',
                  child: CircleAvatar(
                    radius: 50,
                    backgroundColor: primaryBlue.withOpacity(0.1),
                    backgroundImage: profile.profilePhoto.isNotEmpty
                        ? NetworkImage(profile.profilePhoto)
                        : null,
                    child: profile.profilePhoto.isEmpty
                        ? Icon(Icons.person, size: 50, color: primaryBlue)
                        : null,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // --- EXPANDABLE SECTION WIDGET ---
  Widget _buildExpandableSection({
    required BuildContext context,
    required String title,
    required IconData icon,
    required Color primaryBlue,
    required bool isDark,
    required List<Widget> children,
    bool isExpanded = false,
  }) {
    final cardColor = Theme.of(context).cardColor;
    final textColor = Theme.of(context).textTheme.bodyLarge?.color;
    final secondaryTextColor = Theme.of(context).textTheme.bodySmall?.color;

    return Container(
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.getBorderColor(context)),
        boxShadow: [
          BoxShadow(
            color: isDark
                ? Colors.black.withOpacity(0.2)
                : Colors.black.withOpacity(0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          initiallyExpanded: isExpanded,
          iconColor: primaryBlue,
          collapsedIconColor: secondaryTextColor,
          leading: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: primaryBlue.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: primaryBlue, size: 20),
          ),
          title: Text(
            title,
            style: GoogleFonts.montserrat(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: textColor,
            ),
          ),
          childrenPadding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          children: children,
        ),
      ),
    );
  }

  // --- INFO ROW WIDGET ---
  Widget _buildInfoRow(
    BuildContext context,
    String label,
    String value,
    IconData icon,
    bool isDark, {
    bool isLast = false,
  }) {
    final textColor = Theme.of(context).textTheme.bodyLarge?.color;
    final secondaryTextColor = Theme.of(context).textTheme.bodySmall?.color;

    return InkWell(
      onLongPress: () {
        final p = context.read<AdvisorProfileProvider>().profile;
        if (p != null) _shareProfile(p);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          border: isLast
              ? null
              : Border(
                  bottom: BorderSide(color: AppColors.getBorderColor(context)),
                ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 18, color: secondaryTextColor),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: GoogleFonts.montserrat(
                      fontSize: 11,
                      color: secondaryTextColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    value.isNotEmpty ? value : 'Not Provided',
                    style: GoogleFonts.montserrat(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: textColor,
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

  // --- DOCUMENT ROW WIDGET ---
  Widget _buildDocumentRow(
    BuildContext context,
    String label,
    String url,
    Color primaryBlue, {
    bool isLast = false,
  }) {
    final textColor = Theme.of(context).textTheme.bodyLarge?.color;
    final secondaryTextColor = Theme.of(context).textTheme.bodySmall?.color;

    return InkWell(
      onTap: () {
        if (url.isNotEmpty) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => FullScreenImageViewer(
                imageUrl: url,
                heroTag: 'doc_$label',
              ),
            ),
          );
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          border: isLast
              ? null
              : Border(
                  bottom: BorderSide(color: AppColors.getBorderColor(context)),
                ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: GoogleFonts.montserrat(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: textColor,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  url.isNotEmpty ? "Tap to view" : "Not Provided",
                  style: GoogleFonts.montserrat(
                    fontSize: 11,
                    color: url.isNotEmpty ? primaryBlue : secondaryTextColor,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
            if (url.isNotEmpty)
              Hero(
                tag: 'doc_$label',
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    image: DecorationImage(
                      image: NetworkImage(url),
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
              )
            else
              Icon(Icons.image_not_supported_outlined, color: secondaryTextColor),
          ],
        ),
      ),
    );
  }
}
