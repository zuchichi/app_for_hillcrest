import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../theme/app_theme.dart';
import '../data/translations.dart';
import '../services/ride_service.dart';
import '../services/auth_service.dart';
import '../models/ride_request.dart';

class RequestManageRidePage extends StatefulWidget {
  final RideRequest? rideToEdit;
  const RequestManageRidePage({super.key, this.rideToEdit});

  @override
  State<RequestManageRidePage> createState() => _RequestManageRidePageState();
}

class _RequestManageRidePageState extends State<RequestManageRidePage> {
  final _formKey = GlobalKey<FormState>();
  final _dateController = TextEditingController();
  final _pickupTimeController = TextEditingController();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _fromController = TextEditingController();
  final _toController = TextEditingController();
  final _reasonController = TextEditingController();
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    if (widget.rideToEdit != null) {
      final ride = widget.rideToEdit!;
      _dateController.text = ride.dateLabel;
      _pickupTimeController.text = ride.pickupTime;
      _nameController.text = ride.participantName;
      _phoneController.text = ride.phone;
      _fromController.text = ride.fromAddress;
      _toController.text = ride.toAddress;
      _reasonController.text = ride.reason;
    }
  }

  Future<void> _selectDate() async {
    final DateTime now = DateTime.now();
    final DateTime initialDate = widget.rideToEdit?.dateTime ?? now;
    
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: initialDate.isBefore(now) ? now : initialDate,
      firstDate: now,
      lastDate: DateTime(2100),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppTheme.primaryGreen,
              onPrimary: Colors.white,
              onSurface: Colors.black87,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() {
        _dateController.text = "${picked.month}/${picked.day}/${picked.year}";
      });
    }
  }

  Future<void> _selectTime(TextEditingController controller) async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppTheme.primaryGreen,
              onPrimary: Colors.white,
              onSurface: Colors.black87,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      if (mounted) {
        setState(() {
          controller.text = picked.format(context);
        });
      }
    }
  }

  @override
  void dispose() {
    _dateController.dispose();
    _pickupTimeController.dispose();
    _nameController.dispose();
    _phoneController.dispose();
    _fromController.dispose();
    _toController.dispose();
    _reasonController.dispose();
    super.dispose();
  }

  Future<void> _handleSubmit() async {
    if (_formKey.currentState!.validate()) {
      setState(() => _isSubmitting = true);
      
      final currentUser = AuthService().currentUser;
      
      final ride = RideRequest(
        id: widget.rideToEdit?.id ?? '', 
        participantName: _nameController.text,
        dateLabel: _dateController.text,
        pickupTime: _pickupTimeController.text,
        fromAddress: _fromController.text,
        toAddress: _toController.text,
        phone: _phoneController.text,
        reason: _reasonController.text,
        status: widget.rideToEdit?.status ?? RideStatus.unassigned,
        requesterUid: widget.rideToEdit?.requesterUid ?? currentUser?.uid,
        driverName: widget.rideToEdit?.driverName,
        driverPhone: widget.rideToEdit?.driverPhone,
        departureLocation: widget.rideToEdit?.departureLocation ?? LatLng(
          39.3708 + (DateTime.now().millisecond % 100) / 10000, 
          -94.7816 + (DateTime.now().second % 100) / 10000
        ),
        arrivalLocation: widget.rideToEdit?.arrivalLocation ?? LatLng(
          39.3750 + (DateTime.now().millisecond % 100) / 10000, 
          -94.7850 + (DateTime.now().second % 100) / 10000
        ),
      );

      if (widget.rideToEdit != null) {
        await RideService().updateRide(widget.rideToEdit!.id, ride);
      } else {
        await RideService().requestRide(ride);
      }
      
      setState(() => _isSubmitting = false);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(widget.rideToEdit != null 
                ? TranslationService.translate('ride_updated_success') 
                : TranslationService.translate('ride_submitted')),
            behavior: SnackBarBehavior.floating,
            backgroundColor: AppTheme.primaryGreen,
          ),
        );
        // Return true to indicate success (triggers confetti in dashboard)
        Navigator.pop(context, true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isEditing = widget.rideToEdit != null;

    return ValueListenableBuilder(
      valueListenable: TranslationService.currentLanguage,
      builder: (context, lang, _) {
        return Scaffold(
          backgroundColor: AppTheme.background,
          body: SafeArea(
            child: RefreshIndicator(
              onRefresh: () async {
                await Future.delayed(const Duration(milliseconds: 800));
              },
              color: AppTheme.primaryGreen,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(
                  parent: BouncingScrollPhysics(),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 20, 24, 8),
                      child: Row(
                        children: [
                          IconButton(
                            onPressed: () => Navigator.pop(context),
                            icon: const Icon(Icons.arrow_back_ios_new, size: 20),
                            style: IconButton.styleFrom(
                              backgroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Text(
                              isEditing ? TranslationService.translate('edit_ride_title') : TranslationService.translate('request_ride_title'),
                              style: const TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.w800,
                                color: Colors.black87,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),

                    Padding(
                      padding: const EdgeInsets.all(24.0),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          children: [
                            _buildFormSection(
                              title: TranslationService.translate('personal_details'),
                              children: [
                                _buildModernField(
                                  label: TranslationService.translate('full_name'),
                                  controller: _nameController,
                                  icon: Icons.person_outline,
                                ),
                                const SizedBox(height: 16),
                                _buildModernField(
                                  label: TranslationService.translate('phone_number'),
                                  controller: _phoneController,
                                  icon: Icons.phone_outlined,
                                  keyboardType: TextInputType.phone,
                                  formatters: [
                                    FilteringTextInputFormatter.digitsOnly,
                                    LengthLimitingTextInputFormatter(10), // Limit to 10 digits
                                    _PhoneNumberFormatter(),
                                  ],
                                  validator: (value) {
                                    if (value == null || value.isEmpty) return 'Required';
                                    if (value.length < 12) return 'Not a valid phone number';
                                    return null;
                                  },
                                ),
                              ],
                            ),
                            const SizedBox(height: 24),

                            _buildFormSection(
                              title: TranslationService.translate('ride_details'),
                              children: [
                                GestureDetector(
                                  onTap: _selectDate,
                                  child: AbsorbPointer(
                                    child: _buildModernField(
                                      label: TranslationService.translate('ride_date'),
                                      controller: _dateController,
                                      icon: Icons.calendar_today_outlined,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 16),
                                GestureDetector(
                                  onTap: () => _selectTime(_pickupTimeController),
                                  child: AbsorbPointer(
                                    child: _buildModernField(
                                      label: TranslationService.translate('pickup_time'),
                                      controller: _pickupTimeController,
                                      icon: Icons.access_time,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 16),
                                _buildModernField(
                                  label: TranslationService.translate('departure_address'),
                                  controller: _fromController,
                                  icon: Icons.circle_outlined,
                                ),
                                const SizedBox(height: 16),
                                _buildModernField(
                                  label: TranslationService.translate('arrival_address'),
                                  controller: _toController,
                                  icon: Icons.location_on_outlined,
                                ),
                              ],
                            ),
                            const SizedBox(height: 24),

                            _buildFormSection(
                              title: TranslationService.translate('preferences_label'),
                              children: [
                                _buildModernField(
                                  label: TranslationService.translate('reason_for_ride'),
                                  controller: _reasonController,
                                  icon: Icons.help_outline,
                                ),
                              ],
                            ),

                            const SizedBox(height: 40),

                            SizedBox(
                              width: double.infinity,
                              height: 56,
                              child: ElevatedButton(
                                onPressed: _isSubmitting ? null : _handleSubmit,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppTheme.primaryGreen,
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  elevation: 0,
                                ),
                                child: _isSubmitting 
                                  ? const CircularProgressIndicator(color: Colors.white)
                                  : Text(
                                      isEditing ? TranslationService.translate('save_changes') : TranslationService.translate('submit_request'),
                                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                                    ),
                              ),
                            ),
                            const SizedBox(height: 16),
                            if (!isEditing)
                              TextButton.icon(
                                onPressed: () {
                                  _formKey.currentState?.reset();
                                  _dateController.clear();
                                  _pickupTimeController.clear();
                                  _nameController.clear();
                                  _phoneController.clear();
                                  _fromController.clear();
                                  _toController.clear();
                                  _reasonController.clear();
                                },
                                icon: const Icon(Icons.refresh_rounded, color: Colors.black45),
                                label: Text(
                                  TranslationService.translate('clear_form'),
                                  style: const TextStyle(color: Colors.black45, fontWeight: FontWeight.w600),
                                ),
                              ),
                            const SizedBox(height: 24),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildFormSection({required String title, required List<Widget> children}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppTheme.primaryGreen.withValues(alpha: 0.8),
              letterSpacing: 1.1,
            ),
          ),
          const SizedBox(height: 20),
          ...children,
        ],
      ),
    );
  }

  Widget _buildModernField({
    required String label,
    required TextEditingController controller,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
    List<TextInputFormatter>? formatters,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      inputFormatters: formatters,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      validator: validator ?? (value) => (value == null || value.trim().isEmpty) ? 'Required' : null,
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: Colors.black45, fontWeight: FontWeight.w500),
        prefixIcon: Icon(icon, color: AppTheme.primaryGreen.withValues(alpha: 0.7)),
        filled: true,
        fillColor: AppTheme.background.withValues(alpha: 0.5),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppTheme.primaryGreen, width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
      ),
    );
  }
}

class _PhoneNumberFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = newValue.text;
    if (newValue.selection.baseOffset == 0) return newValue;

    final buffer = StringBuffer();
    for (int i = 0; i < text.length; i++) {
      buffer.write(text[i]);
      final nonDashIndex = i + 1;
      if (nonDashIndex % 3 == 0 && nonDashIndex != text.length && nonDashIndex < 7) {
        buffer.write('-');
      }
    }

    final string = buffer.toString();
    return newValue.copyWith(
      text: string,
      selection: TextSelection.collapsed(offset: string.length),
    );
  }
}
