import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/material.dart';

Future<TimeOfDay?> pickTime(BuildContext context, TimeOfDay initial) =>
    showTimePicker(
      context: context,
      initialTime: initial,
      initialEntryMode: TimePickerEntryMode.input,
      // Cihazda 24 saat düzeni kapalıysa pencere 12'den büyük saatleri kabul etmez.
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );

/// Önce günü, sonra saati seçtiren form alanı. Değer Türkiye saatidir.
/// [hasTime] kapalıysa yalnızca gün seçilir.
class DateTimeField extends StatelessWidget {
  const DateTimeField({
    super.key,
    required this.label,
    required this.value,
    required this.initialDate,
    this.firstDate,
    required this.onChanged,
    this.onCleared,
    this.validator,
    this.hasTime = true,
    this.helperText,
  });

  final String label;
  final DateTime? value;

  /// Değer yokken seçicinin açılacağı an.
  final DateTime initialDate;

  /// Seçilebilen ilk gün; verilmezse bu yılın başıdır.
  final DateTime? firstDate;
  final ValueChanged<DateTime> onChanged;

  /// İsteğe bağlı alanlarda verilir.
  final VoidCallback? onCleared;
  final String? Function()? validator;
  final bool hasTime;
  final String? helperText;

  Future<void> _pick(BuildContext context) async {
    final DateTime initial = value ?? initialDate;
    final int thisYear = TurkeyTime.now().year;
    final DateTime first = firstDate ??
        DateTime(initial.year < thisYear ? initial.year : thisYear);
    final DateTime? day = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: first,
      lastDate: DateTime(thisYear + 5, 12, 31),
    );
    if (day == null || !context.mounted) return;
    if (!hasTime) {
      onChanged(DateTime.utc(day.year, day.month, day.day));
      return;
    }
    final TimeOfDay? time =
        await pickTime(context, TimeOfDay.fromDateTime(initial));
    if (time == null) return;
    onChanged(
      DateTime.utc(day.year, day.month, day.day, time.hour, time.minute),
    );
  }

  @override
  Widget build(BuildContext context) {
    final DateTime? value = this.value;
    final VoidCallback? onCleared = this.onCleared;

    return FormField<void>(
      validator: (_) => validator?.call(),
      builder: (field) => InkWell(
        borderRadius: BorderRadius.circular(AppRadius.md),
        onTap: () => _pick(context),
        child: InputDecorator(
          isEmpty: value == null,
          decoration: InputDecoration(
            labelText: label,
            helperText: helperText,
            errorText: field.errorText,
            suffixIcon: value != null && onCleared != null
                ? IconButton(
                    tooltip: '$label: temizle',
                    onPressed: onCleared,
                    icon: const Icon(Icons.close),
                  )
                : const Icon(Icons.calendar_today_outlined),
          ),
          child: value == null
              ? null
              : Text(
                  hasTime
                      ? DateFormatter.dateTime(value)
                      : DateFormatter.long(value),
                ),
        ),
      ),
    );
  }
}
