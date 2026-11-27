import 'dart:io';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:dotted_border/dotted_border.dart';
import 'package:provider/provider.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../providers/advisor_registration_provider.dart';
import '../../../../../core/utils/ui_helper.dart';
import '../../../../../core/utils/validators.dart';
import 'package:flutter/services.dart';
import '../../../../../core/constants/locations.dart';

class AdvisorRegistrationScreen extends StatefulWidget {
  const AdvisorRegistrationScreen({super.key});

  @override
  State<AdvisorRegistrationScreen> createState() =>
      _AdvisorRegistrationScreenState();
}

class _AdvisorRegistrationScreenState extends State<AdvisorRegistrationScreen> {
  final PageController _pageController = PageController();
  final _formKey1 = GlobalKey<FormState>();
  final _formKey2 = GlobalKey<FormState>();
  int _currentStep = 0;
  bool _isInit = true;
  bool _isEditMode = false;
  String? _advisorId;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_isInit) {
      final args = ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
      if (args != null && args['isEdit'] == true) {
        _isEditMode = true;
        _advisorId = args['advisorId'];
        WidgetsBinding.instance.addPostFrameCallback((_) {
          final provider = context.read<AdvisorRegistrationProvider>();
          provider.fetchReviewMessages(_advisorId!);
          provider.loadApplicationData(_advisorId!);
        });
      }
      _isInit = false;
    }
  }
  
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final currentUser = context.read<AuthProvider>().currentUser;
      final provider = context.read<AdvisorRegistrationProvider>();
      if (currentUser != null && currentUser.role.toLowerCase() == 'advisor') {
        provider.leaderCodeCtrl.text = currentUser.advisorCode ?? '';
      }
    });
  }

  void _nextStep() {
    if (_formKey1.currentState!.validate()) {
      final provider = context.read<AdvisorRegistrationProvider>();
      if (provider.validateStep1(context)) {
        _pageController.nextPage(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
        );
        setState(() => _currentStep = 1);
      }
    } else {
      UIHelper.showError(context, 'Please correct the highlighted errors before continuing.');
    }
  }

  void _prevStep() {
    _pageController.previousPage(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
    setState(() => _currentStep = 0);
  }

  @override
  Widget build(BuildContext context) {
    final primaryBlue = Theme.of(context).primaryColor;
    final provider = context.watch<AdvisorRegistrationProvider>();
    final currentUser = context.read<AuthProvider>().currentUser;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = Theme.of(context).textTheme.bodyLarge?.color;
    final cardColor = Theme.of(context).cardColor;

    if (provider.errorMessage != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        UIHelper.showError(
          context,
          UIHelper.summarizeError(provider.errorMessage!),
        );
        provider.clearError();
      });
    }

    // RULE: If logged-in user is 'Advisor' role and their designation is exactly 'advisor' (or null), block them.
    final isRoleAdvisor = currentUser?.role.toLowerCase() == 'advisor';
    final userDesignation = (currentUser?.designation ?? '').toLowerCase();
    
    if (isRoleAdvisor && (userDesignation == 'advisor' || userDesignation.isEmpty)) {
      return Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            icon: Icon(Icons.arrow_back_ios, color: textColor),
            onPressed: () => Navigator.pop(context),
          ),
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Text(
              'You do not have permission to recruit an Advisor.',
              style: GoogleFonts.montserrat(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.red,
              ),
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios, color: textColor),
          onPressed: _currentStep == 1
              ? _prevStep
              : () => Navigator.pop(context),
        ),
        title: Text(
          _isEditMode ? 'Edit Application' : 'Advisor Recruitment',
          style: GoogleFonts.montserrat(
            color: textColor,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
      ),
      body: Column(
        children: [
          if (_isEditMode && provider.reviewMessages.isNotEmpty)
            _buildReviewMessagesSection(provider.reviewMessages, isDark, primaryBlue),
          // Forms
          Expanded(
            child: PageView(
              controller: _pageController,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                _buildStepOne(provider, textColor, cardColor, isDark),
                _buildStepTwo(provider, primaryBlue, textColor, cardColor, isDark),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (provider.isLoading)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: primaryBlue.withOpacity(0.05),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: primaryBlue.withOpacity(0.1)),
                    ),
                    child: Column(
                      children: [
                        const SizedBox(
                          height: 24,
                          width: 24,
                          child: CircularProgressIndicator(strokeWidth: 3),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Uploading Documents...',
                          style: GoogleFonts.montserrat(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            color: primaryBlue,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'This process will take 2-3 minutes. Please be patient as large documents are being securely uploaded.',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.montserrat(
                            fontSize: 11,
                            color: Colors.grey[600],
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: provider.isLoading
                      ? null
                      : (_currentStep == 0
                          ? _nextStep
                      : () async {
                              if (_formKey2.currentState!.validate()) {
                                final success = await provider.submitRegistration(
                                  context,
                                );
                                if (!context.mounted) return;
                                if (success) {
                                  UIHelper.showSuccess(
                                    context,
                                    'Registration Successful! Wait for Admin approval.',
                                  );
                                  Navigator.pop(context);
                                }
                              }
                            }),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryBlue,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    elevation: 0,
                  ),
                  child: Text(
                    _currentStep == 0 ? 'Continue to Documents' : 'Submit Application',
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
        ),
      ),
    );
  }

  // ==========================================
  // STEP 1 UI
  // ==========================================
  Widget _buildStepOne(AdvisorRegistrationProvider provider, Color? textColor, Color cardColor, bool isDark) {
    final currentUser = context.read<AuthProvider>().currentUser;
    // Generate Designation Options
    List<String> designationOptions = ['Advisor'];
    final role = currentUser?.role.toLowerCase() ?? '';
    final designationStr = (currentUser?.designation ?? '').toLowerCase();

    if (role == 'admin' || role == 'superadmin') {
      designationOptions = [
        'Advisor',
        'Supervisor',
        'Manager',
        'Chief Manager',
        'Senior Manager',
        'Director'
      ];
    } else {
      if (designationStr == 'director') {
        designationOptions = ['Advisor', 'Supervisor', 'Manager', 'Senior Manager', 'Chief Manager'];
      } else if (designationStr == 'chief manager') {
        designationOptions = ['Advisor', 'Supervisor', 'Manager', 'Senior Manager'];
      } else if (designationStr == 'senior manager') {
        designationOptions = ['Advisor', 'Supervisor', 'Manager'];
      } else if (designationStr == 'manager') {
        designationOptions = ['Advisor', 'Supervisor'];
      } else if (designationStr == 'supervisor') {
        designationOptions = ['Advisor'];
      }
    }

    // Ensure state matches valid list initially
    if (!designationOptions.contains(provider.designation)) {
      provider.designation = designationOptions.first;
    }

    return Form(
      key: _formKey1,
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSectionHeader('1', 'Personal Details'),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: cardColor,
                border: Border.all(color: AppColors.getBorderColor(context)),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  _buildTextField(
                    'Full Name',
                    'As per Aadhar/PAN',
                    provider.nameCtrl,
                    icon: Icons.person_outline,
                    textColor: textColor,
                    validator: (v) => Validators.validateRequired(v, 'Full Name'),
                  ),
                  _buildTextField(
                    'Father Name',
                    'As per Aadhar/PAN',
                    provider.fatherNameCtrl,
                    textColor: textColor,
                    validator: (v) => Validators.validateRequired(v, 'Father\'s Name'),
                  ),
                  _buildDatePicker(
                    'Date of Birth',
                    'YYYY-MM-DD',
                    provider.dobCtrl,
                    provider,
                    textColor: textColor,
                  ),
                  _buildDropdown(
                    'Gender',
                    provider.gender,
                    ['Male', 'Female', 'Other'],
                    (v) => setState(() => provider.gender = v!),
                    textColor: textColor,
                  ),
                  _buildDropdown(
                    'Marital Status',
                    provider.maritalStatus,
                    ['Single', 'Married', 'Divorced'],
                    (v) => setState(() => provider.maritalStatus = v!),
                    textColor: textColor,
                  ),
                  _buildTextField(
                    'Nationality',
                    'Indian',
                    provider.nationalityCtrl,
                    textColor: textColor,
                  ),
                  _buildTextField(
                    'Aadhar Number',
                    '12- digit UIDAI Number',
                    provider.aadharCtrl,
                    icon: Icons.badge_outlined,
                    isNumber: true,
                    textColor: textColor,
                    validator: Validators.validateAadhar,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(12),
                    ],
                  ),
                  _buildTextField(
                    'PAN Number',
                    'Permanent account number',
                    provider.panCtrl,
                    icon: Icons.credit_card_outlined,
                    textColor: textColor,
                    validator: Validators.validatePan,
                    inputFormatters: [
                      LengthLimitingTextInputFormatter(10),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            _buildSectionHeader('2', 'Contact Information'),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: cardColor,
                border: Border.all(color: AppColors.getBorderColor(context)),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  _buildTextField(
                    'Phone Number',
                    '90998752146',
                    provider.phoneCtrl,
                    icon: Icons.phone_outlined,
                    isNumber: true,
                    textColor: textColor,
                    validator: Validators.validatePhone,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(10),
                    ],
                  ),
                  _buildTextField(
                    'Email ID',
                    'email@gmail.com',
                    provider.emailCtrl,
                    icon: Icons.email_outlined,
                    textColor: textColor,
                    validator: Validators.validateEmail,
                  ),
                  _buildTextField(
                    'Address',
                    'Full residential address',
                    provider.addressCtrl,
                    maxLines: 2,
                    textColor: textColor,
                    validator: (v) => Validators.validateRequired(v, 'Address'),
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: _buildLocationDropdown(
                          'State',
                          provider.stateCtrl,
                          AppLocations.states,
                          (v) {
                            setState(() {
                              provider.stateCtrl.text = v!;
                              // Reset city when state changes
                              provider.cityCtrl.text = '';
                            });
                          },
                          textColor,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildLocationDropdown(
                          'City',
                          provider.cityCtrl,
                          provider.stateCtrl.text.isNotEmpty ? AppLocations.getCities(provider.stateCtrl.text) : [],
                          (v) => setState(() => provider.cityCtrl.text = v!),
                          textColor,
                          enabled: provider.stateCtrl.text.isNotEmpty,
                        ),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: _buildTextField(
                          'Pincode',
                          'e.g. 452010',
                          provider.pincodeCtrl,
                          isNumber: true,
                          textColor: textColor,
                          validator: Validators.validatePincode,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                            LengthLimitingTextInputFormatter(6),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildTextField(
                          'TYPE OF WORK',
                          'e.g. Salaried',
                          provider.occupationCtrl,
                          textColor: textColor,
                          validator: (v) => Validators.validateRequired(v, 'Type of Work'),
                        ),
                      ),
                    ],
                  ),
                  _buildDropdown(
                    'Designation',
                    provider.designation,
                    designationOptions,
                    (v) => setState(() => provider.designation = v!),
                    textColor: textColor,
                  ),
                  _buildDropdown(
                    'Advisor Type',
                    provider.advisorType,
                    ['Full time', 'Part time'],
                    (v) => setState(() => provider.advisorType = v!),
                    textColor: textColor,
                  ),

                  _buildTextField(
                    'Primary Profession',
                    'e.g. Real Estate Agent',
                    provider.primaryProfessionCtrl,
                    textColor: textColor,
                  ),
                  _buildDropdown(
                    'Qualification',
                    provider.qualification,
                    ['X', 'XII', 'Graduated', 'Post Graduated'],
                    (v) => setState(() => provider.qualification = v!),
                    textColor: textColor,
                  ),
                  _buildTextField(
                    'Branch Code',
                    'e.g. PIBUJ026',
                    provider.branchCodeCtrl,
                    textColor: textColor,
                  ),
                  _buildTextField(
                    'Branch Location',
                    'e.g. Indore Main',
                    provider.branchLocationCtrl,
                    textColor: textColor,
                  ),
                  _buildTextField(
                    'Head Office',
                    'e.g. Bhopal HQ',
                    provider.headOfficeCtrl,
                    textColor: textColor,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            _buildSectionHeader('3', 'Reference Person'),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: cardColor,
                border: Border.all(color: AppColors.getBorderColor(context)),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  Text(
                    'Reference Person 1',
                    style: GoogleFonts.montserrat(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: textColor,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _buildTextField(
                    'Name',
                    'Name of reference 1',
                    provider.refNameCtrl1,
                    textColor: textColor,
                  ),
                  _buildTextField(
                    'Phone',
                    '9876543210',
                    provider.refPhoneCtrl1,
                    isNumber: true,
                    textColor: textColor,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(10),
                    ],
                  ),
                  _buildTextField(
                    'Address',
                    'Address of reference 1',
                    provider.refAddressCtrl1,
                    maxLines: 2,
                    textColor: textColor,
                  ),
                  const SizedBox(height: 16),
                  const Divider(),
                  const SizedBox(height: 16),
                  Text(
                    'Reference Person 2',
                    style: GoogleFonts.montserrat(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: textColor,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _buildTextField(
                    'Name',
                    'Name of reference 2',
                    provider.refNameCtrl2,
                    textColor: textColor,
                  ),
                  _buildTextField(
                    'Phone',
                    '9876543210',
                    provider.refPhoneCtrl2,
                    isNumber: true,
                    textColor: textColor,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(10),
                    ],
                  ),
                  _buildTextField(
                    'Address',
                    'Address of reference 2',
                    provider.refAddressCtrl2,
                    maxLines: 2,
                    textColor: textColor,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================
  // STEP 2 UI
  // ==========================================
  Widget _buildStepTwo(
    AdvisorRegistrationProvider provider,
    Color primaryBlue,
    Color? textColor,
    Color cardColor,
    bool isDark,
  ) {
    final currentUser = context.read<AuthProvider>().currentUser;
    return Form(
      key: _formKey2,
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSectionHeader('4', 'Nominee Details'),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: cardColor,
                border: Border.all(color: AppColors.getBorderColor(context)),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  _buildTextField(
                    'Nominee Name',
                    'Enter Name of nominee',
                    provider.nomineeNameCtrl,
                    textColor: textColor,
                    validator: (v) => Validators.validateRequired(v, 'Nominee Name'),
                  ),
                  _buildTextField(
                    'Nominee Age',
                    'Enter Nominee Age',
                    provider.nomineeAgeCtrl,
                    isNumber: true,
                    textColor: textColor,
                    validator: (v) {
                      if (v == null || v.isEmpty) return 'Nominee Age is required';
                      if (int.tryParse(v) == null) return 'Invalid age';
                      return null;
                    },
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(3),
                    ],
                  ),
                  _buildDropdown(
                    'Relationship',
                    provider.relationship,
                    ['Wife', 'Husband', 'Son', 'Daughter', 'Parent'],
                    (v) => setState(() => provider.relationship = v!),
                    textColor: textColor,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            _buildSectionHeader('5', 'Bank Details'),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: cardColor,
                border: Border.all(color: AppColors.getBorderColor(context)),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  _buildTextField(
                    'Bank Name',
                    'e.g. HDFC Bank',
                    provider.bankNameCtrl,
                    textColor: textColor,
                    validator: (v) => Validators.validateRequired(v, 'Bank Name'),
                  ),
                  _buildTextField(
                    'Account Number',
                    '**** **** **** 1234',
                    provider.accNumberCtrl,
                    icon: Icons.lock_outline,
                    isNumber: true,
                    textColor: textColor,
                    validator: (v) => Validators.validateInteger(v, 'Account Number'),
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: _buildTextField(
                          'IFSC Code',
                          'HDFC0001',
                          provider.ifscCtrl,
                          textColor: textColor,
                          validator: (v) => Validators.validateRequired(v, 'IFSC Code'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildTextField(
                          'Branch',
                          'Hoshangabad',
                          provider.branchCtrl,
                          textColor: textColor,
                          // Bank branch is not stored by backend, so we don't strictly validate it
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            _buildSectionHeader('6', 'KYC Documents'),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: cardColor,
                border: Border.all(color: AppColors.getBorderColor(context)),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  _buildUploadBox(
                    'Aadhar Card (Front)',
                    'aadhar_front',
                    provider.aadharFront,
                    provider.aadharFrontUrl,
                    provider,
                    primaryBlue,
                    textColor: textColor,
                    isDark: isDark,
                  ),
                  _buildUploadBox(
                    'Aadhar Card (Back)',
                    'aadhar_back',
                    provider.aadharBack,
                    provider.aadharBackUrl,
                    provider,
                    primaryBlue,
                    textColor: textColor,
                    isDark: isDark,
                  ),
                  _buildUploadBox(
                    'PAN Card (Front)',
                    'pan',
                    provider.panPhoto,
                    provider.panPhotoUrl,
                    provider,
                    primaryBlue,
                    textColor: textColor,
                    isDark: isDark,
                  ),
                  _buildUploadBox(
                    'Bank Passbook',
                    'pan_back',
                    provider.panBackPhoto,
                    provider.panBackPhotoUrl,
                    provider,
                    primaryBlue,
                    textColor: textColor,
                    isDark: isDark,
                  ),
                  _buildUploadBox(
                    'Profile Photo (Selfie)',
                    'profile',
                    provider.profilePhoto,
                    provider.profilePhotoUrl,
                    provider,
                    primaryBlue,
                    textColor: textColor,
                    isDark: isDark,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            _buildSectionHeader('7', 'Leader Code (mandatory)'),
            _buildTextField(
              '',
              'Referral code (mandatory)',
              provider.leaderCodeCtrl,
              textColor: textColor,
              readOnly: currentUser?.role.toLowerCase() == 'advisor',
              validator: (v) => Validators.validateRequired(v, 'Leader Code'),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  // ==========================================
  // WIDGET HELPERS
  // ==========================================

  // NEW: Custom Date Picker Field
  Widget _buildDatePicker(
    String label,
    String hint,
    TextEditingController controller,
    AdvisorRegistrationProvider provider, {
    Color? textColor,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: GoogleFonts.montserrat(fontSize: 12, color: textColor?.withOpacity(0.8) ?? Colors.black87),
          ),
          const SizedBox(height: 8),
          GestureDetector(
            onTap: () async {
              final DateTime? picked = await showDatePicker(
                context: context,
                initialDate: DateTime(DateTime.now().year - 18, DateTime.now().month, DateTime.now().day), // Default to 18 years ago
                firstDate: DateTime(1950),
                lastDate: DateTime.now(),
              );
              if (picked != null) {
                if (!context.mounted) return;
                // Calculate age
                final today = DateTime.now();
                int age = today.year - picked.year;
                if (today.month < picked.month || (today.month == picked.month && today.day < picked.day)) {
                  age--;
                }
                if (age < 18) {
                  UIHelper.showError(context, 'Advisor must be at least 18 years old.');
                  controller.text = '';
                } else {
                  // Format directly to YYYY-MM-DD for the backend
                  String formattedDate =
                      "${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}";
                  controller.text = formattedDate;
                }
              }
            },
            child: AbsorbPointer(
              // Prevents keyboard from popping up
              child: TextFormField(
                controller: controller,
                validator: (v) => Validators.validateRequired(v, 'Date of Birth'),
                style: GoogleFonts.montserrat(fontSize: 14, color: textColor),
                decoration: InputDecoration(
                  hintText: hint,
                  hintStyle: GoogleFonts.montserrat(
                    color: Colors.grey[400],
                    fontSize: 13,
                  ),
                  suffixIcon: const Icon(
                    Icons.calendar_today_outlined,
                    color: Colors.grey,
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(color: AppColors.getBorderColor(context)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(color: AppColors.getBorderColor(context)),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String number, String title) {
    final primaryBlue = Theme.of(context).primaryColor;
    final textColor = Theme.of(context).textTheme.bodyLarge?.color;

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        children: [
          Container(
            width: 24,
            height: 24,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: primaryBlue, width: 2),
            ),
            child: Text(
              number,
              style: GoogleFonts.montserrat(
                fontWeight: FontWeight.bold,
                fontSize: 12,
                color: primaryBlue,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Text(
            title,
            style: GoogleFonts.montserrat(
              fontWeight: FontWeight.bold,
              fontSize: 14,
              color: textColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTextField(
    String label,
    String hint,
    TextEditingController controller, {
    IconData? icon,
    bool isNumber = false,
    int maxLines = 1,
    Color? textColor,
    String? Function(String?)? validator,
    List<TextInputFormatter>? inputFormatters,
    bool readOnly = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (label.isNotEmpty) ...[
            Text(
              label,
              style: GoogleFonts.montserrat(
                fontSize: 12,
                color: textColor?.withOpacity(0.8) ?? Colors.black87,
              ),
            ),
            const SizedBox(height: 8),
          ],
          TextFormField(
            controller: controller,
            maxLines: maxLines,
            validator: validator,
            inputFormatters: inputFormatters,
            readOnly: readOnly,
            keyboardType: isNumber ? TextInputType.number : TextInputType.text,
            style: GoogleFonts.montserrat(fontSize: 14, color: textColor),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: GoogleFonts.montserrat(
                color: Colors.grey[400],
                fontSize: 13,
              ),
              suffixIcon: icon != null ? Icon(icon, color: Colors.grey) : null,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 14,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(color: AppColors.getBorderColor(context)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(color: AppColors.getBorderColor(context)),
              ),
              errorStyle: GoogleFonts.montserrat(fontSize: 10, height: 0.8),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDropdown(
    String label,
    String value,
    List<String> options,
    void Function(String?) onChanged, {
    Color? textColor,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: GoogleFonts.montserrat(fontSize: 12, color: textColor?.withOpacity(0.8) ?? Colors.black87),
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            initialValue: options.toSet().contains(value) ? value : (options.isNotEmpty ? options.first : null),
            dropdownColor: Theme.of(context).cardColor,
            style: GoogleFonts.montserrat(fontSize: 14, color: textColor),
            icon: const Icon(Icons.arrow_drop_down, color: Colors.grey),
            decoration: InputDecoration(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 14,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(color: AppColors.getBorderColor(context)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(color: AppColors.getBorderColor(context)),
              ),
            ),
            items: options.toSet().map((String option) {
              return DropdownMenuItem<String>(
                value: option,
                child: Text(option),
              );
            }).toList(),
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }

  Widget _buildLocationDropdown(
    String label,
    TextEditingController controller,
    List<String> options,
    void Function(String?) onChanged,
    Color? textColor, {
    bool enabled = true,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: GoogleFonts.montserrat(fontSize: 12, color: textColor?.withOpacity(0.8) ?? Colors.black87),
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            initialValue: controller.text.isNotEmpty && options.toSet().contains(controller.text) ? controller.text : null,
            dropdownColor: Theme.of(context).cardColor,
            style: GoogleFonts.montserrat(fontSize: 14, color: textColor),
            icon: const Icon(Icons.arrow_drop_down, color: Colors.grey),
            decoration: InputDecoration(
              hintText: 'Select $label',
              hintStyle: GoogleFonts.montserrat(color: Colors.grey[400], fontSize: 13),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 14,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(color: AppColors.getBorderColor(context)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(color: AppColors.getBorderColor(context)),
              ),
              disabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(color: AppColors.getBorderColor(context).withOpacity(0.5)),
              ),
            ),
            items: options.toSet().map((String option) {
              return DropdownMenuItem<String>(
                value: option,
                child: Text(
                  option,
                  overflow: TextOverflow.ellipsis,
                ),
              );
            }).toList(),
            onChanged: enabled ? onChanged : null,
            validator: (v) => Validators.validateRequired(v, label),
            isExpanded: true,
          ),
        ],
      ),
    );
  }

  Widget _buildUploadBox(
    String title,
    String type,
    File? file,
    String? fileUrl,
    AdvisorRegistrationProvider provider,
    Color primaryBlue, {
    Color? textColor,
    bool isDark = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: GoogleFonts.montserrat(fontSize: 12, color: textColor?.withOpacity(0.8) ?? Colors.black87),
          ),
          const SizedBox(height: 8),
          GestureDetector(
            onTap: () => provider.pickFile(context, type),
            child: DottedBorder(
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 20),
                decoration: BoxDecoration(
                  color: (file != null || (fileUrl != null && fileUrl.isNotEmpty))
                      ? primaryBlue.withOpacity(0.1)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  children: [
                    Icon(
                      (file != null || (fileUrl != null && fileUrl.isNotEmpty)) ? Icons.check_circle : Icons.upload_file,
                      color: (file != null || (fileUrl != null && fileUrl.isNotEmpty)) ? primaryBlue : Colors.grey,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      file != null 
                        ? 'New File Attached' 
                        : ((fileUrl != null && fileUrl.isNotEmpty) 
                            ? 'Document Uploaded (Tap to update)' 
                            : 'Tap to Upload'),
                      style: GoogleFonts.montserrat(
                        color: (file != null || (fileUrl != null && fileUrl.isNotEmpty)) ? primaryBlue : Colors.grey,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReviewMessagesSection(List<dynamic> messages, bool isDark, Color primaryBlue) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(left: 16, right: 16, top: 16, bottom: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? Colors.orange.withOpacity(0.1) : Colors.orange.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.orange.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.info_outline, color: Colors.orange.shade700, size: 20),
              const SizedBox(width: 8),
              Text(
                'Review Notes',
                style: GoogleFonts.montserrat(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Colors.orange.shade800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: messages.length,
            separatorBuilder: (context, index) => const Divider(color: Colors.orange),
            itemBuilder: (context, index) {
              final msg = messages[index];
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      msg.message,
                      style: GoogleFonts.montserrat(
                        fontSize: 13,
                        color: isDark ? Colors.white70 : Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Admin • ${msg.createdAt}',
                      style: GoogleFonts.montserrat(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: Colors.orange.shade800,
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
}
