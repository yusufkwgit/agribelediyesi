import 'package:agri_ortak/agri_ortak.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../app/panel_scaffold.dart';
import '../../app/routes.dart';
import '../../app/unsaved_changes_guard.dart';
import '../../platform/platform.dart';
import 'pharmacy_repository.dart';

typedef PickedSheet = ({String name, Uint8List bytes});

/// Cihazdan Excel dosyası seçer; vazgeçilirse `null` döner. Testlerde
/// değiştirilir.
typedef SheetPick = Future<PickedSheet?> Function();

Future<PickedSheet?> pickSheetFromDevice() async {
  final XFile? file = await openFile(
    acceptedTypeGroups: const [
      XTypeGroup(
        label: 'Excel',
        extensions: ['xlsx'],
        mimeTypes: [
          'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
        ],
      ),
    ],
  );
  if (file == null) return null;
  return (name: file.name, bytes: await file.readAsBytes());
}

/// Aylık nöbet tablosunu Excel'den yükler. Dosya önce önizlenir; kaydet
/// denilene kadar hiçbir şey değişmez.
class DutyImportPage extends StatefulWidget {
  const DutyImportPage({super.key});

  @override
  State<DutyImportPage> createState() => _DutyImportPageState();
}

class _DutyImportPageState extends State<DutyImportPage> {
  PickedSheet? _sheet;
  DutyImport? _preview;
  bool _isBusy = false;
  bool _isSaving = false;
  String? _error;

  Future<void> _downloadTemplate() async {
    try {
      final Uint8List bytes =
          await context.read<PharmacyRepository>().fetchTemplate();
      downloadFile!(bytes, 'nobetci-eczane-sablonu.xlsx');
    } on ApiException catch (error) {
      if (mounted) showMessage(context, error.message);
    }
  }

  Future<void> _pick() async {
    final PharmacyRepository repository = context.read<PharmacyRepository>();
    final SheetPick pick = context.read<SheetPick>();
    final PickedSheet? sheet;
    try {
      sheet = await pick();
    } on Exception {
      if (mounted) showMessage(context, 'Dosya açılamadı.');
      return;
    }
    if (sheet == null || !mounted) return;
    setState(() {
      _sheet = sheet;
      _preview = null;
      _error = null;
      _isBusy = true;
    });
    DutyImport? preview;
    String? error;
    try {
      preview = await repository.previewSheet(sheet.bytes);
    } on ApiException catch (exception) {
      error = exception.message;
    }
    if (!mounted) return;
    setState(() {
      _preview = preview;
      _error = error;
      _isBusy = false;
    });
  }

  Future<void> _save() async {
    if (_isSaving) return;
    setState(() {
      _isSaving = true;
      _error = null;
    });
    try {
      final DutyImport saved =
          await context.read<PharmacyRepository>().saveSheet(_sheet!.bytes);
      if (!mounted) return;
      showMessage(
        context,
        '${DateFormatter.month(saved.month!)} için ${saved.days.length} günün '
        'nöbeti kaydedildi.',
      );
      context.go(PanelRoutes.duties);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _error = error.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final DutyImport? preview = _preview;
    final bool isReady = preview != null && preview.errors.isEmpty;
    final TextStyle errorStyle =
        TextStyle(color: Theme.of(context).colorScheme.error);

    return UnsavedChangesGuard(
      isDirty: isReady,
      isSaving: _isSaving,
      child: PanelScaffold(
        title: "Excel'den nöbet yükle",
        body: PanelList(
          children: [
            const Text(
              'Aylık tabloda her satır bir gün ve o günün nöbetçi bir '
              'eczanesidir. Kayıtlı olmayan eczaneler kendiliğinden eklenir. '
              'Dosyayı seçince önce ne değişeceği gösterilir; siz kaydedene '
              'kadar hiçbir şey değişmez.',
            ),
            const SizedBox(height: AppSpacing.lg),
            Wrap(
              spacing: AppSpacing.md,
              runSpacing: AppSpacing.md,
              children: [
                if (downloadFile != null)
                  OutlinedButton.icon(
                    onPressed: _downloadTemplate,
                    icon: const Icon(Icons.download_outlined),
                    label: const Text('Boş şablonu indir'),
                  ),
                FilledButton.icon(
                  onPressed: _isBusy || _isSaving ? null : _pick,
                  icon: const Icon(Icons.upload_file_outlined),
                  label: Text(
                    _sheet == null ? 'Excel dosyası seç' : 'Başka dosya seç',
                  ),
                ),
              ],
            ),
            if (_sheet case final PickedSheet sheet) ...[
              const SizedBox(height: AppSpacing.md),
              Text(sheet.name, style: Theme.of(context).textTheme.bodySmall),
            ],
            const SizedBox(height: AppSpacing.lg),
            if (_isBusy) const LinearProgressIndicator(),
            if (preview != null && preview.errors.isNotEmpty)
              _Section(
                icon: Icons.error_outline,
                color: context.palette.error,
                title: 'Dosyada ${preview.errors.length} hata var',
                note: 'Hiçbir şey kaydedilmedi. Excel dosyasını düzeltip '
                    'yeniden seçin.',
                lines: preview.errors,
              ),
            if (isReady) ..._buildPreview(preview),
            if (_error != null) ...[
              Text(_error!, style: errorStyle),
              const SizedBox(height: AppSpacing.md),
            ],
            if (isReady)
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton(
                  onPressed: _isSaving ? null : _save,
                  child: Text(
                    _isSaving
                        ? 'Kaydediliyor…'
                        : '${preview.days.length} günü kaydet',
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildPreview(DutyImport preview) {
    final AppPalette palette = context.palette;
    final int replaced = preview.days.where((day) => day.isReplaced).length;

    return [
      if (replaced > 0)
        _Section(
          icon: Icons.warning_amber_outlined,
          color: palette.warning,
          title: '$replaced günün kayıtlı nöbeti değişecek',
          note: 'Bu günlerin panelde girilmiş nöbeti silinir, yerine '
              'tablodaki yazılır.',
        ),
      if (preview.missingDates.isNotEmpty)
        _Section(
          icon: Icons.warning_amber_outlined,
          color: palette.warning,
          title: 'Ayın ${preview.missingDates.length} günü tabloda yok',
          note: 'Bu günlere dokunulmaz: '
              '${preview.missingDates.map((date) => date.day).join(', ')}',
        ),
      if (preview.createdPharmacies.isNotEmpty)
        _Section(
          icon: Icons.add_circle_outline,
          color: palette.success,
          title: '${preview.createdPharmacies.length} yeni eczane eklenecek',
          note: 'Listede zaten kayıtlı bir eczane varsa adını kayıttaki gibi '
              'yazıp dosyayı yeniden seçin.',
          lines: preview.createdPharmacies.map(_describe).toList(),
        ),
      if (preview.updatedPharmacies.isNotEmpty)
        _Section(
          icon: Icons.edit_outlined,
          color: palette.accent,
          title: '${preview.updatedPharmacies.length} eczanenin telefonu veya '
              'adresi güncellenecek',
          lines: preview.updatedPharmacies.map(_describe).toList(),
        ),
      _Section(
        icon: Icons.calendar_month_outlined,
        color: palette.accent,
        title: '${DateFormatter.month(preview.month!)} nöbetleri',
        lines: [
          for (final DutyImportDay day in preview.days)
            '${DateFormatter.long(day.date)} '
                '${DateFormatter.weekday(day.date)}, ${day.hours}: '
                '${day.pharmacies.join(', ')}',
        ],
      ),
    ];
  }

  static String _describe(Pharmacy item) =>
      '${item.name} (${item.district.label}) · ${item.phone} · ${item.address}';
}

class _Section extends StatelessWidget {
  const _Section({
    required this.icon,
    required this.color,
    required this.title,
    this.note,
    this.lines = const [],
  });

  final IconData icon;
  final Color color;
  final String title;
  final String? note;
  final List<String> lines;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;

    return PanelCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: textTheme.titleMedium),
                if (note != null) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(note!, style: textTheme.bodySmall),
                ],
                for (final String line in lines)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.sm),
                    child: Text(line),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
