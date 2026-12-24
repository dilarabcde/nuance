// TableCalendar uses Flutter's original Material for its ink effects.
// ignore: deprecated_member_use
import 'package:flutter/material.dart' as legacy show Material, MaterialType;
import 'package:material_ui/material_ui.dart';
import 'package:sqflite/sqflite.dart';
import 'package:table_calendar/table_calendar.dart';

import '../../core/database/database_helper.dart';
import '../../core/models/calendar_entry.dart';
import 'outfit_refresh_dialog.dart';
import 'services/worn_outfit.dart';
import 'wardrobe_detective.dart';

enum _EntryAction { move, replace, toggleWorn, refresh, delete }

typedef _ScheduledOutfit = ({CalendarEntry entry, String name});

class CalendarScreen extends StatelessWidget {
  const CalendarScreen({super.key, this.userId});

  final int? userId;

  @override
  Widget build(BuildContext context) {
    final currentUserId = userId;
    return Scaffold(
      appBar: AppBar(title: const Text('Akıllı Takvim')),
      body: currentUserId == null
          ? const Center(child: Text('Takvimini görmek için giriş yap.'))
          : _CalendarBody(key: ValueKey(currentUserId), userId: currentUserId),
    );
  }
}

class _CalendarBody extends StatefulWidget {
  const _CalendarBody({required super.key, required this.userId});

  final int userId;

  @override
  State<_CalendarBody> createState() => _CalendarBodyState();
}

class _CalendarBodyState extends State<_CalendarBody> {
  static const _months = [
    'Ocak',
    'Şubat',
    'Mart',
    'Nisan',
    'Mayıs',
    'Haziran',
    'Temmuz',
    'Ağustos',
    'Eylül',
    'Ekim',
    'Kasım',
    'Aralık',
  ];
  static const _weekdays = ['Pt', 'Sa', 'Ça', 'Pe', 'Cu', 'Ct', 'Pa'];
  static final _firstDay = DateTime(1900);
  static final _lastDay = DateTime(2100, 12, 31);

  DateTime _selectedDay = DateUtils.dateOnly(DateTime.now());
  late DateTime _focusedDay = _selectedDay;
  late var _entries = _loadMonth(_focusedDay);
  bool _saving = false;

  @override
  void didUpdateWidget(covariant _CalendarBody oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Sekmeler bellekte kalır. Diğer ekranlarda yapılan değişiklikleri
    // seçili günü değiştirmeden takvime ve Dolap Dedektifi'ne yansıt.
    _entries = _loadMonth(_focusedDay);
  }

  String _dateKey(DateTime day) =>
      DateUtils.dateOnly(day).toIso8601String().split('T').first;

  Future<Map<String, List<_ScheduledOutfit>>> _loadMonth(DateTime day) async {
    final database = await DatabaseHelper.instance.database;
    // Takvim, ayın iki ucunda komşu ayların günlerini de gösterir.
    // Sorgunun üst sınırı hariç olduğu için bitiş sonraki pazartesidir.
    final first = DateTime(day.year, day.month);
    final last = DateTime(day.year, day.month + 1, 0);
    final start = DateTime(day.year, day.month, 2 - first.weekday);
    final end = DateTime(day.year, day.month + 1, 8 - last.weekday);
    final rows = await database.rawQuery(
      '''
      SELECT calendar_entries.*, outfits.name AS outfitName
      FROM calendar_entries
      JOIN outfits ON outfits.id = calendar_entries.outfitId
      WHERE outfits.userId = ? AND calendar_entries.date >= ?
        AND calendar_entries.date < ?
      ORDER BY calendar_entries.date, calendar_entries.id
      ''',
      [widget.userId, _dateKey(start), _dateKey(end)],
    );
    final byDay = <String, List<_ScheduledOutfit>>{};
    for (final row in rows) {
      final entry = CalendarEntry.fromMap(row);
      final dayKey = entry.date.split('T').first.split(' ').first;
      byDay.putIfAbsent(dayKey, () => []).add((
        entry: entry,
        name: row['outfitName'] as String,
      ));
    }
    return byDay;
  }

  void _selectDay(DateTime selected, DateTime focused) {
    if (_focusedDay.year != focused.year ||
        _focusedDay.month != focused.month) {
      _entries = _loadMonth(focused);
    }
    _selectedDay = selected;
    _focusedDay = focused;
  }

  Future<bool> _confirmRecentRepeat(int outfitId, DateTime targetDay) async {
    // Tekrar uyarısı için seçtiğim günden önceki 7 güne bakıyorum.
    const warningDays = 7;
    final start = DateTime(
      targetDay.year,
      targetDay.month,
      targetDay.day - warningDays,
    );
    final database = await DatabaseHelper.instance.database;
    final recent = await database.rawQuery(
      '''
      SELECT substr(calendar_entries.date, 1, 10) AS wornDay
      FROM calendar_entries
      JOIN outfits ON outfits.id = calendar_entries.outfitId
      WHERE outfits.id = ? AND outfits.userId = ?
        AND calendar_entries.isWorn = 1
        AND $validOutfitParts
        AND substr(calendar_entries.date, 1, 10) >= ?
        AND substr(calendar_entries.date, 1, 10) < ?
        AND substr(calendar_entries.date, 1, 10) <= ?
      ORDER BY wornDay DESC
      LIMIT 1
      ''',
      [
        outfitId,
        widget.userId,
        _dateKey(start),
        _dateKey(targetDay),
        _dateKey(DateTime.now()),
      ],
    );
    if (!mounted) return false;
    if (recent.isEmpty) return true;

    final lastWornDay = (recent.single['wornDay'] as String)
        .split('-')
        .reversed
        .join('.');
    return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Bu kombin yakın zamanda giyildi'),
            content: Text(
              'Kombin en son $lastWornDay tarihinde giyildi. '
              'Yine de seçtiğin güne planlamak ister misin?',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('Vazgeç'),
              ),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: const Text('Devam et'),
              ),
            ],
          ),
        ) ==
        true;
  }

  Future<int?> _pickOutfit(Database database, {int? excludeId}) async {
    final outfits = await database.query(
      'outfits',
      columns: ['id', 'name'],
      where:
          'userId = ? AND $validOutfitParts'
          "${excludeId == null ? '' : ' AND id <> ?'}",
      whereArgs: [widget.userId, ?excludeId],
      orderBy: 'name, id',
    );
    if (!mounted) return null;
    if (outfits.isEmpty) {
      _showMessage(
        excludeId == null
            ? 'Takvime eklenebilecek geçerli bir kombin bulunamadı.'
            : 'Seçebileceğin başka bir kayıtlı kombin yok.',
      );
      return null;
    }
    return showDialog<int>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(
          excludeId == null ? 'Takvime eklenecek kombin' : 'Yeni kombin seç',
        ),
        children: [
          for (final outfit in outfits)
            SimpleDialogOption(
              onPressed: () => Navigator.of(context).pop(outfit['id'] as int),
              child: Text(outfit['name'] as String),
            ),
        ],
      ),
    );
  }

  Future<void> _planOutfit() async {
    if (_saving) return;
    final day = _selectedDay;
    setState(() => _saving = true);
    try {
      final database = await DatabaseHelper.instance.database;
      final outfitId = await _pickOutfit(database);
      if (!mounted || outfitId == null) return;
      if (!await _confirmRecentRepeat(outfitId, day) || !mounted) return;
      final date = _dateKey(day);
      // Aynı kombini aynı güne iki kez eklememek için NOT EXISTS kullandım.
      final added = await database.transaction((transaction) async {
        await transaction.execute(
          '''
          INSERT INTO calendar_entries (outfitId, date)
          SELECT id, ? FROM outfits
          WHERE id = ? AND userId = ? AND $validOutfitParts
            AND NOT EXISTS (
              SELECT 1 FROM calendar_entries
              WHERE outfitId = outfits.id AND substr(date, 1, 10) = ?
            )
          ''',
          [date, outfitId, widget.userId, date],
        );
        final changes = await transaction.rawQuery('SELECT changes() AS count');
        return changes.single['count'] == 1;
      });
      if (!mounted) return;
      if (added) {
        setState(() => _entries = _loadMonth(_focusedDay));
        _showMessage('Kombin takvime eklendi.');
      } else {
        _showMessage('Kombin geçersiz veya bu güne zaten eklendi.');
      }
    } catch (_) {
      if (mounted) _showMessage('Kombin takvime eklenemedi. Tekrar dene.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _replacePlannedOutfit(CalendarEntry entry) async {
    if (_saving || entry.isWorn) return;
    final day = _selectedDay;
    setState(() => _saving = true);
    try {
      final database = await DatabaseHelper.instance.database;
      final outfitId = await _pickOutfit(database, excludeId: entry.outfitId);
      if (!mounted || outfitId == null) return;
      if (!await _confirmRecentRepeat(outfitId, day) || !mounted) return;

      final updated = await database.update(
        'calendar_entries',
        {'outfitId': outfitId},
        where:
            '''
          id = ? AND outfitId = ? AND date = ? AND isWorn = 0
          AND outfitId IN (SELECT id FROM outfits WHERE userId = ?)
          AND EXISTS (
            SELECT 1 FROM outfits
            WHERE id = ? AND userId = ? AND $validOutfitParts
          )
          AND NOT EXISTS (
            SELECT 1 FROM calendar_entries AS other
            WHERE other.outfitId = ? AND other.id <> calendar_entries.id
              AND substr(other.date, 1, 10) = substr(calendar_entries.date, 1, 10)
          )
          ''',
        whereArgs: [
          entry.id,
          entry.outfitId,
          entry.date,
          widget.userId,
          outfitId,
          widget.userId,
          outfitId,
        ],
      );
      if (!mounted) return;
      setState(() => _entries = _loadMonth(_focusedDay));
      _showMessage(
        updated == 1
            ? 'Planlanan kombin değiştirildi.'
            : 'Kayıt değişti veya seçilen kombin bu günde zaten var.',
      );
    } catch (_) {
      if (mounted) _showMessage('Planlanan kombin değiştirilemedi.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _moveEntry(CalendarEntry entry) async {
    if (_saving) return;
    final today = DateUtils.dateOnly(DateTime.now());
    setState(() => _saving = true);
    try {
      final newDay = await showDialog<DateTime>(
        context: context,
        builder: (context) => _EntryDateDialog(
          initialDay: _selectedDay,
          firstDay: _firstDay,
          lastDay: entry.isWorn ? today : _lastDay,
        ),
      );
      if (!mounted || newDay == null || isSameDay(newDay, _selectedDay)) {
        return;
      }
      if (!entry.isWorn &&
          (!await _confirmRecentRepeat(entry.outfitId, newDay) || !mounted)) {
        return;
      }
      final date = _dateKey(newDay);
      final database = await DatabaseHelper.instance.database;
      final updated = await database.update(
        'calendar_entries',
        {'date': date},
        where:
            '''
          id = ? AND outfitId = ? AND date = ? AND isWorn = ?
          AND outfitId IN (
            SELECT id FROM outfits WHERE userId = ? AND $validOutfitParts
          )
          AND NOT EXISTS (
            SELECT 1 FROM calendar_entries AS other
            WHERE other.outfitId = calendar_entries.outfitId
              AND other.id <> calendar_entries.id
              AND substr(other.date, 1, 10) = ?
          )
          ''',
        whereArgs: [
          entry.id,
          entry.outfitId,
          entry.date,
          entry.isWorn ? 1 : 0,
          widget.userId,
          date,
        ],
      );
      if (!mounted) return;
      setState(() => _entries = _loadMonth(_focusedDay));
      _showMessage(
        updated == 1
            ? 'Kayıt ${newDay.day} ${_months[newDay.month - 1]} ${newDay.year} tarihine taşındı.'
            : 'Kayıt değişti veya seçilen günde aynı kombin zaten var.',
      );
    } catch (_) {
      if (mounted) _showMessage('Kayıt taşınamadı. Tekrar dene.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _setWorn(CalendarEntry entry) async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      final database = await DatabaseHelper.instance.database;
      final updated = await database.update(
        'calendar_entries',
        {'isWorn': entry.isWorn ? 0 : 1},
        where:
            '''
          id = ? AND outfitId = ? AND date = ? AND isWorn = ?
          AND (? = 1 OR substr(date, 1, 10) <= ?)
          AND outfitId IN (
            SELECT id FROM outfits WHERE userId = ?
              AND (calendar_entries.isWorn = 1 OR ($validOutfitParts))
          )
          ''',
        whereArgs: [
          entry.id,
          entry.outfitId,
          entry.date,
          entry.isWorn ? 1 : 0,
          entry.isWorn ? 1 : 0,
          _dateKey(DateTime.now()),
          widget.userId,
        ],
      );
      if (!mounted) return;
      setState(() => _entries = _loadMonth(_focusedDay));
      if (updated != 1) _showMessage('Kayıt değişti veya güncellenemedi.');
    } catch (_) {
      if (mounted) _showMessage('Giyilme durumu güncellenemedi.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _deleteEntry(_ScheduledOutfit item) async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Takvim kaydını sil'),
          content: Text(
            item.entry.isWorn
                ? '“${item.name}” giyim geçmişinden silinsin mi?'
                : '“${item.name}” bu günün planından silinsin mi?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Vazgeç'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Sil'),
            ),
          ],
        ),
      );
      if (!mounted || confirmed != true) return;
      final database = await DatabaseHelper.instance.database;
      final deleted = await database.delete(
        'calendar_entries',
        where: '''
          id = ? AND outfitId = ? AND date = ? AND isWorn = ?
          AND outfitId IN (SELECT id FROM outfits WHERE userId = ?)
          ''',
        whereArgs: [
          item.entry.id,
          item.entry.outfitId,
          item.entry.date,
          item.entry.isWorn ? 1 : 0,
          widget.userId,
        ],
      );
      if (!mounted) return;
      setState(() => _entries = _loadMonth(_focusedDay));
      _showMessage(
        deleted == 1
            ? 'Takvim kaydı silindi.'
            : 'Kayıt değişti veya bulunamadı.',
      );
    } catch (_) {
      if (mounted) _showMessage('Takvim kaydı silinemedi.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return FutureBuilder<Map<String, List<_ScheduledOutfit>>>(
      future: _entries,
      builder: (context, snapshot) {
        final ready = snapshot.connectionState == ConnectionState.done;
        final byDay = ready
            ? snapshot.data ?? {}
            : <String, List<_ScheduledOutfit>>{};
        final selectedEntries = byDay[_dateKey(_selectedDay)] ?? [];

        return ListView(
          padding: const EdgeInsets.only(bottom: 16),
          children: [
            legacy.Material(
              type: legacy.MaterialType.transparency,
              child: TableCalendar<_ScheduledOutfit>(
                firstDay: _firstDay,
                lastDay: _lastDay,
                focusedDay: _focusedDay,
                startingDayOfWeek: StartingDayOfWeek.monday,
                daysOfWeekHeight: 28,
                calendarStyle: CalendarStyle(
                  selectedDecoration: BoxDecoration(
                    color: colors.primary,
                    shape: BoxShape.circle,
                  ),
                  selectedTextStyle: TextStyle(color: colors.onPrimary),
                  todayDecoration: BoxDecoration(
                    border: Border.all(color: colors.primary, width: 2),
                    shape: BoxShape.circle,
                  ),
                  todayTextStyle: TextStyle(
                    color: colors.onSurface,
                    fontWeight: FontWeight.bold,
                  ),
                  markerDecoration: BoxDecoration(
                    color: colors.tertiary,
                    shape: BoxShape.circle,
                  ),
                ),
                selectedDayPredicate: (day) => isSameDay(day, _selectedDay),
                eventLoader: (day) => byDay[_dateKey(day)] ?? [],
                onDaySelected: (selected, focused) =>
                    setState(() => _selectDay(selected, focused)),
                onPageChanged: (focused) => setState(
                  () => _selectDay(
                    DateTime(focused.year, focused.month),
                    focused,
                  ),
                ),
                headerStyle: HeaderStyle(
                  formatButtonVisible: false,
                  titleCentered: true,
                  titleTextFormatter: (day, locale) =>
                      '${_months[day.month - 1]} ${day.year}',
                ),
                calendarBuilders: CalendarBuilders(
                  dowBuilder: (context, day) =>
                      Center(child: Text(_weekdays[day.weekday - 1])),
                ),
              ),
            ),
            const Divider(),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 12,
                runSpacing: 8,
                children: [
                  Text(
                    '${_selectedDay.day} ${_months[_selectedDay.month - 1]}',
                    style: theme.textTheme.titleLarge,
                  ),
                  FilledButton.icon(
                    onPressed: _saving ? null : _planOutfit,
                    icon: const Icon(Icons.add),
                    label: const Text('Kombin ekle'),
                  ),
                ],
              ),
            ),
            if (!ready)
              const Center(child: CircularProgressIndicator())
            else if (snapshot.hasError)
              ListTile(
                title: const Text('Takvim kayıtları yüklenemedi.'),
                trailing: TextButton(
                  onPressed: () =>
                      setState(() => _entries = _loadMonth(_focusedDay)),
                  child: const Text('Tekrar dene'),
                ),
              )
            else if (selectedEntries.isEmpty)
              const ListTile(title: Text('Bu gün için kombin kaydı yok.'))
            else
              for (final item in selectedEntries)
                ListTile(
                  leading: Icon(
                    item.entry.isWorn
                        ? Icons.check_circle_outline
                        : Icons.schedule,
                    color: item.entry.isWorn ? colors.primary : colors.tertiary,
                  ),
                  title: Text(item.name),
                  subtitle: Text(item.entry.isWorn ? 'Giyildi' : 'Planlandı'),
                  trailing: PopupMenuButton<_EntryAction>(
                    enabled: !_saving,
                    tooltip: 'Takvim kaydı işlemleri',
                    onSelected: (action) {
                      switch (action) {
                        case _EntryAction.move:
                          _moveEntry(item.entry);
                        case _EntryAction.replace:
                          _replacePlannedOutfit(item.entry);
                        case _EntryAction.toggleWorn:
                          _setWorn(item.entry);
                        case _EntryAction.refresh:
                          showDialog<void>(
                            context: context,
                            builder: (context) => OutfitRefreshDialog(
                              userId: widget.userId,
                              entryId: item.entry.id!,
                              outfitName: item.name,
                            ),
                          );
                        case _EntryAction.delete:
                          _deleteEntry(item);
                      }
                    },
                    itemBuilder: (context) => [
                      if (!item.entry.isWorn)
                        const PopupMenuItem(
                          value: _EntryAction.replace,
                          child: Text('Kombini değiştir'),
                        ),
                      if (item.entry.isWorn)
                        const PopupMenuItem(
                          value: _EntryAction.refresh,
                          child: Text('Kombini yenile'),
                        ),
                      const PopupMenuItem(
                        value: _EntryAction.move,
                        child: Text('Tarihi değiştir'),
                      ),
                      if (item.entry.isWorn ||
                          _dateKey(_selectedDay)
                                  .compareTo(_dateKey(DateTime.now())) <=
                              0)
                        PopupMenuItem(
                          value: _EntryAction.toggleWorn,
                          child: Text(
                            item.entry.isWorn
                                ? 'Planlandı olarak işaretle'
                                : 'Giyildi olarak işaretle',
                          ),
                        ),
                      const PopupMenuItem(
                        value: _EntryAction.delete,
                        child: Text('Kaydı sil'),
                      ),
                    ],
                  ),
                ),
            const Divider(),
            ExpansionTile(
              key: const ValueKey('wardrobeDetective'),
              title: const Text('Dolap Dedektifi'),
              children: [
                WardrobeDetective(
                  key: ValueKey(_entries),
                  userId: widget.userId,
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _EntryDateDialog extends StatelessWidget {
  _EntryDateDialog({
    required this.initialDay,
    required this.firstDay,
    required this.lastDay,
  });

  final DateTime initialDay;
  final DateTime firstDay;
  final DateTime lastDay;
  final _formKey = GlobalKey<FormState>();

  DateTime? _parseDate(String value) {
    final match = RegExp(r'^(\d{2})\.(\d{2})\.(\d{4})$')
        .firstMatch(value.trim());
    if (match == null) return null;
    final day = int.parse(match[1]!);
    final month = int.parse(match[2]!);
    final year = int.parse(match[3]!);
    final parsed = DateTime(year, month, day);
    return parsed.year == year && parsed.month == month && parsed.day == day
        ? parsed
        : null;
  }

  @override
  Widget build(BuildContext context) {
    DateTime? selected;
    return AlertDialog(
      title: const Text('Kayıt tarihini değiştir'),
      scrollable: true,
      content: Form(
        key: _formKey,
        child: TextFormField(
          initialValue:
              '${initialDay.day.toString().padLeft(2, '0')}.'
              '${initialDay.month.toString().padLeft(2, '0')}.${initialDay.year}',
          decoration: const InputDecoration(
            labelText: 'Yeni tarih',
            helperText: 'GG.AA.YYYY',
          ),
          keyboardType: TextInputType.datetime,
          validator: (value) {
            selected = _parseDate(value ?? '');
            final day = selected;
            if (day == null) return 'Geçerli bir tarih gir.';
            if (day.isBefore(firstDay) || day.isAfter(lastDay)) {
              return 'Bu tarih kayıt için uygun değil.';
            }
            return null;
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Vazgeç'),
        ),
        FilledButton(
          onPressed: () {
            if (_formKey.currentState!.validate()) {
              Navigator.of(context).pop(selected);
            }
          },
          child: const Text('Kaydet'),
        ),
      ],
    );
  }
}
