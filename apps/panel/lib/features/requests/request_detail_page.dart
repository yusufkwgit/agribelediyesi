import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/panel_scaffold.dart';
import '../../app/routes.dart';
import '../../app/unsaved_changes_guard.dart';
import '../content/image_field.dart';
import 'request_repository.dart';

/// Talebin bilgileri, dosyaları ve personelin yanıtı.
class RequestDetailPage extends StatefulWidget {
  const RequestDetailPage({super.key, required this.requestId});

  final String requestId;

  @override
  State<RequestDetailPage> createState() => _RequestDetailPageState();
}

class _RequestDetailPageState extends State<RequestDetailPage> {
  final GlobalKey<FormState> _form = GlobalKey<FormState>();
  final TextEditingController _reply = TextEditingController();

  AdminRequest? _item;
  RequestStatus _status = RequestStatus.alindi;

  /// Yeni seçilen "Sonrası" fotoğrafı.
  Uint8List? _afterPhoto;
  bool _isAfterPhotoRemoved = false;
  bool _isSaving = false;
  bool _isDirty = false;
  String? _loadError;
  String? _saveError;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _reply.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (_loadError != null) setState(() => _loadError = null);
    try {
      final AdminRequest item =
          await context.read<RequestRepository>().fetch(widget.requestId);
      if (!mounted) return;
      setState(() {
        _item = item;
        _status = item.details.status;
        _reply.text = item.details.reply ?? '';
      });
    } on ApiException catch (error) {
      if (mounted) setState(() => _loadError = error.message);
    }
  }

  /// Tarayıcının kendi oynatıcısında açılır; oynatamadığı biçimi indirir.
  Future<void> _openVideo(String url) async {
    final bool isOpened = await launchUrl(
      ApiConfig.baseUrl.resolve(url),
      mode: LaunchMode.externalApplication,
    ).onError<Exception>((_, __) => false);
    if (!isOpened && mounted) showMessage(context, 'Video açılamadı.');
  }

  Future<void> _save() async {
    if (_isSaving || !_form.currentState!.validate()) return;
    setState(() {
      _isSaving = true;
      _saveError = null;
    });
    try {
      await context.read<RequestRepository>().update(
            widget.requestId,
            status: _status,
            reply: _reply.text.trim(),
            afterPhoto: _status == RequestStatus.cozuldu ? _afterPhoto : null,
            removeAfterPhoto: _isAfterPhotoRemoved,
          );
      if (!mounted) return;
      showMessage(context, 'Talep güncellendi.');
      context.go(PanelRoutes.requests);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _saveError = error.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final AdminRequest? item = _item;

    return UnsavedChangesGuard(
      isDirty: _isDirty,
      isSaving: _isSaving,
      child: PanelScaffold(
        title: item?.details.trackingCode ?? 'Talep',
        body: _loadError != null
            ? PanelList(
                children: [StatusMessage(text: _loadError!, onRetry: _load)],
              )
            : item == null
                ? const Center(child: CircularProgressIndicator())
                : _buildContent(context, item),
      ),
    );
  }

  Widget _buildContent(BuildContext context, AdminRequest item) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final CitizenRequest details = item.details;

    return Form(
      key: _form,
      child: PanelList(
        children: [
          for (final (String label, String? value) in [
            ('Konu', details.category.label),
            ('Açıklama', details.description),
            ('Mahalle', details.neighborhood),
            ('Konum tarifi', item.locationNote),
            ('Ad soyad', item.fullName),
            ('Telefon', item.phone),
            ('Gönderilme', DateFormatter.dateTime(details.createdAt)),
            if (details.rating case final int rating)
              ('Memnuniyet puanı', '$rating / 5'),
          ])
            if (value != null) ...[
              Text(label, style: textTheme.bodySmall),
              SelectableText(value, style: textTheme.bodyLarge),
              const SizedBox(height: AppSpacing.md),
            ],
          if (details.photoIds.isNotEmpty) ...[
            Text('Fotoğraflar', style: textTheme.bodySmall),
            const SizedBox(height: AppSpacing.xs),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                for (final String photoId in details.photoIds)
                  _RequestPhoto(requestId: item.id, photoId: photoId),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          if (item.videoUrl case final String videoUrl) ...[
            Text('Video', style: textTheme.bodySmall),
            const SizedBox(height: AppSpacing.xs),
            Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton.icon(
                onPressed: () => _openVideo(videoUrl),
                icon: const Icon(Icons.play_circle_outline),
                label: const Text('Videoyu izle'),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          const Divider(),
          const SizedBox(height: AppSpacing.md),
          Text('Durum', style: textTheme.titleMedium),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final RequestStatus status in RequestStatus.values)
                ChoiceChip(
                  label: Text(status.label),
                  selected: status == _status,
                  onSelected: (_) => setState(() {
                    _status = status;
                    _isDirty = true;
                  }),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          TextFormField(
            controller: _reply,
            onChanged: (_) {
              if (!_isDirty) setState(() => _isDirty = true);
            },
            decoration: const InputDecoration(
              labelText: 'Vatandaşa yanıt',
              helperText: 'Takip koduyla sorgulayan vatandaş bu metni görür.',
              alignLabelWithHint: true,
              contentPadding: EdgeInsets.all(AppSpacing.lg),
            ),
            minLines: 4,
            maxLines: 10,
            maxLength: 2000,
            validator: (value) => _status == RequestStatus.reddedildi &&
                    (value ?? '').trim().isEmpty
                ? 'Reddedilen talebe gerekçe yazın.'
                : null,
          ),
          if (_status == RequestStatus.cozuldu) ...[
            const SizedBox(height: AppSpacing.md),
            ..._buildAfterPhoto(context, item),
          ],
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

  List<Widget> _buildAfterPhoto(BuildContext context, AdminRequest item) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final Uint8List? picked = _afterPhoto;
    final String? savedId =
        _isAfterPhotoRemoved ? null : item.details.afterPhotoId;

    return [
      Text(
        'Sonrası fotoğrafı (isteğe bağlı)',
        style: textTheme.titleMedium,
      ),
      Text(
        'Takip kodunu bilen herkes görür. Kişilerin yüzü ve araç plakası '
        'görünmesin.',
        style: textTheme.bodySmall,
      ),
      const SizedBox(height: AppSpacing.sm),
      if (picked == null && savedId != null) ...[
        Align(
          alignment: Alignment.centerLeft,
          child: _RequestPhoto(requestId: item.id, photoId: savedId),
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            onPressed: () => setState(() {
              _isAfterPhotoRemoved = true;
              _isDirty = true;
            }),
            child: const Text('Fotoğrafı kaldır'),
          ),
        ),
      ],
      ImageField(
        image: picked == null ? null : MemoryImage(picked),
        onPicked: (bytes) => setState(() {
          _afterPhoto = bytes;
          _isDirty = true;
        }),
        onRemoved: () => setState(() => _afterPhoto = null),
        allowsCamera: true,
      ),
    ];
  }
}

/// Yetkiyle indirilen fotoğraf; dokununca büyür.
class _RequestPhoto extends StatefulWidget {
  const _RequestPhoto({required this.requestId, required this.photoId});

  final String requestId;
  final String photoId;

  @override
  State<_RequestPhoto> createState() => _RequestPhotoState();
}

class _RequestPhotoState extends State<_RequestPhoto> {
  late Future<Uint8List> _photo = _fetch();

  Future<Uint8List> _fetch() => context
      .read<RequestRepository>()
      .fetchPhoto(widget.requestId, widget.photoId);

  void _enlarge(Uint8List bytes) => showDialog<void>(
        context: context,
        builder: (context) => Dialog(
          clipBehavior: Clip.antiAlias,
          child: Stack(
            alignment: Alignment.topRight,
            children: [
              InteractiveViewer(maxScale: 5, child: Image.memory(bytes)),
              IconButton.filled(
                tooltip: 'Kapat',
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close),
              ),
            ],
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => FutureBuilder<Uint8List>(
        future: _photo,
        builder: (context, snapshot) {
          final Uint8List? bytes = snapshot.data;
          if (snapshot.hasError) {
            return StatusMessage(
              text: 'Fotoğraf yüklenemedi.',
              onRetry: () => setState(() {
                _photo = _fetch();
              }),
            );
          }
          if (bytes == null) {
            return const SizedBox.square(
              dimension: 200,
              child: Center(child: CircularProgressIndicator()),
            );
          }
          return Tooltip(
            message: 'Büyüt',
            child: InkWell(
              onTap: () => _enlarge(bytes),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.md),
                child: Image.memory(
                  bytes,
                  height: 200,
                  fit: BoxFit.contain,
                  semanticLabel: 'Talep fotoğrafı',
                ),
              ),
            ),
          );
        },
      );
}
