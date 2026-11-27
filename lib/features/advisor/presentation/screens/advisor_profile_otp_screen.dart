import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/ui_helper.dart';
import '../providers/advisor_profile_provider.dart';

class AdvisorProfileOtpScreen extends StatefulWidget {
  final String advisorId;
  final String advisorCode;
  final String registeredEmail;
  final String fullName;
  final String phone;
  final String fatherName;
  final String dob;
  final String gender;
  final String occupation;
  final String maritalStatus;
  final String nationality;
  final String applicationNumber;
  final String primaryProfession;
  final String qualification;
  final String branchCode;
  final String branchLocation;
  final String headOffice;
  final String address;
  final String city;
  final String state;
  final String pincode;
  final String aadhaar;
  final String pan;
  final String bankName;
  final String accNumber;
  final String ifsc;
  final String nomineeName;
  final String nomineePhone;
  final String relationship;
  final String? referencePerson;
  final File? aadharFront;
  final File? aadharBack;
  final File? panPhoto;
  final File? panBackPhoto;
  final File? profilePhoto;

  const AdvisorProfileOtpScreen({
    super.key,
    required this.advisorId,
    required this.advisorCode,
    required this.registeredEmail,
    required this.fullName,
    required this.phone,
    required this.fatherName,
    required this.dob,
    required this.gender,
    required this.occupation,
    required this.maritalStatus,
    required this.nationality,
    required this.applicationNumber,
    required this.primaryProfession,
    required this.qualification,
    required this.branchCode,
    required this.branchLocation,
    required this.headOffice,
    required this.address,
    required this.city,
    required this.state,
    required this.pincode,
    required this.aadhaar,
    required this.pan,
    required this.bankName,
    required this.accNumber,
    required this.ifsc,
    required this.nomineeName,
    required this.nomineePhone,
    required this.relationship,
    this.referencePerson,
    this.aadharFront,
    this.aadharBack,
    this.panPhoto,
    this.panBackPhoto,
    this.profilePhoto,
  });

  @override
  State<AdvisorProfileOtpScreen> createState() => _AdvisorProfileOtpScreenState();
}

class _AdvisorProfileOtpScreenState extends State<AdvisorProfileOtpScreen> {
  final _formKey = GlobalKey<FormState>();
  final _otpController = TextEditingController();
  int _resendSeconds = 60;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _startResendTimer();
  }

  void _startResendTimer() {
    _timer?.cancel();
    setState(() => _resendSeconds = 60);
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_resendSeconds <= 1) {
        timer.cancel();
        setState(() => _resendSeconds = 0);
      } else {
        setState(() => _resendSeconds--);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _otpController.dispose();
    super.dispose();
  }

  Future<void> _resendOtp() async {
    if (_resendSeconds > 0) return;
    final provider = context.read<AdvisorProfileProvider>();
    final sent = await provider.requestProfileUpdateOtp(widget.registeredEmail);
    if (!mounted) return;
    if (sent) {
      UIHelper.showSuccess(
        context,
        provider.successMessage ?? 'OTP resent to ${widget.registeredEmail}',
      );
      _startResendTimer();
    } else {
      UIHelper.showError(
        context,
        provider.errorMessage ?? 'Failed to resend OTP. Please try again.',
      );
    }
  }

  Future<void> _verifyAndSave() async {
    if (!_formKey.currentState!.validate()) return;
    final otp = _otpController.text.trim();
    final provider = context.read<AdvisorProfileProvider>();

    final success = await provider.verifyAndUpdateProfile(
      id: widget.advisorId,
      advisorCode: widget.advisorCode,
      email: widget.registeredEmail,
      otp: otp,
      fullName: widget.fullName,
      phone: widget.phone,
      fatherName: widget.fatherName,
      dob: widget.dob,
      gender: widget.gender,
      nomineeName: widget.nomineeName,
      nomineePhone: widget.nomineePhone,
      relationship: widget.relationship,
      occupation: widget.occupation,
      aadhaar: widget.aadhaar,
      pan: widget.pan,
      bankName: widget.bankName,
      accNumber: widget.accNumber,
      ifsc: widget.ifsc,
      address: widget.address,
      city: widget.city,
      state: widget.state,
      pincode: widget.pincode,
      applicationNumber: widget.applicationNumber,
      maritalStatus: widget.maritalStatus,
      branchCode: widget.branchCode,
      branchLocation: widget.branchLocation,
      headOffice: widget.headOffice,
      primaryProfession: widget.primaryProfession,
      qualification: widget.qualification,
      nationality: widget.nationality,
      referencePerson: widget.referencePerson,
      aadharFront: widget.aadharFront,
      aadharBack: widget.aadharBack,
      panPhoto: widget.panPhoto,
      panBackPhoto: widget.panBackPhoto,
      profilePhoto: widget.profilePhoto,
    );

    if (!mounted) return;
    if (success) {
      UIHelper.showSuccess(
        context,
        provider.successMessage ?? 'OTP verified and profile updated successfully.',
      );
      Navigator.pop(context, true);
    } else {
      UIHelper.showError(
        context,
        provider.errorMessage ?? 'OTP verification failed. Please check the code and try again.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final primaryBlue = AppColors.getPrimaryBlue(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = Theme.of(context).textTheme.bodyLarge?.color;
    final secondaryTextColor = Theme.of(context).textTheme.bodySmall?.color;
    final provider = context.watch<AdvisorProfileProvider>();

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          'Verify OTP',
          style: GoogleFonts.montserrat(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        centerTitle: true,
        elevation: 0,
        backgroundColor: isDark ? Theme.of(context).cardColor : primaryBlue,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 20, color: Colors.white),
          onPressed: provider.isSaving ? null : () => Navigator.pop(context, false),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const SizedBox(height: 20),
                Container(
                  width: 84,
                  height: 84,
                  decoration: BoxDecoration(
                    color: primaryBlue.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.mark_email_read_outlined,
                    size: 42,
                    color: primaryBlue,
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'Email Verification',
                  style: GoogleFonts.montserrat(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: textColor,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Enter the 6-digit OTP sent to your registered email address to confirm your profile updates.',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.montserrat(
                    fontSize: 13,
                    color: secondaryTextColor,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: primaryBlue.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.email_outlined, size: 16, color: primaryBlue),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          widget.registeredEmail,
                          style: GoogleFonts.montserrat(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: primaryBlue,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 32),
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Theme.of(context).cardColor,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.getBorderColor(context)),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(isDark ? 0.2 : 0.04),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'ENTER 6-DIGIT OTP',
                        style: GoogleFonts.montserrat(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: Colors.grey,
                          letterSpacing: 1.1,
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _otpController,
                        keyboardType: TextInputType.number,
                        maxLength: 6,
                        autofocus: true,
                        textAlign: TextAlign.center,
                        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                        style: GoogleFonts.montserrat(
                          fontSize: 26,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 10,
                          color: textColor,
                        ),
                        decoration: InputDecoration(
                          counterText: '',
                          hintText: '••••••',
                          hintStyle: GoogleFonts.montserrat(
                            fontSize: 24,
                            letterSpacing: 10,
                            color: Colors.grey.withOpacity(0.5),
                          ),
                          filled: true,
                          fillColor: isDark
                              ? Colors.white.withOpacity(0.05)
                              : Colors.grey.withOpacity(0.06),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(color: AppColors.getBorderColor(context)),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(color: AppColors.getBorderColor(context)),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(color: primaryBlue, width: 1.8),
                          ),
                          contentPadding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
                        ),
                        validator: (value) {
                          final v = value?.trim() ?? '';
                          if (v.isEmpty) return 'Please enter the OTP';
                          if (v.length < 4) return 'Please enter a valid OTP';
                          return null;
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: provider.isSaving ? null : _verifyAndSave,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primaryBlue,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      elevation: 0,
                    ),
                    child: provider.isSaving
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2.5,
                            ),
                          )
                        : Text(
                            'Verify & Update Profile',
                            style: GoogleFonts.montserrat(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      "Didn't receive the OTP? ",
                      style: GoogleFonts.montserrat(
                        fontSize: 13,
                        color: secondaryTextColor,
                      ),
                    ),
                    TextButton(
                      onPressed: (_resendSeconds > 0 || provider.isSaving) ? null : _resendOtp,
                      child: Text(
                        _resendSeconds > 0 ? 'Resend in ${_resendSeconds}s' : 'Resend OTP',
                        style: GoogleFonts.montserrat(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: _resendSeconds > 0 ? Colors.grey : primaryBlue,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
