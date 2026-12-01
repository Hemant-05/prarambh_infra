import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/ui_helper.dart';
import '../../../../core/widgets/back_button.dart';
import '../../../../core/widgets/profile_image.dart';
import '../../../../injection_container.dart' as di;
import '../../data/models/admin_achievement_model.dart';
import '../../data/repositories/admin_team_repository.dart';
import '../providers/admin_achievement_provider.dart';
import 'advisor_profile_screen.dart';

class AdminAchievementsScreen extends StatefulWidget {
  const AdminAchievementsScreen({super.key});

  @override
  State<AdminAchievementsScreen> createState() =>
      _AdminAchievementsScreenState();
}

class _AdminAchievementsScreenState extends State<AdminAchievementsScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AdminAchievementProvider>().fetchAllAchievements();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<AdminAchievementModel> _filterAchievements(
    List<AdminAchievementModel> items,
  ) {
    final q = _searchQuery.trim().toLowerCase();
    if (q.isEmpty) return items;
    return items.where((a) {
      return a.fullName.toLowerCase().contains(q) ||
          a.advisorCode.toLowerCase().contains(q) ||
          a.title.toLowerCase().contains(q) ||
          (a.type ?? '').toLowerCase().contains(q);
    }).toList();
  }

  Future<void> _showAddAchievementSheet() async {
    final titleCtrl = TextEditingController();
    final typeCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    DateTime selectedDateTime = DateTime.now();

    List<Map<String, dynamic>> advisors = [];
    bool loadingAdvisors = true;
    String? advisorLoadError;
    Map<String, dynamic>? selectedAdvisor;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            if (loadingAdvisors && advisors.isEmpty && advisorLoadError == null) {
              di
                  .sl<AdminTeamRepository>()
                  .getAllAdvisors()
                  .then((raw) {
                    if (!ctx.mounted) return;
                    final parsed = raw
                        .whereType<Map>()
                        .map((e) => Map<String, dynamic>.from(e))
                        .where((a) {
                          final code =
                              (a['Advisor_code'] ?? a['advisor_code'] ?? '')
                                  .toString()
                                  .toLowerCase();
                          return code != 'admin001';
                        })
                        .toList();
                    setSheetState(() {
                      advisors = parsed;
                      loadingAdvisors = false;
                      if (parsed.isNotEmpty) {
                        selectedAdvisor = parsed.first;
                      }
                    });
                  })
                  .catchError((e) {
                    if (!ctx.mounted) return;
                    setSheetState(() {
                      advisorLoadError = UIHelper.summarizeError(e.toString());
                      loadingAdvisors = false;
                    });
                  });
            }

            final primaryBlue = AppColors.getPrimaryBlue(ctx);
            final provider = ctx.watch<AdminAchievementProvider>();

            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 20,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Add Advisor Achievement',
                          style: GoogleFonts.montserrat(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () => Navigator.pop(ctx),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Select Advisor',
                      style: GoogleFonts.montserrat(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 6),
                    if (loadingAdvisors)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 12),
                        child: Center(child: CircularProgressIndicator()),
                      )
                    else if (advisorLoadError != null)
                      Text(
                        advisorLoadError!,
                        style: const TextStyle(color: Colors.red, fontSize: 12),
                      )
                    else
                      DropdownButtonFormField<Map<String, dynamic>>(
                        initialValue: selectedAdvisor,
                        isExpanded: true,
                        decoration: InputDecoration(
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 12,
                          ),
                        ),
                        items: advisors.map((adv) {
                          final name =
                              (adv['full_name'] ?? adv['name'] ?? 'Advisor')
                                  .toString()
                                  .trim();
                          final code =
                              (adv['Advisor_code'] ?? adv['advisor_code'] ?? '')
                                  .toString()
                                  .trim();
                          return DropdownMenuItem<Map<String, dynamic>>(
                            value: adv,
                            child: Text(
                              code.isNotEmpty ? '$name ($code)' : name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.montserrat(fontSize: 13),
                            ),
                          );
                        }).toList(),
                        onChanged: (val) =>
                            setSheetState(() => selectedAdvisor = val),
                      ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: titleCtrl,
                      decoration: InputDecoration(
                        labelText: 'Achievement Title *',
                        hintText: 'e.g. Star Checker',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: typeCtrl,
                      decoration: InputDecoration(
                        labelText: 'Type (Optional)',
                        hintText: 'e.g. Milestone, Top Performer',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: descCtrl,
                      maxLines: 2,
                      decoration: InputDecoration(
                        labelText: 'Description (Optional)',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    InkWell(
                      onTap: () async {
                        final pickedDate = await showDatePicker(
                          context: ctx,
                          initialDate: selectedDateTime,
                          firstDate: DateTime(2000),
                          lastDate: DateTime(2100),
                        );
                        if (pickedDate == null || !ctx.mounted) return;
                        final pickedTime = await showTimePicker(
                          context: ctx,
                          initialTime: TimeOfDay.fromDateTime(selectedDateTime),
                        );
                        if (!ctx.mounted) return;
                        setSheetState(() {
                          selectedDateTime = DateTime(
                            pickedDate.year,
                            pickedDate.month,
                            pickedDate.day,
                            pickedTime?.hour ?? selectedDateTime.hour,
                            pickedTime?.minute ?? selectedDateTime.minute,
                          );
                        });
                      },
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 14,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: AppColors.getBorderColor(ctx),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              DateFormat(
                                'dd MMM yyyy • hh:mm a',
                              ).format(selectedDateTime),
                              style: GoogleFonts.montserrat(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Icon(
                              Icons.calendar_today_outlined,
                              size: 18,
                              color: primaryBlue,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton(
                        onPressed: provider.isSaving || selectedAdvisor == null
                            ? null
                            : () async {
                                final title = titleCtrl.text.trim();
                                if (title.isEmpty) {
                                  UIHelper.showError(
                                    ctx,
                                    'Please enter an achievement title.',
                                  );
                                  return;
                                }
                                final advisorCode =
                                    (selectedAdvisor!['Advisor_code'] ??
                                            selectedAdvisor!['advisor_code'] ??
                                            '')
                                        .toString()
                                        .trim();
                                if (advisorCode.isEmpty) {
                                  UIHelper.showError(
                                    ctx,
                                    'Selected advisor has no advisor code.',
                                  );
                                  return;
                                }
                                final formatted = DateFormat(
                                  'yyyy-MM-dd HH:mm:ss',
                                ).format(selectedDateTime);

                                final ok = await ctx
                                    .read<AdminAchievementProvider>()
                                    .addAchievement(
                                      advisorCode: advisorCode,
                                      title: title,
                                      type: typeCtrl.text,
                                      description: descCtrl.text,
                                      timeOfAchievement: formatted,
                                    );
                                if (!ctx.mounted) return;
                                if (ok) {
                                  Navigator.pop(ctx);
                                  UIHelper.showSuccess(
                                    context,
                                    'Achievement added successfully!',
                                  );
                                } else {
                                  UIHelper.showError(
                                    ctx,
                                    ctx
                                            .read<AdminAchievementProvider>()
                                            .saveError ??
                                        'Failed to add achievement',
                                  );
                                }
                              },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: primaryBlue,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: provider.isSaving
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2,
                                ),
                              )
                            : Text(
                                'Save Achievement',
                                style: GoogleFonts.montserrat(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    titleCtrl.dispose();
    typeCtrl.dispose();
    descCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final primaryBlue = AppColors.getPrimaryBlue(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final provider = context.watch<AdminAchievementProvider>();
    final items = _filterAchievements(provider.achievements);

    return Scaffold(
      backgroundColor: AppColors.getScaffoldColor(context),
      appBar: AppBar(
        backgroundColor: isDark ? Theme.of(context).cardColor : primaryBlue,
        elevation: 0,
        centerTitle: true,
        leading: backButton(isDark: true),
        title: Text(
          'Advisor Achievements',
          style: GoogleFonts.montserrat(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_circle_outline, color: Colors.white),
            tooltip: 'Add Achievement',
            onPressed: _showAddAchievementSheet,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddAchievementSheet,
        backgroundColor: primaryBlue,
        icon: const Icon(Icons.add, color: Colors.white),
        label: Text(
          'Add Achievement',
          style: GoogleFonts.montserrat(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
            child: TextField(
              controller: _searchController,
              onChanged: (val) => setState(() => _searchQuery = val),
              decoration: InputDecoration(
                hintText: 'Search by advisor name, code, or title...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _searchQuery = '');
                        },
                      )
                    : null,
                filled: true,
                fillColor: AppColors.getCardColor(context),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(
                    color: AppColors.getBorderColor(context),
                  ),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(
                    color: AppColors.getBorderColor(context),
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: provider.isLoading && provider.achievements.isEmpty
                ? const Center(child: CircularProgressIndicator())
                : provider.errorMessage != null &&
                      provider.achievements.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: UIHelper.buildInlineError(
                        context: context,
                        message: provider.errorMessage!,
                        onRetry: () => provider.fetchAllAchievements(),
                      ),
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: () => provider.fetchAllAchievements(),
                    child: items.isEmpty
                        ? ListView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            children: [
                              const SizedBox(height: 140),
                              Icon(
                                Icons.military_tech_outlined,
                                size: 60,
                                color: Colors.grey[400],
                              ),
                              const SizedBox(height: 12),
                              Center(
                                child: Text(
                                  _searchQuery.isNotEmpty
                                      ? 'No achievements match your search.'
                                      : 'No achievements found.',
                                  style: GoogleFonts.montserrat(
                                    color: AppColors.getSecondaryTextColor(
                                      context,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 90),
                            physics: const AlwaysScrollableScrollPhysics(
                              parent: BouncingScrollPhysics(),
                            ),
                            itemCount: items.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 12),
                            itemBuilder: (context, index) =>
                                _buildAchievementCard(
                                  context,
                                  items[index],
                                  primaryBlue,
                                ),
                          ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildAchievementCard(
    BuildContext context,
    AdminAchievementModel item,
    Color primaryBlue,
  ) {
    final cardColor = AppColors.getCardColor(context);
    final borderColor = AppColors.getBorderColor(context);
    final textColor = AppColors.getTextColor(context);
    final secondaryColor = AppColors.getSecondaryTextColor(context);

    return InkWell(
      onTap: item.advisorCode.isEmpty && item.advisorId == 0
          ? null
          : () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => AdvisorProfileScreen(
                    advisorId: item.advisorCode.isNotEmpty
                        ? item.advisorCode
                        : item.advisorId.toString(),
                  ),
                ),
              );
            },
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: borderColor),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ProfileImage(
              imageUrl: item.profileUrl.isNotEmpty ? item.profileUrl : null,
              initials: item.initials,
              heroTag: 'admin_achievement_${item.id}_${item.advisorCode}',
              radius: 26,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          item.title,
                          style: GoogleFonts.montserrat(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: primaryBlue,
                          ),
                        ),
                      ),
                      if (item.type != null && item.type!.isNotEmpty) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.amber.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            item.type!,
                            style: GoogleFonts.montserrat(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: Colors.amber.shade900,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          item.fullName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.montserrat(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: textColor,
                          ),
                        ),
                      ),
                      if (item.advisorCode.isNotEmpty) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: primaryBlue.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            item.advisorCode,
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
                  if (item.description != null &&
                      item.description!.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      item.description!,
                      style: GoogleFonts.montserrat(
                        fontSize: 12,
                        color: secondaryColor,
                      ),
                    ),
                  ],
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(
                        Icons.access_time_rounded,
                        size: 13,
                        color: secondaryColor,
                      ),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(
                          item.formattedDateTime,
                          style: GoogleFonts.montserrat(
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                            color: secondaryColor,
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
    );
  }
}
