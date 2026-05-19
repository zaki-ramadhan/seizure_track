import 'package:calendar_date_picker2/calendar_date_picker2.dart';
import 'package:day_night_time_picker/day_night_time_picker.dart' as picker;
import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

class AppPickerHelpers {
  const AppPickerHelpers._();

  static Future<DateTime?> pickDate(
    BuildContext context, {
    DateTime? initialDate,
    DateTime? firstDate,
    DateTime? lastDate,
  }) async {
    final values = await showCalendarDatePicker2Dialog(
      context: context,
      config: CalendarDatePicker2WithActionButtonsConfig(
        calendarType: CalendarDatePicker2Type.single,
        firstDate: firstDate ?? DateTime(2020),
        lastDate: lastDate ?? DateTime(2035),
        selectedDayHighlightColor: AppColors.primary,
        selectedDayTextStyle: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w700,
        ),
        dayTextStyle: const TextStyle(
          color: AppColors.textPrimary,
          fontWeight: FontWeight.w600,
        ),
        weekdayLabelTextStyle: const TextStyle(
          color: AppColors.textSecondary,
          fontWeight: FontWeight.w700,
        ),
        controlsTextStyle: const TextStyle(
          color: AppColors.textPrimary,
          fontSize: 16,
          fontWeight: FontWeight.w700,
        ),
        todayTextStyle: const TextStyle(
          color: AppColors.primary,
          fontWeight: FontWeight.w800,
        ),
        yearTextStyle: const TextStyle(
          color: AppColors.textPrimary,
          fontWeight: FontWeight.w600,
        ),
        selectedYearTextStyle: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w700,
        ),
        lastMonthIcon: const Icon(
          Icons.chevron_left_rounded,
          color: AppColors.primary,
        ),
        nextMonthIcon: const Icon(
          Icons.chevron_right_rounded,
          color: AppColors.primary,
        ),
        disableModePicker: true,
        centerAlignModePicker: true,
        firstDayOfWeek: 1,
        buttonPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        cancelButtonTextStyle: const TextStyle(
          color: AppColors.textSecondary,
          fontWeight: FontWeight.w700,
        ),
        okButtonTextStyle: const TextStyle(
          color: AppColors.primary,
          fontWeight: FontWeight.w800,
        ),
      ),
      dialogSize: const Size(340, 420),
      borderRadius: BorderRadius.circular(20),
      dialogBackgroundColor: Colors.white,
      value: [initialDate ?? DateTime.now()],
    );

    return values?.firstOrNull;
  }

  static Future<TimeOfDay?> pickTime(
    BuildContext context, {
    TimeOfDay? initialTime,
  }) async {
    TimeOfDay? selected;
    await Navigator.of(context).push(
      picker.showPicker(
        context: context,
        value: picker.Time.fromTimeOfDay(initialTime ?? TimeOfDay.now(), 0),
        is24HrFormat: true,
        iosStylePicker: true,
        displayHeader: false,
        minuteInterval: picker.TimePickerInterval.FIVE,
        width: 340,
        borderRadius: 20,
        barrierColor: Colors.black38,
        backgroundColor: Colors.white,
        unselectedColor: AppColors.textSecondary,
        accentColor: AppColors.primary,
        hourLabel: 'jam',
        minuteLabel: 'menit',
        cancelText: 'Batal',
        okText: 'Pilih',
        okStyle: const TextStyle(
          color: AppColors.primary,
          fontWeight: FontWeight.w800,
        ),
        cancelStyle: const TextStyle(
          color: AppColors.textSecondary,
          fontWeight: FontWeight.w700,
        ),
        onChange: (selectedTime) {
          selected = TimeOfDay(
            hour: selectedTime.hour,
            minute: selectedTime.minute,
          );
        },
      ),
    );
    return selected;
  }
}
