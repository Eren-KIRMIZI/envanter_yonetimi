import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_theme.dart';
import '../providers/appointment_provider.dart';
import '../../../../shared/models/appointment_model.dart';
import 'book_appointment_screen.dart';

class AppointmentsScreen extends StatefulWidget {
  const AppointmentsScreen({super.key});

  @override
  State<AppointmentsScreen> createState() => _AppointmentsScreenState();
}

class _AppointmentsScreenState extends State<AppointmentsScreen> {
  late ScrollController _dateScrollController;
  static const double _itemWidth = 58.0;
  static const double _itemMargin = 4.0;

  @override
  void initState() {
    super.initState();
    _dateScrollController = ScrollController();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = Provider.of<AppointmentProvider>(context, listen: false);
      provider.listenToAppointments();
      _scrollToSelected(provider);
    });
  }

  @override
  void dispose() {
    _dateScrollController.dispose();
    super.dispose();
  }

  void _scrollToSelected(AppointmentProvider provider) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final selected = DateTime(
      provider.selectedDate.year,
      provider.selectedDate.month,
      provider.selectedDate.day,
    );
    final diff = selected.difference(today).inDays + 2;
    final offset = diff * (_itemWidth + _itemMargin * 2);
    if (_dateScrollController.hasClients) {
      _dateScrollController.animateTo(
        offset.clamp(0.0, _dateScrollController.position.maxScrollExtent),
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<AppointmentProvider>(context);

    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      appBar: _buildAppBar(context, provider),
      body: Column(
        children: [
          _buildCalendarCard(context, provider),
          const SizedBox(height: 8),
          Expanded(
            child: provider.isLoading && provider.appointments.isEmpty
                ? const Center(child: CircularProgressIndicator(color: AppTheme.primaryColor))
                : _buildAppointmentList(provider),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const BookAppointmentScreen()),
          );
        },
        label: const Text(
          'Yeni Randevu',
          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
        ),
        icon: const Icon(Icons.add, size: 20),
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: Colors.white,
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(BuildContext context, AppointmentProvider provider) {
    return AppBar(
      backgroundColor: Colors.white,
      foregroundColor: AppTheme.textPrimary,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      titleSpacing: 20,
      title: const Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Randevular',
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w700,
              color: Color(0xFF1A1A2E),
            ),
          ),
          Text(
            'Günlük programınız',
            style: TextStyle(
              fontSize: 12,
              color: Color(0xFF9E9E9E),
              fontWeight: FontWeight.w400,
            ),
          ),
        ],
      ),
      actions: [
        GestureDetector(
          onTap: () {
            final today = DateTime.now();
            provider.selectDate(DateTime(today.year, today.month, today.day));
            _scrollToSelected(provider);
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.grey[300]!),
            ),
            child: Row(
              children: [
                Icon(Icons.calendar_month_rounded, size: 16, color: AppTheme.primaryColor),
                const SizedBox(width: 5),
                const Text(
                  'Bugün',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF333333),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 8),
        _NavArrowButton(
          icon: Icons.chevron_left,
          onTap: () {
            final prev = provider.selectedDate.subtract(const Duration(days: 1));
            provider.selectDate(prev);
            _scrollToSelected(provider);
          },
        ),
        const SizedBox(width: 4),
        _NavArrowButton(
          icon: Icons.chevron_right,
          onTap: () {
            final next = provider.selectedDate.add(const Duration(days: 1));
            provider.selectDate(next);
            _scrollToSelected(provider);
          },
        ),
        const SizedBox(width: 12),
      ],
    );
  }

  Widget _buildCalendarCard(BuildContext context, AppointmentProvider provider) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    return Container(
      margin: const EdgeInsets.fromLTRB(12, 12, 12, 0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Stack(
        children: [
          Column(
            children: [
              _buildSpiralClips(),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                child: Row(
                  children: [
                    Text(
                      DateFormat('MMMM yyyy', 'tr_TR').format(provider.selectedDate),
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF1A1A2E),
                      ),
                    ),
                  ],
                ),
              ),
          SizedBox(
            height: 88,
            child: ListView.builder(
              controller: _dateScrollController,
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              itemCount: 60,
              itemBuilder: (context, index) {
                final date = today.add(Duration(days: index - 2));
                final isSelected = date.year == provider.selectedDate.year &&
                    date.month == provider.selectedDate.month &&
                    date.day == provider.selectedDate.day;
                final isToday = date.year == today.year &&
                    date.month == today.month &&
                    date.day == today.day;
                final hasAppointment = provider.appointments.any((a) =>
                  a.appointmentDate.year == date.year &&
                  a.appointmentDate.month == date.month &&
                  a.appointmentDate.day == date.day,
                );

                return GestureDetector(
                  onTap: () => provider.selectDate(date),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: _itemWidth,
                    margin: EdgeInsets.symmetric(horizontal: _itemMargin, vertical: 4),
                    decoration: BoxDecoration(
                      color: isSelected ? AppTheme.primaryColor : Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isSelected
                            ? AppTheme.primaryColor
                            : isToday
                                ? AppTheme.primaryColor.withValues(alpha: 0.4)
                                : Colors.grey[200]!,
                        width: isSelected ? 0 : 1.5,
                      ),
                      boxShadow: isSelected
                          ? [
                              BoxShadow(
                                color: AppTheme.primaryColor.withValues(alpha: 0.35),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              )
                            ]
                          : null,
                    ),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                        Text(
                          _shortDayName(date),
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: isSelected ? Colors.white70 : Colors.grey[500],
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          date.day.toString(),
                          style: TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                            color: isSelected ? Colors.white : const Color(0xFF1A1A2E),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Container(
                          width: 5,
                          height: 5,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: hasAppointment
                                ? (isSelected ? Colors.white70 : AppTheme.primaryColor)
                                : Colors.transparent,
                          ),
                        ),
                      ],
                    ),
                        if (isSelected)
                          const Positioned(
                            bottom: 0,
                            right: 0,
                            child: ClipRRect(
                              borderRadius: BorderRadius.only(bottomRight: Radius.circular(16)),
                              child: FoldedCorner(
                                size: 16,
                                foldColor: Color(0xFFFFB74D),
                                backgroundColor: Colors.white,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 12),
            ],
          ),
          Positioned(
            bottom: 0,
            right: 0,
            child: ClipRRect(
              borderRadius: const BorderRadius.only(bottomRight: Radius.circular(20)),
              child: const FoldedCorner(
                size: 32,
                foldColor: Color(0xFFF8F8F8),
                backgroundColor: Color(0xFFF5F5F5),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _shortDayName(DateTime date) {
    const names = ['Pzt', 'Sal', 'Ã‡ar', 'Per', 'Cum', 'Cmt', 'Paz'];
    return names[date.weekday - 1];
  }

  Widget _buildSpiralClips() {
    return Padding(
      padding: const EdgeInsets.only(left: 12, right: 12, top: 12, bottom: 0),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final clipWidth = 12.0;
          final spaceBetween = 20.0;
          final totalClipSpace = clipWidth + spaceBetween;
          final count = constraints.maxWidth > 0 
            ? (constraints.maxWidth / totalClipSpace).floor()
            : 14;

          return Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: List.generate(count, (i) => _SpiralClip()),
          );
        },
      ),
    );
  }

  Widget _buildAppointmentList(AppointmentProvider provider) {
    final dailyAppointments = provider.getAppointmentsForDate(provider.selectedDate);

    if (dailyAppointments.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppTheme.primaryColor.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.event_available_rounded,
                size: 52,
                color: AppTheme.primaryColor.withValues(alpha: 0.5),
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Bu gÃ¼n iÃ§in randevu yok',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Color(0xFF9E9E9E),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Yeni randevu eklemek iÃ§in + butonuna tÄ±klayÄ±n',
              style: TextStyle(fontSize: 13, color: Colors.grey[400]),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 100),
      itemCount: dailyAppointments.length,
      itemBuilder: (context, index) {
        final appointment = dailyAppointments[index];
        return _AppointmentCard(
          appointment: appointment,
          provider: provider,
          onStatusTap: () => _showStatusMenu(context, provider, appointment),
          onDetailTap: () => _showAppointmentDetail(context, appointment, provider),
        );
      },
    );
  }

  void _showAppointmentDetail(BuildContext context, AppointmentModel appointment, AppointmentProvider provider) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: DraggableScrollableSheet(
          initialChildSize: 0.85,
          minChildSize: 0.5,
          maxChildSize: 0.95,
          expand: false,
          builder: (context, scrollController) => SingleChildScrollView(
            controller: scrollController,
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey[300],
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Randevu DetayÄ±',
                        style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: Color(0xFF1A1A2E)),
                      ),
                      GestureDetector(
                        onTap: () => Navigator.pop(ctx),
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(color: Colors.grey[100], shape: BoxShape.circle),
                          child: const Icon(Icons.close, size: 18),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  _buildDetailRow(icon: Icons.info_outline, label: 'Durum', value: _getStatusLabel(appointment.status), valueColor: _getStatusColor(appointment.status)),
                  const SizedBox(height: 16),
                  const Text('MÃ¼ÅŸteri Bilgileri', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Color(0xFF1A1A2E))),
                  const SizedBox(height: 12),
                  _buildDetailRow(icon: Icons.person_outline, label: 'Ad Soyad', value: appointment.customerName),
                  const SizedBox(height: 8),
                  _buildDetailRow(icon: Icons.phone_outlined, label: 'Telefon', value: appointment.customerPhone),
                  if (appointment.customerEmail != null && appointment.customerEmail!.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    _buildDetailRow(icon: Icons.email_outlined, label: 'E-posta', value: appointment.customerEmail!),
                  ],
                  const SizedBox(height: 16),
                  const Text('Randevu Bilgileri', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Color(0xFF1A1A2E))),
                  const SizedBox(height: 12),
                  _buildDetailRow(icon: Icons.calendar_today_outlined, label: 'Tarih', value: DateFormat('d MMMM yyyy EEEE', 'tr_TR').format(appointment.appointmentDate)),
                  const SizedBox(height: 8),
                  _buildDetailRow(icon: Icons.access_time_outlined, label: 'Saat', value: DateFormat('HH:mm', 'tr_TR').format(appointment.appointmentDate)),
                  const SizedBox(height: 8),
                  _buildDetailRow(icon: Icons.schedule_outlined, label: 'OluÅŸturulma', value: DateFormat('d MMMM yyyy HH:mm', 'tr_TR').format(appointment.createdAt)),
                  if (appointment.notes != null && appointment.notes!.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    const Text('Notlar', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Color(0xFF1A1A2E))),
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF8F5),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppTheme.primaryColor.withValues(alpha: 0.2)),
                      ),
                      child: Text(appointment.notes!, style: const TextStyle(fontSize: 14, height: 1.6, color: Color(0xFF555555))),
                    ),
                  ],
                  const SizedBox(height: 28),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () { Navigator.pop(ctx); _showStatusMenu(context, provider, appointment); },
                          icon: const Icon(Icons.edit_outlined, size: 18),
                          label: const Text('Durum DeÄŸiÅŸtir'),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            side: const BorderSide(color: AppTheme.primaryColor),
                            foregroundColor: AppTheme.primaryColor,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () async {
                            final confirmed = await showDialog<bool>(
                              context: context,
                              builder: (dialogCtx) => AlertDialog(
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                title: const Text('Randevuyu Sil?'),
                                content: const Text('Bu iÅŸlem geri alÄ±namaz.'),
                                actions: [
                                  TextButton(onPressed: () => Navigator.pop(dialogCtx, false), child: const Text('Ä°ptal')),
                                  TextButton(onPressed: () => Navigator.pop(dialogCtx, true), child: const Text('Sil', style: TextStyle(color: Colors.red))),
                                ],
                              ),
                            );
                            if (confirmed == true) {
                              await provider.deleteAppointment(appointment.id);
                              if (!ctx.mounted || !context.mounted) return;
                              Navigator.pop(ctx);
                              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Randevu silindi')));
                            }
                          },
                          icon: const Icon(Icons.delete_outline, size: 18),
                          label: const Text('Sil'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.red,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            elevation: 0,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDetailRow({required IconData icon, required String label, required String value, Color? valueColor}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: Colors.grey[500]),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: TextStyle(fontSize: 11, color: Colors.grey[500], fontWeight: FontWeight.w500)),
              const SizedBox(height: 3),
              Text(value, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: valueColor ?? const Color(0xFF1A1A2E))),
            ],
          ),
        ),
      ],
    );
  }

  String _getStatusLabel(String status) {
    switch (status) {
      case 'confirmed': return 'Onaylı';
      case 'completed': return 'Tamamlandı';
      case 'cancelled': return 'İptal';
      default: return 'Bekliyor';
    }
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'confirmed': return const Color(0xFF22C55E);
      case 'completed': return const Color(0xFF3B82F6);
      case 'cancelled': return Colors.red;
      default: return AppTheme.primaryColor;
    }
  }

  void _showStatusMenu(BuildContext context, AppointmentProvider provider, AppointmentModel appointment) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 12),
            Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(2))),
            const SizedBox(height: 16),
            const Text('Durum Değiştir', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            _StatusMenuItem(icon: Icons.check_circle_outline, color: const Color(0xFF22C55E), label: 'Onayla', onTap: () { provider.updateStatus(appointment.id, 'confirmed'); Navigator.pop(ctx); }),
            _StatusMenuItem(icon: Icons.task_alt, color: const Color(0xFF3B82F6), label: 'Tamamlandı', onTap: () { provider.updateStatus(appointment.id, 'completed'); Navigator.pop(ctx); }),
            _StatusMenuItem(icon: Icons.hourglass_empty_rounded, color: AppTheme.primaryColor, label: 'Beklemeye Al', onTap: () { provider.updateStatus(appointment.id, 'pending'); Navigator.pop(ctx); }),
            _StatusMenuItem(icon: Icons.cancel_outlined, color: Colors.red, label: 'İptal Et', onTap: () { provider.updateStatus(appointment.id, 'cancelled'); Navigator.pop(ctx); }),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

// â”€â”€â”€ Alt BileÅŸenler â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

class _NavArrowButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _NavArrowButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.grey[300]!),
        ),
        child: Icon(icon, size: 20, color: const Color(0xFF555555)),
      ),
    );
  }
}

class _SpiralClip extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.topCenter,
      children: [
        Container(
          margin: const EdgeInsets.only(top: 8),
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: const Color(0xFF5D4037),
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.2),
                blurRadius: 2,
                spreadRadius: 1,
                offset: const Offset(0, 1),
                blurStyle: BlurStyle.inner,
              ),
            ],
          ),
        ),
        Positioned(
          top: -12,
          child: Container(
            width: 8,
            height: 24,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xFFE65100),
                  Color(0xFFFFB74D),
                  Color(0xFFE65100),
                ],
              ),
              borderRadius: BorderRadius.circular(4),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.3),
                  blurRadius: 4,
                  offset: const Offset(2, 2),
                ),
                BoxShadow(
                  color: Colors.white.withValues(alpha: 0.5),
                  blurRadius: 1,
                  offset: const Offset(-1, -1),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _AppointmentCard extends StatelessWidget {
  final AppointmentModel appointment;
  final AppointmentProvider provider;
  final VoidCallback onStatusTap;
  final VoidCallback onDetailTap;

  const _AppointmentCard({
    required this.appointment,
    required this.provider,
    required this.onStatusTap,
    required this.onDetailTap,
  });

  Color get _statusColor {
    switch (appointment.status) {
      case 'confirmed': return const Color(0xFF22C55E);
      case 'completed': return const Color(0xFF3B82F6);
      case 'cancelled': return Colors.red;
      default: return const Color(0xFFF97316);
    }
  }

  String get _statusLabel {
    switch (appointment.status) {
      case 'confirmed': return 'Onaylı';
      case 'completed': return 'Tamamlandı';
      case 'cancelled': return 'İptal';
      default: return 'Bekliyor';
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isConfirmed = appointment.status == 'confirmed';
    final Color cardBg = isConfirmed ? const Color(0xFFFFF4EE) : Colors.white;

    return Dismissible(
      key: Key(appointment.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: Colors.red[50],
          borderRadius: BorderRadius.circular(20),
        ),
        child: const Icon(Icons.delete_outline, color: Colors.red, size: 26),
      ),
      confirmDismiss: (direction) async {
        return await showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: const Text('Randevuyu Sil?'),
            content: const Text('Bu işlem geri alınamaz.'),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('İptal')),
              TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Sil', style: TextStyle(color: Colors.red))),
            ],
          ),
        );
      },
      onDismissed: (_) {
        provider.deleteAppointment(appointment.id);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Randevu silindi')));
      },
      child: GestureDetector(
        onTap: onDetailTap,
        child: Container(
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isConfirmed ? const Color(0xFFFFD9C4) : Colors.grey[200]!,
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Stack(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Saat bÃ¶lÃ¼mÃ¼
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.access_time_rounded,
                          color: isConfirmed ? AppTheme.primaryColor : Colors.grey[500],
                          size: 22,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          DateFormat('HH:mm').format(appointment.appointmentDate),
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: isConfirmed ? AppTheme.primaryColor : const Color(0xFF1A1A2E),
                          ),
                        ),
                      ],
                    ),
                    Container(
                      width: 1,
                      height: 48,
                      margin: const EdgeInsets.symmetric(horizontal: 16),
                      color: Colors.grey[200],
                    ),
                    // MÃ¼ÅŸteri bilgisi
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            appointment.customerName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF1A1A2E),
                            ),
                          ),
                          const SizedBox(height: 3),
                          Row(
                            children: [
                              Icon(Icons.phone_outlined, size: 13, color: Colors.grey[500]),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  appointment.customerPhone,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(fontSize: 13, color: Colors.grey[600]),
                                ),
                              ),
                            ],
                          ),
                          if (appointment.notes != null && appointment.notes!.isNotEmpty) ...[
                            const SizedBox(height: 5),
                            Text(
                              appointment.notes!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                color: AppTheme.primaryColor,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    // SaÄŸ: durum chip + menÃ¼
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        _buildStatusChip(),
                        const SizedBox(height: 6),
                        GestureDetector(
                          onTap: onStatusTap,
                          child: Icon(Icons.more_vert, color: Colors.grey[400], size: 20),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              // Kağıt köşe efekti
              Positioned(
                bottom: 0,
                right: 0,
                child: ClipRRect(
                  borderRadius: const BorderRadius.only(bottomRight: Radius.circular(20)),
                  child: FoldedCorner(
                    size: 32,
                    foldColor: isConfirmed
                        ? const Color(0xFFFFD9C4)
                        : const Color(0xFFE0E0E0),
                    backgroundColor: const Color(0xFFF5F5F5),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatusChip() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(shape: BoxShape.circle, color: _statusColor),
          ),
          const SizedBox(width: 5),
          Text(
            _statusLabel,
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: _statusColor),
          ),
        ],
      ),
    );
  }
}

class FoldedCorner extends StatelessWidget {
  final double size;
  final Color foldColor;
  final Color backgroundColor;

  const FoldedCorner({
    super.key,
    this.size = 28,
    required this.foldColor,
    required this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(size, size),
      painter: _FoldPainter(
        foldColor: foldColor,
        backgroundColor: backgroundColor,
      ),
    );
  }
}

class _FoldPainter extends CustomPainter {
  final Color foldColor;
  final Color backgroundColor;

  _FoldPainter({required this.foldColor, required this.backgroundColor});

  @override
  void paint(Canvas canvas, Size size) {
    final cutoutPath = Path()
      ..moveTo(0, size.height)
      ..lineTo(size.width, 0)
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(cutoutPath, Paint()..color = backgroundColor);

    final foldPath = Path()
      ..moveTo(0, size.height)
      ..quadraticBezierTo(size.width * 0.35, size.width * 0.65, size.width, 0)
      ..lineTo(size.width, size.height)
      ..close();
      
    canvas.drawShadow(foldPath, Colors.black, 3, true);
    canvas.drawPath(foldPath, Paint()..color = foldColor);
  }

  @override
  bool shouldRepaint(covariant _FoldPainter oldDelegate) {
    return oldDelegate.foldColor != foldColor || 
           oldDelegate.backgroundColor != backgroundColor;
  }
}

class _StatusMenuItem extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final VoidCallback onTap;

  const _StatusMenuItem({
    required this.icon,
    required this.color,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: color, size: 20),
      ),
      title: Text(label, style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 15)),
      onTap: onTap,
    );
  }
}

