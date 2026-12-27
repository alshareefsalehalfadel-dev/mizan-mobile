import 'dart:ui';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mizan_mobile/core/theme/mizan_theme.dart';

const List<String> _arMonths = [
  'يناير',
  'فبراير',
  'مارس',
  'أبريل',
  'مايو',
  'يونيو',
  'يوليو',
  'أغسطس',
  'سبتمبر',
  'أكتوبر',
  'نوفمبر',
  'ديسمبر',
];

const List<String> _enMonthsFull = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

const List<String> _enMonthsShort = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

String formatIsoDate(DateTime dt) {
  final y = dt.year.toString().padLeft(4, '0');
  final m = dt.month.toString().padLeft(2, '0');
  final d = dt.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}

bool _isSameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

String _dayWheelLabel(DateTime date, DateTime today, {required bool isArabic}) {
  if (_isSameDay(date, today)) {
    return isArabic ? 'اليوم' : 'Today';
  }
  final yesterday = today.subtract(const Duration(days: 1));
  if (_isSameDay(date, yesterday)) {
    return isArabic ? 'أمس' : 'Yesterday';
  }
  final tomorrow = today.add(const Duration(days: 1));
  if (_isSameDay(date, tomorrow)) {
    return isArabic ? 'غداً' : 'Tomorrow';
  }
  final month = isArabic
      ? _arMonths[date.month - 1]
      : _enMonthsShort[date.month - 1];
  return '${date.day} $month';
}

String formatDisplayDate(
  DateTime dt, {
  required bool isArabic,
  bool showRelativeToday = false,
}) {
  final month = isArabic
      ? _arMonths[dt.month - 1]
      : _enMonthsShort[dt.month - 1];
  final base = '${dt.day} $month ${dt.year}';
  if (showRelativeToday) {
    final now = DateTime.now();
    if (_isSameDay(dt, now)) {
      return isArabic ? 'اليوم • ${dt.day} $month' : 'Today • ${dt.day} $month';
    }
    if (_isSameDay(dt, now.subtract(const Duration(days: 1)))) {
      return isArabic ? 'أمس • ${dt.day} $month' : 'Yesterday • ${dt.day} $month';
    }
  }
  return base;
}

String formatDisplayTime(TimeOfDay time, {required bool isArabic}) {
  final hour12 = time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod;
  final hh = hour12.toString().padLeft(2, '0');
  final mm = time.minute.toString().padLeft(2, '0');
  final period = time.period == DayPeriod.pm
      ? (isArabic ? 'م' : 'PM')
      : (isArabic ? 'ص' : 'AM');
  return '$hh:$mm $period';
}

String formatDisplayDateTime(DateTime dt, {required bool isArabic}) {
  final now = DateTime.now();
  final dayLabel = _dayWheelLabel(dt, DateTime(now.year, now.month, now.day), isArabic: isArabic);
  final timeLabel = formatDisplayTime(TimeOfDay.fromDateTime(dt), isArabic: isArabic);
  return '$dayLabel • $timeLabel';
}

bool _resolveIsArabic(BuildContext context, bool? override) {
  if (override != null) return override;
  return Localizations.localeOf(context).languageCode == 'ar';
}

/// Reusable tappable Liquid Glass field for date/time inputs.
class MizanPickerField extends StatelessWidget {
  const MizanPickerField({
    super.key,
    required this.label,
    required this.value,
    required this.onTap,
    this.icon = Icons.calendar_today_rounded,
    this.ltrValue = false,
  });

  final String label;
  final String value;
  final VoidCallback onTap;
  final IconData icon;
  final bool ltrValue;

  @override
  Widget build(BuildContext context) {
    return PressableScale(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.85),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: MizanColors.forest.withValues(alpha: 0.14),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: MizanColors.softMint.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(icon, size: 18, color: MizanColors.forest),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: MizanColors.muted,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 2),
                  ltrValue
                      ? LtrNumber(
                          value,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: MizanColors.heading,
                          ),
                        )
                      : Text(
                          value,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: MizanColors.heading,
                          ),
                        ),
                ],
              ),
            ),
            Icon(
              Icons.unfold_more_rounded,
              size: 20,
              color: MizanColors.forest.withValues(alpha: 0.65),
            ),
          ],
        ),
      ),
    );
  }
}

/// 3-column iOS-style vertical drum wheel: Day | Month | Year.
Future<DateTime?> showMizanDateWheelPicker(
  BuildContext context, {
  required DateTime initialDate,
  DateTime? minDate,
  DateTime? maxDate,
  String? title,
  bool? isArabic,
}) {
  final ar = _resolveIsArabic(context, isArabic);
  final reduce = MediaQuery.disableAnimationsOf(context);
  final effectiveMin = minDate != null
      ? DateTime(minDate.year, minDate.month, minDate.day)
      : DateTime(1920, 1, 1);
  final effectiveMax = maxDate != null
      ? DateTime(maxDate.year, maxDate.month, maxDate.day)
      : DateTime(DateTime.now().year + 5, 12, 31);

  return showModalBottomSheet<DateTime>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    sheetAnimationStyle: reduce
        ? AnimationStyle.noAnimation
        : const AnimationStyle(
            duration: Duration(milliseconds: 280),
            reverseDuration: Duration(milliseconds: 200),
          ),
    builder: (_) => _MizanDateWheelSheet(
      initialDate: initialDate,
      minDate: effectiveMin,
      maxDate: effectiveMax,
      title: title ?? (ar ? 'اختر التاريخ' : 'Select Date'),
      isArabic: ar,
    ),
  );
}

/// 4-column iOS-style vertical drum wheel: Day Date | Hour | Minute | AM/PM.
Future<DateTime?> showMizanDateTimeWheelPicker(
  BuildContext context, {
  required DateTime initialDateTime,
  int pastDays = 30,
  int futureDays = 0,
  String? title,
  bool? isArabic,
}) {
  final ar = _resolveIsArabic(context, isArabic);
  final reduce = MediaQuery.disableAnimationsOf(context);

  return showModalBottomSheet<DateTime>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    sheetAnimationStyle: reduce
        ? AnimationStyle.noAnimation
        : const AnimationStyle(
            duration: Duration(milliseconds: 280),
            reverseDuration: Duration(milliseconds: 200),
          ),
    builder: (_) => _MizanDateTimeWheelSheet(
      initialDateTime: initialDateTime,
      pastDays: pastDays,
      futureDays: futureDays,
      title: title ?? (ar ? 'اختر التاريخ والوقت' : 'Select Date & Time'),
      isArabic: ar,
    ),
  );
}

/// 3-column iOS-style vertical drum wheel: Hour | Minute | AM/PM.
Future<TimeOfDay?> showMizanTimeWheelPicker(
  BuildContext context, {
  required TimeOfDay initialTime,
  String? title,
  bool? isArabic,
}) {
  final ar = _resolveIsArabic(context, isArabic);
  final reduce = MediaQuery.disableAnimationsOf(context);

  return showModalBottomSheet<TimeOfDay>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    sheetAnimationStyle: reduce
        ? AnimationStyle.noAnimation
        : const AnimationStyle(
            duration: Duration(milliseconds: 280),
            reverseDuration: Duration(milliseconds: 200),
          ),
    builder: (_) => _MizanTimeWheelSheet(
      initialTime: initialTime,
      title: title ?? (ar ? 'اختر الوقت' : 'Select Time'),
      isArabic: ar,
    ),
  );
}

class _MizanWheelSheetFrame extends StatelessWidget {
  const _MizanWheelSheetFrame({
    required this.title,
    required this.isArabic,
    required this.onCancel,
    required this.onConfirm,
    required this.wheelContent,
  });

  final String title;
  final bool isArabic;
  final VoidCallback onCancel;
  final VoidCallback onConfirm;
  final Widget wheelContent;

  static const double wheelHeight = 220;
  static const double itemExtent = 42;
  static const double highlightHeight = 44;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                MizanColors.background.withValues(alpha: 0.94),
                Colors.white.withValues(alpha: 0.96),
              ],
            ),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            border: Border(
              top: BorderSide(
                color: Colors.white.withValues(alpha: 0.9),
                width: 1,
              ),
            ),
            boxShadow: [
              BoxShadow(
                color: MizanColors.forest.withValues(alpha: 0.14),
                blurRadius: 28,
                offset: const Offset(0, -8),
              ),
            ],
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 10),
                Container(
                  width: 40,
                  height: 4.5,
                  decoration: BoxDecoration(
                    color: MizanColors.forest.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
                Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(14, 12, 14, 8),
                  child: Row(
                    children: [
                      PressableScale(
                        onTap: onCancel,
                        child: Padding(
                          padding: const EdgeInsetsDirectional.symmetric(
                            horizontal: 10,
                            vertical: 8,
                          ),
                          child: Text(
                            isArabic ? 'إلغاء' : 'Cancel',
                            style: const TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w600,
                              color: MizanColors.muted,
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          title,
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 16.5,
                            fontWeight: FontWeight.w800,
                            color: MizanColors.heading,
                          ),
                        ),
                      ),
                      PressableScale(
                        onTap: onConfirm,
                        child: Container(
                          padding: const EdgeInsetsDirectional.symmetric(
                            horizontal: 18,
                            vertical: 9,
                          ),
                          decoration: BoxDecoration(
                            color: MizanColors.mizanGreen,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            isArabic ? 'تأكيد' : 'Confirm',
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Divider(
                  height: 1,
                  color: MizanColors.forest.withValues(alpha: 0.08),
                ),
                Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(14, 10, 14, 18),
                  child: SizedBox(
                    height: wheelHeight,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        // Shared soft-mint center selection band
                        IgnorePointer(
                          child: Container(
                            height: highlightHeight,
                            width: double.infinity,
                            decoration: BoxDecoration(
                              color: MizanColors.softMint.withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: MizanColors.mizanGreen.withValues(alpha: 0.45),
                                width: 1,
                              ),
                            ),
                          ),
                        ),
                        wheelContent,
                        // Subtle top/bottom fade masks for drum depth
                        IgnorePointer(
                          child: Align(
                            alignment: Alignment.topCenter,
                            child: Container(
                              height: 46,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    MizanColors.background.withValues(alpha: 0.88),
                                    MizanColors.background.withValues(alpha: 0.0),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                        IgnorePointer(
                          child: Align(
                            alignment: Alignment.bottomCenter,
                            child: Container(
                              height: 46,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.bottomCenter,
                                  end: Alignment.topCenter,
                                  colors: [
                                    Colors.white.withValues(alpha: 0.92),
                                    Colors.white.withValues(alpha: 0.0),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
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
  }
}

Widget _buildDrumWheel({
  required Key key,
  required FixedExtentScrollController controller,
  required int itemCount,
  required int selectedIndex,
  required ValueChanged<int> onChanged,
  required Widget Function(int index, bool isSelected) itemBuilder,
  bool looping = false,
}) {
  return CupertinoPicker.builder(
    key: key,
    scrollController: controller,
    itemExtent: _MizanWheelSheetFrame.itemExtent,
    useMagnifier: true,
    magnification: 1.08,
    squeeze: 1.12,
    diameterRatio: 1.35,
    selectionOverlay: const SizedBox.shrink(),
    onSelectedItemChanged: (idx) {
      HapticFeedback.selectionClick();
      onChanged(idx);
    },
    childCount: looping ? null : itemCount,
    itemBuilder: (context, idx) {
      final normalized = looping ? ((idx % itemCount) + itemCount) % itemCount : idx;
      if (!looping && (normalized < 0 || normalized >= itemCount)) return null;
      return Center(child: itemBuilder(normalized, normalized == selectedIndex));
    },
  );
}

TextStyle _wheelNumeralStyle(bool isSelected, {double fontSize = 19}) => TextStyle(
      fontFamily: 'Satoshi',
      fontSize: fontSize,
      fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
      color: isSelected ? MizanColors.forest : MizanColors.muted.withValues(alpha: 0.65),
      fontFeatures: const [FontFeature.tabularFigures()],
    );

TextStyle _wheelTextStyle(bool isSelected, {required bool isArabic, double fontSize = 16.5}) =>
    TextStyle(
      fontFamily: isArabic ? 'Tajawal' : 'Satoshi',
      fontSize: fontSize,
      fontWeight: isSelected ? FontWeight.w800 : FontWeight.w500,
      color: isSelected ? MizanColors.forest : MizanColors.muted.withValues(alpha: 0.65),
    );

class _MizanDateWheelSheet extends StatefulWidget {
  const _MizanDateWheelSheet({
    required this.initialDate,
    required this.minDate,
    required this.maxDate,
    required this.title,
    required this.isArabic,
  });

  final DateTime initialDate;
  final DateTime minDate;
  final DateTime maxDate;
  final String title;
  final bool isArabic;

  @override
  State<_MizanDateWheelSheet> createState() => _MizanDateWheelSheetState();
}

class _MizanDateWheelSheetState extends State<_MizanDateWheelSheet> {
  late int _year;
  late int _month;
  late int _day;
  late final FixedExtentScrollController _dayCtrl;
  late final FixedExtentScrollController _monthCtrl;
  late final FixedExtentScrollController _yearCtrl;

  List<int> get _years => [
        for (var y = widget.minDate.year; y <= widget.maxDate.year; y++) y,
      ];

  @override
  void initState() {
    super.initState();
    var init = DateTime(widget.initialDate.year, widget.initialDate.month, widget.initialDate.day);
    if (init.isBefore(widget.minDate)) init = widget.minDate;
    if (init.isAfter(widget.maxDate)) init = widget.maxDate;
    _year = init.year;
    _month = init.month;
    _day = init.day;

    _dayCtrl = FixedExtentScrollController(initialItem: _day - 1);
    _monthCtrl = FixedExtentScrollController(initialItem: _month - 1);
    _yearCtrl = FixedExtentScrollController(initialItem: _year - widget.minDate.year);
  }

  @override
  void dispose() {
    _dayCtrl.dispose();
    _monthCtrl.dispose();
    _yearCtrl.dispose();
    super.dispose();
  }

  void _clampDayForMonth() {
    final maxDays = DateUtils.getDaysInMonth(_year, _month);
    if (_day > maxDays) {
      _day = maxDays;
      if (_dayCtrl.hasClients) {
        _dayCtrl.jumpToItem(_day - 1);
      }
    }
  }

  DateTime _resolveClampedDate() {
    final maxDays = DateUtils.getDaysInMonth(_year, _month);
    final safeDay = _day.clamp(1, maxDays);
    var result = DateTime(_year, _month, safeDay);
    if (result.isBefore(widget.minDate)) result = widget.minDate;
    if (result.isAfter(widget.maxDate)) result = widget.maxDate;
    return result;
  }

  @override
  Widget build(BuildContext context) {
    final daysInMonth = DateUtils.getDaysInMonth(_year, _month);
    final years = _years;
    final months = widget.isArabic ? _arMonths : _enMonthsFull;

    return _MizanWheelSheetFrame(
      title: widget.title,
      isArabic: widget.isArabic,
      onCancel: () => Navigator.of(context).pop(null),
      onConfirm: () => Navigator.of(context).pop(_resolveClampedDate()),
      wheelContent: Row(
        children: [
          // Day column
          Expanded(
            flex: 2,
            child: _buildDrumWheel(
              key: const ValueKey('mizan_date_day_wheel'),
              controller: _dayCtrl,
              itemCount: daysInMonth,
              selectedIndex: (_day - 1).clamp(0, daysInMonth - 1),
              onChanged: (idx) => setState(() => _day = idx + 1),
              itemBuilder: (idx, selected) => Text(
                '${idx + 1}',
                style: _wheelNumeralStyle(selected),
              ),
            ),
          ),
          // Month column
          Expanded(
            flex: 4,
            child: _buildDrumWheel(
              key: const ValueKey('mizan_date_month_wheel'),
              controller: _monthCtrl,
              itemCount: 12,
              selectedIndex: _month - 1,
              onChanged: (idx) => setState(() {
                _month = idx + 1;
                _clampDayForMonth();
              }),
              itemBuilder: (idx, selected) => Text(
                months[idx],
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: _wheelTextStyle(selected, isArabic: widget.isArabic),
              ),
            ),
          ),
          // Year column
          Expanded(
            flex: 3,
            child: _buildDrumWheel(
              key: const ValueKey('mizan_date_year_wheel'),
              controller: _yearCtrl,
              itemCount: years.length,
              selectedIndex: (_year - widget.minDate.year).clamp(0, years.length - 1),
              onChanged: (idx) => setState(() {
                _year = years[idx];
                _clampDayForMonth();
              }),
              itemBuilder: (idx, selected) => Text(
                '${years[idx]}',
                style: _wheelNumeralStyle(selected),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MizanDateTimeWheelSheet extends StatefulWidget {
  const _MizanDateTimeWheelSheet({
    required this.initialDateTime,
    required this.pastDays,
    required this.futureDays,
    required this.title,
    required this.isArabic,
  });

  final DateTime initialDateTime;
  final int pastDays;
  final int futureDays;
  final String title;
  final bool isArabic;

  @override
  State<_MizanDateTimeWheelSheet> createState() => _MizanDateTimeWheelSheetState();
}

class _MizanDateTimeWheelSheetState extends State<_MizanDateTimeWheelSheet> {
  late final DateTime _today;
  late final List<DateTime> _dates;
  late int _dayIdx;
  late int _hour12; // 1..12
  late int _minute; // 0..59
  late bool _isPm;

  late final FixedExtentScrollController _dayCtrl;
  late final FixedExtentScrollController _hourCtrl;
  late final FixedExtentScrollController _minCtrl;
  late final FixedExtentScrollController _periodCtrl;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _today = DateTime(now.year, now.month, now.day);
    final start = _today.subtract(Duration(days: widget.pastDays));
    final totalDays = widget.pastDays + widget.futureDays + 1;
    _dates = [for (var i = 0; i < totalDays; i++) start.add(Duration(days: i))];

    final initDay = DateTime(
      widget.initialDateTime.year,
      widget.initialDateTime.month,
      widget.initialDateTime.day,
    );
    _dayIdx = _dates.indexWhere((d) => _isSameDay(d, initDay));
    if (_dayIdx < 0) _dayIdx = widget.pastDays.clamp(0, _dates.length - 1);

    final h = widget.initialDateTime.hour;
    _isPm = h >= 12;
    final mod = h % 12;
    _hour12 = mod == 0 ? 12 : mod;
    _minute = widget.initialDateTime.minute;

    _dayCtrl = FixedExtentScrollController(initialItem: _dayIdx);
    _hourCtrl = FixedExtentScrollController(initialItem: _hour12 - 1);
    _minCtrl = FixedExtentScrollController(initialItem: _minute);
    _periodCtrl = FixedExtentScrollController(initialItem: _isPm ? 1 : 0);
  }

  @override
  void dispose() {
    _dayCtrl.dispose();
    _hourCtrl.dispose();
    _minCtrl.dispose();
    _periodCtrl.dispose();
    super.dispose();
  }

  DateTime _buildResult() {
    final day = _dates[_dayIdx];
    final hour24 = _isPm ? (_hour12 == 12 ? 12 : _hour12 + 12) : (_hour12 == 12 ? 0 : _hour12);
    return DateTime(day.year, day.month, day.day, hour24, _minute);
  }

  @override
  Widget build(BuildContext context) {
    final periods = widget.isArabic ? const ['ص', 'م'] : const ['AM', 'PM'];

    return _MizanWheelSheetFrame(
      title: widget.title,
      isArabic: widget.isArabic,
      onCancel: () => Navigator.of(context).pop(null),
      onConfirm: () => Navigator.of(context).pop(_buildResult()),
      wheelContent: Row(
        children: [
          // Day / Date column
          Expanded(
            flex: 4,
            child: _buildDrumWheel(
              key: const ValueKey('mizan_dt_day_wheel'),
              controller: _dayCtrl,
              itemCount: _dates.length,
              selectedIndex: _dayIdx,
              onChanged: (idx) => setState(() => _dayIdx = idx),
              itemBuilder: (idx, selected) => Text(
                _dayWheelLabel(_dates[idx], _today, isArabic: widget.isArabic),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: _wheelTextStyle(selected, isArabic: widget.isArabic, fontSize: 15.5),
              ),
            ),
          ),
          // Keep clock digits Hour : Minute AM/PM strictly LTR in both AR & EN
          Expanded(
            flex: 5,
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: Row(
                key: const ValueKey('mizan_dt_clock_ltr_group'),
                children: [
                  Expanded(
                    flex: 2,
                    child: _buildDrumWheel(
                      key: const ValueKey('mizan_dt_hour_wheel'),
                      controller: _hourCtrl,
                      itemCount: 12,
                      selectedIndex: _hour12 - 1,
                      onChanged: (idx) => setState(() => _hour12 = idx + 1),
                      itemBuilder: (idx, selected) => Text(
                        (idx + 1).toString().padLeft(2, '0'),
                        style: _wheelNumeralStyle(selected),
                      ),
                    ),
                  ),
                  Text(
                    ':',
                    style: _wheelNumeralStyle(true, fontSize: 20),
                  ),
                  Expanded(
                    flex: 2,
                    child: _buildDrumWheel(
                      key: const ValueKey('mizan_dt_minute_wheel'),
                      controller: _minCtrl,
                      itemCount: 60,
                      selectedIndex: _minute,
                      onChanged: (idx) => setState(() => _minute = idx),
                      itemBuilder: (idx, selected) => Text(
                        idx.toString().padLeft(2, '0'),
                        style: _wheelNumeralStyle(selected),
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: _buildDrumWheel(
                      key: const ValueKey('mizan_dt_period_wheel'),
                      controller: _periodCtrl,
                      itemCount: 2,
                      selectedIndex: _isPm ? 1 : 0,
                      onChanged: (idx) => setState(() => _isPm = idx == 1),
                      itemBuilder: (idx, selected) => Text(
                        periods[idx],
                        style: _wheelTextStyle(
                          selected,
                          isArabic: widget.isArabic,
                          fontSize: widget.isArabic ? 17 : 15,
                        ),
                      ),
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
}

class _MizanTimeWheelSheet extends StatefulWidget {
  const _MizanTimeWheelSheet({
    required this.initialTime,
    required this.title,
    required this.isArabic,
  });

  final TimeOfDay initialTime;
  final String title;
  final bool isArabic;

  @override
  State<_MizanTimeWheelSheet> createState() => _MizanTimeWheelSheetState();
}

class _MizanTimeWheelSheetState extends State<_MizanTimeWheelSheet> {
  late int _hour12; // 1..12
  late int _minute; // 0..59
  late bool _isPm;

  late final FixedExtentScrollController _hourCtrl;
  late final FixedExtentScrollController _minCtrl;
  late final FixedExtentScrollController _periodCtrl;

  @override
  void initState() {
    super.initState();
    _isPm = widget.initialTime.period == DayPeriod.pm;
    final h = widget.initialTime.hourOfPeriod;
    _hour12 = h == 0 ? 12 : h;
    _minute = widget.initialTime.minute;

    _hourCtrl = FixedExtentScrollController(initialItem: _hour12 - 1);
    _minCtrl = FixedExtentScrollController(initialItem: _minute);
    _periodCtrl = FixedExtentScrollController(initialItem: _isPm ? 1 : 0);
  }

  @override
  void dispose() {
    _hourCtrl.dispose();
    _minCtrl.dispose();
    _periodCtrl.dispose();
    super.dispose();
  }

  TimeOfDay _buildResult() {
    final hour24 = _isPm ? (_hour12 == 12 ? 12 : _hour12 + 12) : (_hour12 == 12 ? 0 : _hour12);
    return TimeOfDay(hour: hour24, minute: _minute);
  }

  @override
  Widget build(BuildContext context) {
    final periods = widget.isArabic ? const ['ص', 'م'] : const ['AM', 'PM'];

    return _MizanWheelSheetFrame(
      title: widget.title,
      isArabic: widget.isArabic,
      onCancel: () => Navigator.of(context).pop(null),
      onConfirm: () => Navigator.of(context).pop(_buildResult()),
      wheelContent: Directionality(
        textDirection: TextDirection.ltr,
        child: Row(
          key: const ValueKey('mizan_time_clock_ltr_group'),
          children: [
            const Spacer(),
            Expanded(
              flex: 2,
              child: _buildDrumWheel(
                key: const ValueKey('mizan_time_hour_wheel'),
                controller: _hourCtrl,
                itemCount: 12,
                selectedIndex: _hour12 - 1,
                onChanged: (idx) => setState(() => _hour12 = idx + 1),
                itemBuilder: (idx, selected) => Text(
                  (idx + 1).toString().padLeft(2, '0'),
                  style: _wheelNumeralStyle(selected, fontSize: 21),
                ),
              ),
            ),
            Text(
              ':',
              style: _wheelNumeralStyle(true, fontSize: 22),
            ),
            Expanded(
              flex: 2,
              child: _buildDrumWheel(
                key: const ValueKey('mizan_time_minute_wheel'),
                controller: _minCtrl,
                itemCount: 60,
                selectedIndex: _minute,
                onChanged: (idx) => setState(() => _minute = idx),
                itemBuilder: (idx, selected) => Text(
                  idx.toString().padLeft(2, '0'),
                  style: _wheelNumeralStyle(selected, fontSize: 21),
                ),
              ),
            ),
            Expanded(
              flex: 2,
              child: _buildDrumWheel(
                key: const ValueKey('mizan_time_period_wheel'),
                controller: _periodCtrl,
                itemCount: 2,
                selectedIndex: _isPm ? 1 : 0,
                onChanged: (idx) => setState(() => _isPm = idx == 1),
                itemBuilder: (idx, selected) => Text(
                  periods[idx],
                  style: _wheelTextStyle(
                    selected,
                    isArabic: widget.isArabic,
                    fontSize: widget.isArabic ? 19 : 17,
                  ),
                ),
              ),
            ),
            const Spacer(),
          ],
        ),
      ),
    );
  }
}
