import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/app_widgets.dart';
import '../providers/appointment_provider.dart';
import '../../../shared/models/user_model.dart';
import '../../../core/errors/app_exception.dart';
import '../../home/services/public_service.dart';

class BookAppointmentScreen extends StatefulWidget {
  final String? preselectedBusinessId;
  final bool hideAppBar;

  const BookAppointmentScreen({
    super.key,
    this.preselectedBusinessId,
    this.hideAppBar = false,
  });

  @override
  State<BookAppointmentScreen> createState() => _BookAppointmentScreenState();
}

class _BookAppointmentScreenState extends State<BookAppointmentScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _notesController = TextEditingController();
  
  DateTime _selectedDate = DateTime.now();
  TimeOfDay _selectedTime = TimeOfDay.now();
  bool _isLoading = false;
  bool _isLoadingBusinesses = true;
  List<UserModel> _businesses = [];
  String? _selectedBusinessId;
  int _currentStep = 0;

  @override
  void initState() {
    super.initState();
    _loadBusinesses();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _loadBusinesses() async {
    try {
      setState(() => _isLoadingBusinesses = true);

      final businesses = await PublicService.fetchBusinesses();

      if (!mounted) return;
      setState(() {
        _businesses = businesses;
        _isLoadingBusinesses = false;
        // İlk işletmeyi varsayılan olarak seç
        if (_businesses.isNotEmpty) {
          _selectedBusinessId = widget.preselectedBusinessId != null &&
                  _businesses.any((b) => b.id == widget.preselectedBusinessId)
              ? widget.preselectedBusinessId
              : _businesses.first.id;
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoadingBusinesses = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppErrors.message(e, fallback: 'İşletmeler yüklenirken hata oluştu'),
          ),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: Theme.of(context).primaryColor,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  Future<void> _selectTime(BuildContext context) async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime,
    );
    if (picked != null && picked != _selectedTime) {
      setState(() {
        _selectedTime = picked;
      });
    }
  }

  Future<void> _saveAppointment() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      // TimeOfDay'i DateTime'a dönüştür
      final appointmentDateTime = DateTime(
        _selectedDate.year,
        _selectedDate.month,
        _selectedDate.day,
        _selectedTime.hour,
        _selectedTime.minute,
      );

      if (_selectedBusinessId == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Lütfen bir işletme seçin'), backgroundColor: Colors.red),
        );
        setState(() => _isLoading = false);
        return;
      }

      await Provider.of<AppointmentProvider>(context, listen: false).addAppointment(
        customerName: _nameController.text,
        customerPhone: _phoneController.text,
        businessId: _selectedBusinessId!,
        customerEmail: _emailController.text.isNotEmpty ? _emailController.text : null,
        date: _selectedDate,
        time: appointmentDateTime,
        notes: _notesController.text.isNotEmpty ? _notesController.text : null,
      );

      if (mounted) {
        // Seçilen işletme bilgisini al
        final selectedBusiness = _businesses.firstWhere(
          (b) => b.id == _selectedBusinessId,
          orElse: () => _businesses.first,
        );
        
        // Başarı dialog'u göster
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) => AlertDialog(
            title: const Row(
              children: [
                Icon(Icons.check_circle, color: Colors.green, size: 32),
                SizedBox(width: 8),
                Text('Gönderildi'),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Randevunuz başarıyla oluşturuldu!',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                const SizedBox(height: 16),
                _buildInfoRow('İşletme', selectedBusiness.businessName ?? selectedBusiness.name),
                _buildInfoRow('Müşteri', _nameController.text),
                _buildInfoRow('Telefon', _phoneController.text),
                if (_emailController.text.isNotEmpty)
                  _buildInfoRow('E-posta', _emailController.text),
                _buildInfoRow(
                  'Tarih',
                  DateFormat('d MMMM yyyy', 'tr_TR').format(_selectedDate),
                ),
                _buildInfoRow('Saat', _selectedTime.format(context)),
                if (_notesController.text.isNotEmpty)
                  _buildInfoRow('Not', _notesController.text),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.of(context).pop(); // Dialog'u kapat
                  Navigator.of(context).pop(); // Randevu sayfasını kapat
                },
                child: const Text('Tamam'),
              ),
            ],
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppErrors.message(e, fallback: 'Randevu eklenemedi'),
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _nextStep() {
    FocusScope.of(context).unfocus();
    if (_currentStep == 0) {
      if (!_formKey.currentState!.validate()) return;
      if (_selectedBusinessId == null) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Lütfen bir işletme seçin'), backgroundColor: Colors.red));
        return;
      }
    }
    if (_currentStep < 3) {
      setState(() => _currentStep++);
    }
  }

  void _previousStep() {
    FocusScope.of(context).unfocus();
    if (_currentStep > 0) {
      setState(() => _currentStep--);
    }
  }

  @override
  Widget build(BuildContext context) {
    final body = SingleChildScrollView(
      padding: const EdgeInsets.all(24.0),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildHeader(),
            const SizedBox(height: 24),
            _buildCustomStepper(),
            const SizedBox(height: 32),
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0x1AC4C6CF)),
                boxShadow: const [BoxShadow(color: Color(0x05000000), blurRadius: 20, offset: Offset(0, 4))],
              ),
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_currentStep == 0) _buildStep1(),
                  if (_currentStep == 1) _buildStep2(),
                  if (_currentStep == 2) _buildStep3(),
                  if (_currentStep == 3) _buildStep4(),
                  
                  const SizedBox(height: 32),
                  // Navigation Buttons
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      if (_currentStep > 0)
                        TextButton.icon(
                          onPressed: _previousStep,
                          icon: const Icon(Icons.arrow_back, color: AppTheme.textSecondary),
                          label: const Text('Geri', style: TextStyle(color: AppTheme.textSecondary, fontWeight: FontWeight.bold)),
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                            backgroundColor: AppTheme.surfaceContainerLowest,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                              side: const BorderSide(color: Color(0x1AC4C6CF)),
                            ),
                          ),
                        )
                      else
                        const SizedBox(),

                      if (_currentStep < 3)
                        ElevatedButton(
                          onPressed: _nextStep,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.primaryColor,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 16),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            elevation: 0,
                          ),
                          child: const Text('İleri', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                        )
                      else
                        ElevatedButton.icon(
                          onPressed: _isLoading ? null : _saveAppointment,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.primaryColor,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 16),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            elevation: 0,
                          ),
                          icon: _isLoading ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) : const Icon(Icons.check_circle),
                          label: Text(_isLoading ? 'Kaydediliyor...' : 'Randevuyu Kaydet', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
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

    if (widget.hideAppBar) {
      return Scaffold(backgroundColor: AppTheme.backgroundColor, body: body);
    }
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text('Randevu Al', style: TextStyle(color: AppTheme.textPrimary, fontWeight: FontWeight.w600, fontSize: 18)),
      ),
      body: body,
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0x1AC4C6CF)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.primaryColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(Icons.calendar_month, color: AppTheme.primaryColor, size: 32),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Randevu Al', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: AppTheme.textPrimary)),
                const SizedBox(height: 4),
                const Text('Aşağıdaki bilgileri doldurarak randevu talebinizi oluşturun.', style: TextStyle(color: AppTheme.textSecondary, fontSize: 14)),
              ],
            ),
          ),
          // Placeholder for the illustration on the right
          if (MediaQuery.of(context).size.width > 600)
            const Icon(Icons.edit_calendar, size: 64, color: AppTheme.primaryColor),
        ],
      ),
    );
  }

  Widget _buildCustomStepper() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0x1AC4C6CF)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildStepIndicator(0, 'Bilgileriniz', 'Kişisel bilgilerinizi girin'),
          _buildStepDivider(0),
          _buildStepIndicator(1, 'Zamanlama', 'Tarih ve saat seçin'),
          _buildStepDivider(1),
          _buildStepIndicator(2, 'Notlar', 'Not ekleyin (İsteğe bağlı)'),
          _buildStepDivider(2),
          _buildStepIndicator(3, 'Onay', 'Randevunuzu kaydedin'),
        ],
      ),
    );
  }

  Widget _buildStepDivider(int stepIndex) {
    final isCompleted = _currentStep > stepIndex;
    return Expanded(
      child: Container(
        margin: const EdgeInsets.only(top: 16),
        height: 1,
        color: isCompleted ? AppTheme.primaryColor : const Color(0x40C4C6CF), // Solid or dotted line ideally, using solid for simplicity
      ),
    );
  }

  Widget _buildStepIndicator(int stepIndex, String title, String subtitle) {
    final isActive = _currentStep == stepIndex;
    final isCompleted = _currentStep > stepIndex;
    final color = isActive || isCompleted ? AppTheme.primaryColor : const Color(0xFFE2E8F0);
    final textColor = isActive || isCompleted ? Colors.white : const Color(0xFF64748B);

    return Expanded(
      flex: 2,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: isCompleted
                ? const Icon(Icons.check, color: Colors.white, size: 18)
                : Text('${stepIndex + 1}', style: TextStyle(color: textColor, fontWeight: FontWeight.bold)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: TextStyle(fontWeight: FontWeight.bold, color: isActive ? AppTheme.primaryColor : AppTheme.textPrimary, fontSize: 14)),
                const SizedBox(height: 2),
                Text(subtitle, style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // --- Step 1 ---
  Widget _buildStep1() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle(Icons.person, 'Müşteri Bilgileri', 'Randevu organizasyonu için gerekli bilgiler.'),
        const SizedBox(height: 20),
        _buildInputField('Müşteri Adı Soyadı', 'Adınızı ve soyadınızı giriniz', Icons.person, _nameController, isRequired: true),
        const SizedBox(height: 16),
        _buildInputField('Telefon Numarası', '5XX XXX XX XX', Icons.phone, _phoneController, isRequired: true, keyboardType: TextInputType.phone),
        const SizedBox(height: 16),
        _buildInputField('E-posta (İsteğe bağlı)', 'ornek@mail.com', Icons.email, _emailController, keyboardType: TextInputType.emailAddress),
        const SizedBox(height: 32),
        _buildSectionTitle(Icons.business, 'İşletme Seçimi', 'Randevu almak istediğiniz işletmeyi seçin.'),
        const SizedBox(height: 20),
        _isLoadingBusinesses
            ? const Center(child: CircularProgressIndicator())
            : DropdownButtonFormField<String>(
                value: _selectedBusinessId,
                decoration: InputDecoration(
                  labelText: 'İşletme Seçin',
                  filled: true,
                  fillColor: AppTheme.backgroundColor,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0x1AC4C6CF))),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0x1AC4C6CF))),
                ),
                items: _businesses.map((b) => DropdownMenuItem(value: b.id, child: Text(b.businessName ?? b.name))).toList(),
                onChanged: (val) => setState(() => _selectedBusinessId = val),
              ),
      ],
    );
  }

  // --- Step 2 ---
  Widget _buildStep2() {
    final dateStr = DateFormat('d MMMM yyyy', 'tr_TR').format(_selectedDate);
    final dayStr = DateFormat('EEEE', 'tr_TR').format(_selectedDate);
    final timeStr = _selectedTime.format(context);
    final amPm = _selectedTime.period == DayPeriod.am ? 'Öğleden önce' : 'Öğleden sonra';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle(Icons.schedule, 'Zamanlama', 'Size uygun tarih ve saati seçin.', color: Colors.green),
        const SizedBox(height: 24),
        Row(
          children: [
            Expanded(
              child: GestureDetector(
                onTap: () => _selectDate(context),
                child: Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppTheme.primaryColor.withValues(alpha: 0.3)),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(color: AppTheme.primaryColor.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10)),
                        child: const Icon(Icons.calendar_today, color: AppTheme.primaryColor),
                      ),
                      const SizedBox(width: 16),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Tarih', style: TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
                          Text(dateStr, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppTheme.textPrimary)),
                          Text(dayStr, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 13)),
                        ],
                      )
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: GestureDetector(
                onTap: () => _selectTime(context),
                child: Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppTheme.primaryColor.withValues(alpha: 0.3)),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(color: AppTheme.primaryColor.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10)),
                        child: const Icon(Icons.access_time, color: AppTheme.primaryColor),
                      ),
                      const SizedBox(width: 16),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Saat', style: TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
                          Text(timeStr, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppTheme.textPrimary)),
                          Text(amPm, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 13)),
                        ],
                      )
                    ],
                  ),
                ),
              ),
            ),
          ],
        )
      ],
    );
  }

  // --- Step 3 ---
  Widget _buildStep3() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle(Icons.chat_bubble_outline, 'Notlar (İsteğe bağlı)', 'Randevu ile ilgili eklemek istediğiniz notları buraya yazabilirsiniz.', color: Colors.indigo),
        const SizedBox(height: 20),
        TextFormField(
          controller: _notesController,
          maxLines: 5,
          maxLength: 250,
          decoration: InputDecoration(
            hintText: 'Randevu notunuz...',
            filled: true,
            fillColor: AppTheme.backgroundColor,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0x1AC4C6CF))),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0x1AC4C6CF))),
          ),
        ),
      ],
    );
  }

  // --- Step 4 ---
  Widget _buildStep4() {
    final selectedBusiness = _businesses.firstWhere((b) => b.id == _selectedBusinessId, orElse: () => _businesses.first);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle(Icons.check_circle_outline, 'Onay ve Özet', 'Girdiğiniz bilgileri kontrol edin.'),
        const SizedBox(height: 20),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppTheme.backgroundColor,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0x1AC4C6CF)),
          ),
          child: Column(
            children: [
              _buildSummaryRow('İşletme', selectedBusiness.businessName ?? selectedBusiness.name),
              const Divider(height: 24),
              _buildSummaryRow('Müşteri Adı', _nameController.text),
              const Divider(height: 24),
              _buildSummaryRow('Telefon', _phoneController.text),
              const Divider(height: 24),
              _buildSummaryRow('Tarih ve Saat', '${DateFormat('d MMMM yyyy').format(_selectedDate)} - ${_selectedTime.format(context)}'),
            ],
          ),
        ),
        const SizedBox(height: 24),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppTheme.primaryColor.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppTheme.primaryColor.withValues(alpha: 0.3)),
          ),
          child: Row(
            children: [
              const Icon(Icons.info, color: AppTheme.primaryColor),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Bilgilendirme', style: TextStyle(fontWeight: FontWeight.bold, color: AppTheme.primaryColor)),
                    const SizedBox(height: 2),
                    const Text('Randevu talebiniz işletme tarafından değerlendirildikten sonra tarafınıza dönüş yapılacaktır.', style: TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSummaryRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(flex: 2, child: Text(label, style: const TextStyle(color: AppTheme.textSecondary))),
        Expanded(flex: 3, child: Text(value, style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.textPrimary))),
      ],
    );
  }

  Widget _buildSectionTitle(IconData icon, String title, String subtitle, {Color color = AppTheme.primaryColor}) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8)),
          child: Icon(icon, color: color, size: 20),
        ),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            Text(subtitle, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
          ],
        )
      ],
    );
  }

  Widget _buildInputField(String label, String hint, IconData icon, TextEditingController controller, {bool isRequired = false, TextInputType? keyboardType}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppTheme.textPrimary)),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          validator: isRequired ? (value) => value == null || value.isEmpty ? 'Bu alan zorunludur' : null : null,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(color: AppTheme.outline),
            filled: true,
            fillColor: AppTheme.backgroundColor,
            prefixIcon: Padding(
              padding: const EdgeInsets.all(12.0),
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: AppTheme.primaryColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Icon(icon, color: AppTheme.primaryColor, size: 18),
              ),
            ),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0x1AC4C6CF))),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0x1AC4C6CF))),
          ),
        ),
      ],
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 80,
            child: Text(
              '$label:',
              style: const TextStyle(fontWeight: FontWeight.w600, color: Colors.grey),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }
}
