import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../app/panel_scaffold.dart';
import '../../app/unsaved_changes_guard.dart';
import 'admin_content.dart';
import 'content_repository.dart';
import 'content_type.dart';
import 'date_time_field.dart';
import 'image_field.dart';

/// Duyuru, haber, etkinlik ve ihale ekleme, düzenleme. [itemId] yoksa yeni kayıttır.
class ContentFormPage extends StatefulWidget {
  const ContentFormPage({super.key, required this.type, this.itemId});

  final ContentType type;
  final String? itemId;

  @override
  State<ContentFormPage> createState() => _ContentFormPageState();
}

class _ContentFormPageState extends State<ContentFormPage> {
  final GlobalKey<FormState> _form = GlobalKey<FormState>();
  final TextEditingController _title = TextEditingController();
  final TextEditingController _summary = TextEditingController();
  final TextEditingController _content = TextEditingController();
  final TextEditingController _venue = TextEditingController();
  final TextEditingController _number = TextEditingController();
  final TextEditingController _officialUrl = TextEditingController();
  String? _category;
  DateTime? _startsAt;
  DateTime? _endsAt;
  DateTime? _tenderAt;
  bool _isPublished = false;

  /// Kayıttaki veya yüklenmiş görselin adresi.
  String? _imageUrl;

  /// Seçilmiş, henüz yüklenmemiş görsel. Kaydederken yüklenir.
  Uint8List? _pickedImage;

  bool _isLoading = false;
  bool _isSaving = false;
  bool _isDirty = false;
  String? _loadError;
  String? _saveError;

  ContentType get _type => widget.type;
  bool get _isNew => widget.itemId == null;

  @override
  void initState() {
    super.initState();
    if (!_isNew) _load();
  }

  @override
  void dispose() {
    _title.dispose();
    _summary.dispose();
    _content.dispose();
    _venue.dispose();
    _number.dispose();
    _officialUrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _loadError = null;
    });
    try {
      final AdminContent item =
          await context.read<ContentRepository>().fetch(_type, widget.itemId!);
      if (!mounted) return;
      _title.text = item.title;
      _summary.text = item.summary;
      _content.text = item.content;
      _category = item.category;
      _imageUrl = item.imageUrl;
      _isPublished = item.isPublished;
      final EventSchedule? schedule = item.schedule;
      if (schedule != null) {
        _startsAt = schedule.startsAt;
        _endsAt = schedule.endsAt;
        _venue.text = schedule.venue;
      }
      final TenderInfo? tender = item.tender;
      if (tender != null) {
        _tenderAt = tender.tenderAt;
        _number.text = tender.number;
        _officialUrl.text = tender.officialUrl;
      }
    } on ApiException catch (error) {
      _loadError = error.message;
    }
    if (mounted) setState(() => _isLoading = false);
  }

  Future<void> _save() async {
    if (_isSaving || !_form.currentState!.validate()) return;
    setState(() {
      _isSaving = true;
      _saveError = null;
    });
    final ContentRepository repository = context.read<ContentRepository>();
    try {
      final Uint8List? picked = _pickedImage;
      if (picked != null) {
        _imageUrl = await repository.uploadImage(picked);
        // Kayıt başarısız olursa aynı görsel yeniden yüklenmez.
        _pickedImage = null;
      }
      await repository.save(
        _type,
        (
          title: _title.text.trim(),
          summary: _summary.text.trim(),
          content: _content.text.trim(),
          category: _category,
          imageUrl: _imageUrl,
          schedule: _type.hasSchedule
              ? (
                  startsAt: _startsAt!,
                  endsAt: _endsAt,
                  venue: _venue.text.trim(),
                )
              : null,
          tender: _type.hasTenderInfo
              ? (
                  tenderAt: _tenderAt,
                  number: _number.text.trim(),
                  officialUrl: _officialUrl.text.trim(),
                )
              : null,
          isPublished: _isPublished,
        ),
        id: widget.itemId,
      );
      if (!mounted) return;
      showMessage(
        context,
        _isPublished ? '${_type.singular} yayında.' : 'Taslak kaydedildi.',
      );
      context.go(_type.route);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _saveError = error.message;
      });
    }
  }

  void _markDirty() {
    if (!_isDirty) setState(() => _isDirty = true);
  }

  ImageProvider? get _preview {
    final Uint8List? picked = _pickedImage;
    if (picked != null) return MemoryImage(picked);
    final String? url = _imageUrl;
    if (url == null) return null;
    return NetworkImage(ApiConfig.baseUrl.resolve(url).toString());
  }

  String? _validateEnd() {
    final DateTime? start = _startsAt;
    final DateTime? end = _endsAt;
    return start != null && end != null && !end.isAfter(start)
        ? 'Bitiş, başlangıçtan sonra olmalıdır.'
        : null;
  }

  /// Tarih seçicinin başlangıcı: yarın, tam saat.
  static DateTime get _tomorrow {
    final DateTime now = TurkeyTime.now();
    return DateTime.utc(now.year, now.month, now.day + 1, 14);
  }

  static String? _required(String? value) =>
      (value ?? '').trim().isEmpty ? 'Bu alan zorunludur.' : null;

  static String? _validateUrl(String? value) {
    final Uri? uri = Uri.tryParse((value ?? '').trim());
    final bool isWeb = uri != null &&
        (uri.isScheme('https') || uri.isScheme('http')) &&
        uri.host.isNotEmpty;
    return isWeb ? null : 'https:// ile başlayan bir web adresi girin.';
  }

  List<Widget> _buildTenderInfo() => [
        DateTimeField(
          label: 'İhale tarihi (isteğe bağlı)',
          value: _tenderAt,
          initialDate: _tomorrow,
          onChanged: (value) => setState(() {
            _tenderAt = value;
            _isDirty = true;
          }),
          onCleared: () => setState(() {
            _tenderAt = null;
            _isDirty = true;
          }),
        ),
        const SizedBox(height: AppSpacing.lg),
        TextFormField(
          controller: _number,
          onChanged: (_) => _markDirty(),
          decoration: const InputDecoration(
            labelText: 'İhale numarası (isteğe bağlı)',
          ),
          maxLength: 100,
        ),
        const SizedBox(height: AppSpacing.sm),
        TextFormField(
          controller: _officialUrl,
          onChanged: (_) => _markDirty(),
          decoration: const InputDecoration(
            labelText: 'Resmi ilan bağlantısı',
            helperText: 'İlan metni ve şartnamenin bulunduğu sayfa.',
          ),
          keyboardType: TextInputType.url,
          autocorrect: false,
          validator: _validateUrl,
        ),
        const SizedBox(height: AppSpacing.lg),
      ];

  List<Widget> _buildSchedule() => [
        DateTimeField(
          label: 'Başlangıç',
          value: _startsAt,
          initialDate: _tomorrow,
          onChanged: (value) => setState(() {
            _startsAt = value;
            _isDirty = true;
          }),
          validator: () =>
              _startsAt == null ? 'Başlangıç zamanını seçin.' : null,
        ),
        const SizedBox(height: AppSpacing.lg),
        DateTimeField(
          label: 'Bitiş (isteğe bağlı)',
          value: _endsAt,
          initialDate: (_startsAt ?? _tomorrow).add(const Duration(hours: 2)),
          onChanged: (value) => setState(() {
            _endsAt = value;
            _isDirty = true;
          }),
          onCleared: () => setState(() {
            _endsAt = null;
            _isDirty = true;
          }),
          validator: _validateEnd,
        ),
        const SizedBox(height: AppSpacing.lg),
        TextFormField(
          controller: _venue,
          onChanged: (_) => _markDirty(),
          decoration: const InputDecoration(labelText: 'Yer'),
          maxLength: 200,
          validator: _required,
        ),
      ];

  @override
  Widget build(BuildContext context) {
    return UnsavedChangesGuard(
      isDirty: _isDirty,
      isSaving: _isSaving,
      onLeave: () => context.go(_type.route),
      child: PanelScaffold(
        title: _isNew
            ? 'Yeni ${_type.singularLower}'
            : '${_type.singular} düzenle',
        body: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _loadError != null
                ? PanelList(
                    children: [
                      StatusMessage(text: _loadError!, onRetry: _load),
                    ],
                  )
                : _buildForm(context),
      ),
    );
  }

  Widget _buildForm(BuildContext context) {
    return Form(
      key: _form,
      child: PanelList(
        children: [
          TextFormField(
            controller: _title,
            onChanged: (_) => _markDirty(),
            decoration: const InputDecoration(labelText: 'Başlık'),
            maxLength: 200,
            validator: _required,
          ),
          const SizedBox(height: AppSpacing.sm),
          if (_type.categories.isNotEmpty) ...[
            DropdownButtonFormField<String>(
              value: _category,
              decoration: const InputDecoration(labelText: 'Kategori'),
              items: [
                for (final MapEntry<String, String> category
                    in _type.categories.entries)
                  DropdownMenuItem(
                    value: category.key,
                    child: Text(category.value),
                  ),
              ],
              onChanged: (value) {
                _category = value;
                _markDirty();
              },
              validator: (value) =>
                  value == null ? 'Bir kategori seçin.' : null,
            ),
            const SizedBox(height: AppSpacing.lg),
          ],
          if (_type.hasTenderInfo) ..._buildTenderInfo(),
          if (_type.hasSchedule)
            ..._buildSchedule()
          else
            TextFormField(
              controller: _summary,
              onChanged: (_) => _markDirty(),
              decoration: InputDecoration(
                labelText: _type.hasTenderInfo ? 'Özet (isteğe bağlı)' : 'Özet',
                helperText: _type.hasTenderInfo
                    ? 'Detay sayfasında görünür.'
                    : 'Listede görünür.',
                alignLabelWithHint: true,
                contentPadding: EdgeInsets.all(AppSpacing.lg),
              ),
              minLines: 2,
              maxLines: 4,
              maxLength: 500,
              validator: _type.hasTenderInfo ? null : _required,
            ),
          const SizedBox(height: AppSpacing.sm),
          if (!_type.hasTenderInfo)
            TextFormField(
              controller: _content,
              onChanged: (_) => _markDirty(),
              decoration: InputDecoration(
                labelText: _type.hasSchedule
                    ? 'Açıklama (isteğe bağlı)'
                    : 'Tam metin (isteğe bağlı)',
                alignLabelWithHint: true,
                contentPadding: EdgeInsets.all(AppSpacing.lg),
              ),
              minLines: 8,
              maxLines: 20,
              maxLength: 20000,
            ),
          if (_type.hasImage) ...[
            const SizedBox(height: AppSpacing.sm),
            ImageField(
              image: _preview,
              onPicked: (bytes) => setState(() {
                _pickedImage = bytes;
                _isDirty = true;
              }),
              onRemoved: () => setState(() {
                _pickedImage = null;
                _imageUrl = null;
                _isDirty = true;
              }),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Yayında'),
            subtitle: Text(
              _isPublished
                  ? 'Kaydedince vatandaş uygulamasında görünür.'
                  : 'Taslak olarak kalır, vatandaşlar göremez.',
            ),
            value: _isPublished,
            onChanged: (value) => setState(() {
              _isPublished = value;
              _isDirty = true;
            }),
          ),
          if (_saveError != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              _saveError!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton(
              onPressed: _isSaving ? null : _save,
              child: Text(_isSaving ? 'Kaydediliyor…' : 'Kaydet'),
            ),
          ),
        ],
      ),
    );
  }
}
