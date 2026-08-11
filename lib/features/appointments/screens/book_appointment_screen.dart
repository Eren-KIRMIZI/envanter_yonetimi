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
    Key? key,
    this.preselectedBusinessId,
    this.hideAppBar = false,
  }) : super(key: key);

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

  @override
  Widget build(BuildContext context) {
    // Format date and time for display
    final dateStr = DateFormat('d MMMM yyyy', 'tr_TR').format(_selectedDate);
    final timeStr = _selectedTime.format(context);

    final body = SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // İşletme Seçimi Kartı
              Container(
                decoration: BoxDecoration(
                  color: AppTheme.surfaceContainerLowest,
                  borderRadius: BorderRadius.circular(AppTheme.radiusXl),
                  border: Border.all(color: const Color(0x1AC4C6CF)),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x14000613),
                      blurRadius: 24,
                      offset: Offset(0, 8),
                    ),
                  ],
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SectionHeader(
                        icon: Icons.business,
                        title: 'İşletme Seçimi',
                        color: AppTheme.secondaryContainer,
                      ),
                      const SizedBox(height: 16),
                      _isLoadingBusinesses
                          ? const Center(child: CircularProgressIndicator())
                          : _businesses.isEmpty
                              ? const Text(
                                  'Kayıtlı işletme bulunamadı',
                                  style: TextStyle(color: Colors.grey),
                                )
                              : DropdownButtonFormField<String>(
                                  value: _selectedBusinessId,
                                  decoration: const InputDecoration(
                                    labelText: 'İşletme Seçin',
                                    prefixIcon: Icon(Icons.business),
                                    border: OutlineInputBorder(),
                                  ),
                                  items: _businesses.map((business) {
                                    return DropdownMenuItem<String>(
                                      value: business.id,
                                      child: Text(
                                        business.businessName ?? business.name,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    );
                                  }).toList(),
                                  onChanged: (value) {
                                    setState(() {
                                      _selectedBusinessId = value;
                                    });
                                  },
                                  validator: (value) => value == null ? 'İşletme seçimi zorunludur' : null,
                                ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              // Müşteri Bilgileri Kartı
              Container(
                decoration: BoxDecoration(
                  color: AppTheme.surfaceContainerLowest,
                  borderRadius: BorderRadius.circular(AppTheme.radiusXl),
                  border: Border.all(color: const Color(0x1AC4C6CF)),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x14000613),
                      blurRadius: 24,
                      offset: Offset(0, 8),
                    ),
                  ],
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SectionHeader(
                        icon: Icons.person,
                        title: 'Müşteri Bilgileri',
                        color: AppTheme.navyColor,
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _nameController,
                        decoration: const InputDecoration(
                          labelText: 'Müşteri Adı Soyadı',
                          prefixIcon: Icon(Icons.person),
                          border: OutlineInputBorder(),
                        ),
                        validator: (value) => value == null || value.isEmpty ? 'İsim gerekli' : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _phoneController,
                        decoration: const InputDecoration(
                          labelText: 'Telefon Numarası',
                          prefixIcon: Icon(Icons.phone),
                          border: OutlineInputBorder(),
                        ),
                        keyboardType: TextInputType.phone,
                        validator: (value) => value == null || value.isEmpty ? 'Telefon gerekli' : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _emailController,
                        decoration: const InputDecoration(
                          labelText: 'E-posta (İsteğe bağlı)',
                          prefixIcon: Icon(Icons.email),
                          border: OutlineInputBorder(),
                        ),
                        keyboardType: TextInputType.emailAddress,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Tarih ve Saat Kartı
              Container(
                decoration: BoxDecoration(
                  color: AppTheme.surfaceContainerLowest,
                  borderRadius: BorderRadius.circular(AppTheme.radiusXl),
                  border: Border.all(color: const Color(0x1AC4C6CF)),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x14000613),
                      blurRadius: 24,
                      offset: Offset(0, 8),
                    ),
                  ],
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SectionHeader(
                        icon: Icons.schedule,
                        title: 'Zamanlama',
                        color: AppTheme.successColor,
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: InkWell(
                              onTap: () => _selectDate(context),
                              child: InputDecorator(
                                decoration: const InputDecoration(
                                  labelText: 'Tarih',
                                  prefixIcon: Icon(Icons.calendar_today),
                                  border: OutlineInputBorder(),
                                ),
                                child: Text(dateStr),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: InkWell(
                              onTap: () => _selectTime(context),
                              child: InputDecorator(
                                decoration: const InputDecoration(
                                  labelText: 'Saat',
                                  prefixIcon: Icon(Icons.access_time),
                                  border: OutlineInputBorder(),
                                ),
                                child: Text(timeStr),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Notlar Kartı
              Container(
                decoration: BoxDecoration(
                  color: AppTheme.surfaceContainerLowest,
                  borderRadius: BorderRadius.circular(AppTheme.radiusXl),
                  border: Border.all(color: const Color(0x1AC4C6CF)),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x14000613),
                      blurRadius: 24,
                      offset: Offset(0, 8),
                    ),
                  ],
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SectionHeader(
                        icon: Icons.note,
                        title: 'Notlar',
                        color: AppTheme.textSecondary,
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _notesController,
                        decoration: const InputDecoration(
                          labelText: 'Randevu Notu',
                          prefixIcon: Icon(Icons.note),
                          border: OutlineInputBorder(),
                        ),
                        maxLines: 3,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Kaydet Butonu
              GradientButton(
                label: _isLoading ? 'Kaydediliyor...' : 'Randevuyu Kaydet',
                onPressed: _isLoading ? null : _saveAppointment,
                icon: Icons.check_circle,
                isLoading: _isLoading,
                pill: true,
              ),
            ],
          ),
        ),
    );

    if (widget.hideAppBar) {
      return Scaffold(
        backgroundColor: AppTheme.backgroundColor,
        body: body,
      );
    }

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        backgroundColor: AppTheme.backgroundColor,
        foregroundColor: AppTheme.textPrimary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Yeni Randevu',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
            Text(
              'Randevu bilgilerini doldurun',
              style: TextStyle(
                fontSize: 12,
                color: AppTheme.onSurfaceVariant,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
      body: body,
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
