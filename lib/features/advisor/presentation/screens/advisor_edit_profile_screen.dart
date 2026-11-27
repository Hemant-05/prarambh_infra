import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/image_picker_helper.dart';
import 'package:prarambh_infra/core/widgets/profile_image.dart';
import '../../../../core/utils/ui_helper.dart';
import '../providers/advisor_profile_provider.dart';
import '../../data/models/advisor_profile_model.dart';
import 'advisor_profile_otp_screen.dart';

class _ReferenceControllers {
  final TextEditingController name;
  final TextEditingController contact;
  final TextEditingController relationship;
  final TextEditingController address;

  _ReferenceControllers({
    required this.name,
    required this.contact,
    required this.relationship,
    required this.address,
  });

  void dispose() {
    name.dispose();
    contact.dispose();
    relationship.dispose();
    address.dispose();
  }
}

class AdvisorEditProfileScreen extends StatefulWidget {
  final AdvisorProfileModel profile;

  const AdvisorEditProfileScreen({super.key, required this.profile});

  @override
  State<AdvisorEditProfileScreen> createState() => _AdvisorEditProfileScreenState();
}

class _AdvisorEditProfileScreenState extends State<AdvisorEditProfileScreen> {
  final _formKey = GlobalKey<FormState>();

  // Controllers
  late TextEditingController _nameController;
  late TextEditingController _emailController;
  late TextEditingController _phoneController;
  late TextEditingController _fatherNameController;
  late TextEditingController _dobController;
  late TextEditingController _occupationController;
  late TextEditingController _addressController;
  late TextEditingController _cityController;
  late TextEditingController _stateController;
  late TextEditingController _pincodeController;
  late TextEditingController _aadhaarController;
  late TextEditingController _panController;
  late TextEditingController _bankNameController;
  late TextEditingController _accNumberController;
  late TextEditingController _ifscController;
  late TextEditingController _nomineeNameController;
  late TextEditingController _nomineePhoneController;
  late TextEditingController _relationshipController;

  // Editable personal & professional controllers
  late TextEditingController _appNoController;
  late TextEditingController _maritalStatusController;
  late TextEditingController _branchCodeController;
  late TextEditingController _branchLocController;
  late TextEditingController _headOfficeController;
  late TextEditingController _primaryProfController;
  late TextEditingController _qualController;
  late TextEditingController _natController;

  final List<_ReferenceControllers> _refControllers = [];

  String _selectedGender = 'Male';
  File? _profileImage;
  File? _aadharFront;
  File? _aadharBack;
  File? _panPhoto;
  File? _panBackPhoto;

  String _cleanInit(String value) {
    final v = value.trim();
    return (v == 'N/A' || v == 'null') ? '' : v;
  }

  @override
  void initState() {
    super.initState();
    final p = widget.profile;
    _nameController = TextEditingController(text: _cleanInit(p.fullName));
    _emailController = TextEditingController(text: _cleanInit(p.email));
    _phoneController = TextEditingController(text: _cleanInit(p.phone));
    _fatherNameController = TextEditingController(text: _cleanInit(p.fatherName));
    _dobController = TextEditingController(text: _cleanInit(p.dob));
    _occupationController = TextEditingController(text: _cleanInit(p.occupation));
    _addressController = TextEditingController(text: _cleanInit(p.address));
    _cityController = TextEditingController(text: _cleanInit(p.city));
    _stateController = TextEditingController(text: _cleanInit(p.state));
    _pincodeController = TextEditingController(text: _cleanInit(p.pincode));
    _aadhaarController = TextEditingController(text: _cleanInit(p.aadhaar));
    _panController = TextEditingController(text: _cleanInit(p.pan));
    _bankNameController = TextEditingController(text: _cleanInit(p.bankName));
    _accNumberController = TextEditingController(text: _cleanInit(p.accNumber));
    _ifscController = TextEditingController(text: _cleanInit(p.ifsc));
    _nomineeNameController = TextEditingController(text: _cleanInit(p.nomineeName));
    _nomineePhoneController = TextEditingController(text: _cleanInit(p.nomineePhone));
    _relationshipController = TextEditingController(text: _cleanInit(p.relationship));

    final g = p.gender.trim().toLowerCase();
    if (g == 'female') {
      _selectedGender = 'Female';
    } else if (g == 'other') {
      _selectedGender = 'Other';
    } else {
      _selectedGender = 'Male';
    }

    _appNoController = TextEditingController(text: _cleanInit(p.applicationNumber));
    _maritalStatusController = TextEditingController(text: _cleanInit(p.maritalStatus));
    _branchCodeController = TextEditingController(text: _cleanInit(p.branchCode));
    _branchLocController = TextEditingController(text: _cleanInit(p.branchLocation));
    _headOfficeController = TextEditingController(text: _cleanInit(p.headOffice));
    _primaryProfController = TextEditingController(text: _cleanInit(p.primaryProfession));
    _qualController = TextEditingController(text: _cleanInit(p.qualification));
    _natController = TextEditingController(text: _cleanInit(p.nationality));

    if (p.referencePersons.isNotEmpty) {
      for (final ref in p.referencePersons) {
        _refControllers.add(
          _ReferenceControllers(
            name: TextEditingController(text: _cleanInit(ref['name'] ?? '')),
            contact: TextEditingController(text: _cleanInit(ref['contact_number'] ?? '')),
            relationship: TextEditingController(text: _cleanInit(ref['relationship'] ?? '')),
            address: TextEditingController(text: _cleanInit(ref['address'] ?? '')),
          ),
        );
      }
    } else {
      _refControllers.add(
        _ReferenceControllers(
          name: TextEditingController(),
          contact: TextEditingController(),
          relationship: TextEditingController(),
          address: TextEditingController(),
        ),
      );
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _fatherNameController.dispose();
    _dobController.dispose();
    _occupationController.dispose();
    _addressController.dispose();
    _cityController.dispose();
    _stateController.dispose();
    _pincodeController.dispose();
    _aadhaarController.dispose();
    _panController.dispose();
    _bankNameController.dispose();
    _accNumberController.dispose();
    _ifscController.dispose();
    _nomineeNameController.dispose();
    _nomineePhoneController.dispose();
    _relationshipController.dispose();
    _appNoController.dispose();
    _maritalStatusController.dispose();
    _branchCodeController.dispose();
    _branchLocController.dispose();
    _headOfficeController.dispose();
    _primaryProfController.dispose();
    _qualController.dispose();
    _natController.dispose();
    for (final rc in _refControllers) {
      rc.dispose();
    }
    super.dispose();
  }

  Future<void> _pickImage() async {
    final File? image = await ImagePickerHelper.pickImage(
      context: context,
      title: 'Profile Photo',
      subtitle: 'Take a photo with camera or choose from gallery',
    );
    if (image != null) {
      setState(() {
        _profileImage = image;
      });
    }
  }

  Future<void> _pickDocument(String type) async {
    String docTitle = 'Document';
    if (type == 'aadhar_front') docTitle = 'Aadhaar Card (Front)';
    if (type == 'aadhar_back') docTitle = 'Aadhaar Card (Back)';
    if (type == 'pan') docTitle = 'PAN Card (Front)';
    if (type == 'pan_back') docTitle = 'PAN Card (Back)';

    final File? file = await ImagePickerHelper.pickImage(
      context: context,
      title: 'Upload $docTitle',
      subtitle: 'Take a picture with camera or select from storage',
    );
    if (file != null) {
      setState(() {
        if (type == 'aadhar_front') _aadharFront = file;
        if (type == 'aadhar_back') _aadharBack = file;
        if (type == 'pan') _panPhoto = file;
        if (type == 'pan_back') _panBackPhoto = file;
      });
    }
  }

  Future<void> _selectDate() async {
    DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now().subtract(const Duration(days: 365 * 18)),
      firstDate: DateTime(1950),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      setState(() {
        _dobController.text = "${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}";
      });
    }
  }

  void _addReferenceField() {
    setState(() {
      _refControllers.add(
        _ReferenceControllers(
          name: TextEditingController(),
          contact: TextEditingController(),
          relationship: TextEditingController(),
          address: TextEditingController(),
        ),
      );
    });
  }

  void _removeReferenceField(int index) {
    setState(() {
      final removed = _refControllers.removeAt(index);
      removed.dispose();
    });
  }

  @override
  Widget build(BuildContext context) {
    final primaryBlue = Theme.of(context).primaryColor;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final provider = context.watch<AdvisorProfileProvider>();
    final hasRegisteredEmail = widget.profile.email.trim().isNotEmpty &&
        widget.profile.email.trim() != 'N/A';

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          'Edit Profile',
          style: GoogleFonts.montserrat(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        centerTitle: true,
        elevation: 0,
        backgroundColor: isDark ? Theme.of(context).cardColor : AppColors.getPrimaryBlue(context),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 20, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      bottomNavigationBar: _buildBottomButton(provider),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Profile Photo Section
              Stack(
                children: [
                  ProfileImage(
                    imageUrl: _profileImage != null
                        ? _profileImage!.path
                        : (widget.profile.profilePhoto.isNotEmpty ? widget.profile.profilePhoto : null),
                    initials: widget.profile.fullName.isNotEmpty
                        ? widget.profile.fullName.trim().split(' ').map((l) => l.isNotEmpty ? l[0] : '').take(2).join().toUpperCase()
                        : '?',
                    heroTag: 'edit_profile_photo',
                    radius: 50,
                  ),
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: GestureDetector(
                      onTap: _pickImage,
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: primaryBlue,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2),
                        ),
                        child: const Icon(Icons.camera_alt, color: Colors.white, size: 16),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 32),

              // Read-only info (Advisor ID & Leader only)
              _buildReadOnlyBanner(primaryBlue, isDark),
              const SizedBox(height: 24),

              // Fields grouped by section
              _buildSectionTitle("Personal Information"),
              _buildTextField(_nameController, "Full Name", Icons.person_outline, isRequired: true),
              _buildTextField(_fatherNameController, "Father's Name", Icons.family_restroom),
              Row(
                children: [
                   Expanded(child: _buildTextField(_dobController, "Date of Birth", Icons.calendar_today, readOnly: true, onTap: _selectDate)),
                   const SizedBox(width: 12),
                   Expanded(child: _buildGenderDropdown()),
                ],
              ),
              _buildTextField(_occupationController, "Occupation", Icons.work_outline),
              _buildTextField(_maritalStatusController, "Marital Status", Icons.favorite_border),
              _buildTextField(_natController, "Nationality", Icons.flag_outlined),

              const SizedBox(height: 24),
              _buildSectionTitle("Professional Details"),
              _buildTextField(_appNoController, "Application No", Icons.assignment_outlined),
              _buildTextField(_primaryProfController, "Primary Profession", Icons.work),
              _buildTextField(_qualController, "Qualification", Icons.school_outlined),
              _buildTextField(_branchCodeController, "Branch Code", Icons.account_tree_outlined),
              _buildTextField(_branchLocController, "Branch Location", Icons.location_city_outlined),
              _buildTextField(_headOfficeController, "Head Office", Icons.business_outlined),

              const SizedBox(height: 24),
              _buildSectionTitle("Contact Details"),
              _buildTextField(
                _emailController,
                hasRegisteredEmail ? "Registered Email (OTP sent here)" : "Email Address",
                Icons.email_outlined,
                keyboardType: TextInputType.emailAddress,
                readOnly: hasRegisteredEmail,
                isRequired: true,
              ),
              _buildTextField(_phoneController, "Phone Number", Icons.phone_outlined, keyboardType: TextInputType.phone, isRequired: true),
              _buildTextField(_addressController, "Full Address", Icons.home_outlined, maxLines: 2),
              Row(
                children: [
                   Expanded(child: _buildTextField(_cityController, "City", Icons.location_city_outlined)),
                   const SizedBox(width: 12),
                   Expanded(child: _buildTextField(_stateController, "State", Icons.map_outlined)),
                ],
              ),
              _buildTextField(_pincodeController, "Pincode", Icons.pin_drop_outlined, keyboardType: TextInputType.number),

              const SizedBox(height: 24),
              _buildSectionTitle("KYC Details"),
              _buildTextField(_aadhaarController, "Aadhaar Number", Icons.credit_card, keyboardType: TextInputType.number),
              _buildTextField(_panController, "PAN Number", Icons.credit_card_outlined),

              const SizedBox(height: 24),
              _buildSectionTitle("Bank Details"),
              _buildTextField(_bankNameController, "Bank Name", Icons.account_balance),
              _buildTextField(_accNumberController, "Account Number", Icons.numbers, keyboardType: TextInputType.number),
              _buildTextField(_ifscController, "IFSC Code", Icons.tag),

              const SizedBox(height: 24),
              _buildSectionTitle("Nominee Details"),
              _buildTextField(_nomineeNameController, "Nominee Name", Icons.person_add_outlined),
              _buildTextField(_relationshipController, "Relationship", Icons.handshake_outlined),
              _buildTextField(_nomineePhoneController, "Nominee Age", Icons.phone, keyboardType: TextInputType.phone),

              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _buildSectionTitle("Reference Person"),
                  TextButton.icon(
                    onPressed: _addReferenceField,
                    icon: Icon(Icons.add_circle_outline, size: 18, color: primaryBlue),
                    label: Text(
                      "Add Reference",
                      style: GoogleFonts.montserrat(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: primaryBlue,
                      ),
                    ),
                  ),
                ],
              ),
              ..._refControllers.asMap().entries.map((entry) {
                final idx = entry.key;
                final rc = entry.value;
                return Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Theme.of(context).cardColor,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.getBorderColor(context)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Reference ${idx + 1}',
                            style: GoogleFonts.montserrat(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: primaryBlue,
                            ),
                          ),
                          if (_refControllers.length > 1)
                            IconButton(
                              icon: const Icon(Icons.delete_outline, color: Colors.red, size: 20),
                              onPressed: () => _removeReferenceField(idx),
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _buildTextField(rc.name, "Reference Name", Icons.person_outline),
                      _buildTextField(rc.contact, "Contact Number", Icons.phone_outlined, keyboardType: TextInputType.phone),
                      _buildTextField(rc.relationship, "Relationship", Icons.handshake_outlined),
                      _buildTextField(rc.address, "Address", Icons.home_outlined, maxLines: 2),
                    ],
                  ),
                );
              }),

              const SizedBox(height: 24),
              _buildSectionTitle("Key Documents"),
              _buildDocumentUploadBox("Aadhar Card (Front)", 'aadhar_front', _aadharFront, widget.profile.addressCardFrontPhoto, primaryBlue),
              _buildDocumentUploadBox("Aadhar Card (Back)", 'aadhar_back', _aadharBack, widget.profile.addressCardBackPhoto, primaryBlue),
              _buildDocumentUploadBox("PAN Card (Front)", 'pan', _panPhoto, widget.profile.panCardPhoto, primaryBlue),
              _buildDocumentUploadBox("Bank Passbook", 'pan_back', _panBackPhoto, widget.profile.panCardBackPhoto, primaryBlue),

              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12, top: 4),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(
          title.toUpperCase(),
          style: GoogleFonts.montserrat(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: Colors.grey[500],
            letterSpacing: 1.1,
          ),
        ),
      ),
    );
  }

  Widget _buildTextField(
    TextEditingController controller,
    String label,
    IconData icon, {
    TextInputType keyboardType = TextInputType.text,
    bool readOnly = false,
    bool isRequired = false,
    VoidCallback? onTap,
    int maxLines = 1,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        readOnly: readOnly,
        onTap: onTap,
        maxLines: maxLines,
        style: GoogleFonts.montserrat(
          fontSize: 14,
          fontWeight: FontWeight.w500,
          color: readOnly ? Colors.grey : null,
        ),
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon, size: 20),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
        validator: isRequired
            ? (value) => value == null || value.trim().isEmpty ? 'Required' : null
            : null,
      ),
    );
  }

  Widget _buildDocumentUploadBox(String title, String type, File? file, String url, Color primaryBlue) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: GoogleFonts.montserrat(fontSize: 12, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          GestureDetector(
            onTap: () => _pickDocument(type),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 20),
              decoration: BoxDecoration(
                color: (file != null || url.isNotEmpty) ? primaryBlue.withOpacity(0.1) : Colors.transparent,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: (file != null || url.isNotEmpty) ? primaryBlue.withOpacity(0.5) : Colors.grey.withOpacity(0.3)),
              ),
              child: Column(
                children: [
                  Icon(
                    (file != null || url.isNotEmpty) ? Icons.check_circle : Icons.upload_file,
                    color: (file != null || url.isNotEmpty) ? primaryBlue : Colors.grey,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    file != null
                        ? 'New File Attached'
                        : (url.isNotEmpty ? 'Document Uploaded (Tap to update)' : 'Tap to Upload'),
                    style: GoogleFonts.montserrat(
                      color: (file != null || url.isNotEmpty) ? primaryBlue : Colors.grey,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGenderDropdown() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: DropdownButtonFormField<String>(
        initialValue: _selectedGender,
        decoration: InputDecoration(
          labelText: "Gender",
          prefixIcon: const Icon(Icons.wc, size: 20),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
        items: ['Male', 'Female', 'Other'].map((String gender) {
          return DropdownMenuItem(value: gender, child: Text(gender, style: GoogleFonts.montserrat(fontSize: 14)));
        }).toList(),
        onChanged: (val) => setState(() => _selectedGender = val!),
      ),
    );
  }

  Widget _buildReadOnlyBanner(Color primaryBlue, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: primaryBlue.withOpacity(0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: primaryBlue.withOpacity(0.1)),
      ),
      child: Row(
        children: [
          Icon(Icons.info_outline, size: 20, color: primaryBlue),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              "Advisor ID (${widget.profile.advisorCode}) and Leader details cannot be edited. An OTP will be sent to your registered email to verify changes.",
              style: GoogleFonts.montserrat(fontSize: 11, color: primaryBlue, fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomButton(AdvisorProfileProvider provider) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, -5))],
      ),
      child: SafeArea(
        child: SizedBox(
          width: double.infinity,
          height: 50,
          child: ElevatedButton(
            onPressed: provider.isSaving ? null : _handleUpdate,
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).primaryColor,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: provider.isSaving
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                : Text('Update Profile', style: GoogleFonts.montserrat(fontWeight: FontWeight.bold, color: Colors.white)),
          ),
        ),
      ),
    );
  }

  String? _buildReferencePersonJson() {
    final List<Map<String, String>> refs = [];
    for (final rc in _refControllers) {
      final name = rc.name.text.trim();
      final contact = rc.contact.text.trim();
      final rel = rc.relationship.text.trim();
      final addr = rc.address.text.trim();
      if (name.isNotEmpty || contact.isNotEmpty || rel.isNotEmpty || addr.isNotEmpty) {
        refs.add({
          'name': name,
          'contact_number': contact,
          'relationship': rel,
          'address': addr,
        });
      }
    }
    if (refs.isEmpty) return null;
    return jsonEncode(refs);
  }

  Future<void> _handleUpdate() async {
    if (!_formKey.currentState!.validate()) return;

    final registeredEmail = _emailController.text.trim();
    final provider = context.read<AdvisorProfileProvider>();

    final otpSent = await provider.requestProfileUpdateOtp(registeredEmail);
    if (!mounted) return;

    if (!otpSent) {
      UIHelper.showError(
        context,
        provider.errorMessage ?? 'Failed to send OTP. Please try again.',
      );
      return;
    }

    UIHelper.showSuccess(
      context,
      provider.successMessage ?? 'OTP has been sent to your registered email.',
    );

    final updated = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => AdvisorProfileOtpScreen(
          advisorId: widget.profile.id,
          advisorCode: widget.profile.advisorCode,
          registeredEmail: registeredEmail,
          fullName: _nameController.text.trim(),
          phone: _phoneController.text.trim(),
          fatherName: _fatherNameController.text.trim(),
          dob: _dobController.text.trim(),
          gender: _selectedGender,
          occupation: _occupationController.text.trim(),
          maritalStatus: _maritalStatusController.text.trim(),
          nationality: _natController.text.trim(),
          applicationNumber: _appNoController.text.trim(),
          primaryProfession: _primaryProfController.text.trim(),
          qualification: _qualController.text.trim(),
          branchCode: _branchCodeController.text.trim(),
          branchLocation: _branchLocController.text.trim(),
          headOffice: _headOfficeController.text.trim(),
          address: _addressController.text.trim(),
          city: _cityController.text.trim(),
          state: _stateController.text.trim(),
          pincode: _pincodeController.text.trim(),
          aadhaar: _aadhaarController.text.trim(),
          pan: _panController.text.trim(),
          bankName: _bankNameController.text.trim(),
          accNumber: _accNumberController.text.trim(),
          ifsc: _ifscController.text.trim(),
          nomineeName: _nomineeNameController.text.trim(),
          nomineePhone: _nomineePhoneController.text.trim(),
          relationship: _relationshipController.text.trim(),
          referencePerson: _buildReferencePersonJson(),
          aadharFront: _aadharFront,
          aadharBack: _aadharBack,
          panPhoto: _panPhoto,
          panBackPhoto: _panBackPhoto,
          profilePhoto: _profileImage,
        ),
      ),
    );

    if (updated == true && mounted) {
      Navigator.pop(context, true);
    }
  }
}

