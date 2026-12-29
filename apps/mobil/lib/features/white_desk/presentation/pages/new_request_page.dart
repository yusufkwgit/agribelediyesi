import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../shared/widgets/module_page.dart';
import '../../../account/data/account_session.dart';
import '../../../city_guide/data/models/city_guide.dart';
import '../../../city_guide/data/models/city_place.dart';
import '../../../city_guide/data/repositories/city_guide_repository.dart';
import '../../data/media_picker.dart';
import '../../data/repositories/white_desk_repository.dart';
import '../providers/white_desk_provider.dart';
import '../widgets/media_fields.dart';

/// Yeni talep formu.
class NewRequestPage extends StatefulWidget {
  const NewRequestPage({super.key});

  @override
  State<NewRequestPage> createState() => _NewRequestPageState();
}

class _NewRequestPageState extends State<NewRequestPage> {
  static const String _otherNeighborhood = 'Diğer';
  static const int _minDescriptionLength = 10;
  static const int _maxDescriptionLength = 1000;
  static final RegExp _nonDigits = RegExp(r'\D');
  static final RegExp _phonePattern = RegExp(r'^0?[2-5]\d{9}$');

  final GlobalKey<FormState> _form = GlobalKey<FormState>();
  final TextEditingController _locationNote = TextEditingController();
  final TextEditingController _description = TextEditingController();
  late final TextEditingController _fullName = TextEditingController(
    text: context.read<AccountSession>().user?.fullName,
  );
  final TextEditingController _phone = TextEditingController();

  List<String> _neighborhoods = const [_otherNeighborhood];
  RequestCategory? _category;
  String? _neighborhood;
  List<Uint8List> _photos = const [];
  RequestVideo? _video;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _fullName; // Hesaptaki ad form açılırken okunur.
    _loadNeighborhoods();
  }

  @override
  void dispose() {
    _locationNote.dispose();
    _description.dispose();
    _fullName.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _loadNeighborhoods() async {
    try {
      final CityGuide guide =
          await context.read<CityGuideRepository>().fetchGuide();
      if (!mounted) return;
      setState(() {
        _neighborhoods = [
          for (final CityPlace place in guide.places) place.name,
          _otherNeighborhood,
        ];
      });
    } on Exception {
      // Liste alınamazsa "Diğer" seçilip konum tarif edilebilir.
    }
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (_isSubmitting || !_form.currentState!.validate()) return;

    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    setState(() => _isSubmitting = true);
    try {
      final CitizenRequest request =
          await context.read<WhiteDeskProvider>().submit(
        (
          category: _category!,
          neighborhood: _neighborhood!,
          locationNote: _locationNote.text.trim(),
          description: _description.text.trim(),
          fullName: _fullName.text.trim(),
          phone: _phone.text.replaceAll(_nonDigits, ''),
          photos: _photos,
          video: _video,
        ),
      );
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            'Talebiniz alındı. Takip kodunuz: ${request.trackingCode}',
          ),
        ),
      );
      context.pushReplacement(AppRoutes.whiteDeskRequest(request.trackingCode));
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      messenger.showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  /// Listede olmayan yer yalnızca tarifle bulunabilir.
  String? _validateLocationNote(String? value) =>
      _neighborhood == _otherNeighborhood && (value ?? '').trim().isEmpty
          ? 'İlçe, mahalle veya yakın bir nokta yazın.'
          : null;

  static String? _validateDescription(String? value) =>
      (value ?? '').trim().length < _minDescriptionLength
          ? 'En az $_minDescriptionLength karakter yazın.'
          : null;

  static String? _validatePhone(String? value) =>
      _phonePattern.hasMatch((value ?? '').replaceAll(_nonDigits, ''))
          ? null
          : 'Geçerli bir telefon numarası girin.';

  @override
  Widget build(BuildContext context) {
    return ModulePage(
      title: 'Yeni Talep',
      subtitle: 'Beyaz Masa',
      fallbackRoute: AppRoutes.whiteDesk,
      children: [
        Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Field(
                label: 'Konu',
                child: DropdownButtonFormField<RequestCategory>(
                  value: _category,
                  isExpanded: true,
                  hint: const Text('Konu seçin'),
                  items: [
                    for (final RequestCategory item in RequestCategory.values)
                      DropdownMenuItem(value: item, child: Text(item.label)),
                  ],
                  onChanged: (value) => _category = value,
                  validator: (value) => value == null ? 'Konu seçin.' : null,
                ),
              ),
              _Field(
                label: 'Mahalle',
                child: DropdownButtonFormField<String>(
                  value: _neighborhood,
                  isExpanded: true,
                  hint: const Text('Mahalle seçin'),
                  items: [
                    for (final String item in _neighborhoods)
                      DropdownMenuItem(value: item, child: Text(item)),
                  ],
                  onChanged: (value) => _neighborhood = value,
                  validator: (value) => value == null ? 'Mahalle seçin.' : null,
                ),
              ),
              _Field(
                label: 'Konum tarifi (isteğe bağlı)',
                child: TextFormField(
                  key: const ValueKey<String>('request-location'),
                  controller: _locationNote,
                  maxLength: 300,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    hintText: 'Cadde, sokak veya yakın bir nokta',
                    counterText: '',
                  ),
                  validator: _validateLocationNote,
                ),
              ),
              _Field(
                label: 'Açıklama',
                child: TextFormField(
                  key: const ValueKey<String>('request-description'),
                  controller: _description,
                  minLines: 4,
                  maxLines: 8,
                  maxLength: _maxDescriptionLength,
                  decoration: const InputDecoration(
                    hintText: 'Talebinizi kısaca anlatın',
                  ),
                  validator: _validateDescription,
                ),
              ),
              _Field(
                label: 'Fotoğraf (isteğe bağlı, en fazla '
                    '${MediaPicker.maxPhotos})',
                child: PhotosField(
                  photos: _photos,
                  onChanged: _isSubmitting
                      ? null
                      : (value) => setState(() => _photos = value),
                ),
              ),
              _Field(
                label: 'Video (isteğe bağlı)',
                child: VideoField(
                  video: _video,
                  onChanged: _isSubmitting
                      ? null
                      : (value) => setState(() => _video = value),
                ),
              ),
              _Field(
                label: 'Telefon',
                child: TextFormField(
                  key: const ValueKey<String>('request-phone'),
                  controller: _phone,
                  keyboardType: TextInputType.phone,
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp('[0-9 ]')),
                  ],
                  decoration: const InputDecoration(hintText: '05__ ___ __ __'),
                  validator: _validatePhone,
                ),
              ),
              _Field(
                label: 'Ad soyad (isteğe bağlı)',
                child: TextFormField(
                  key: const ValueKey<String>('request-name'),
                  controller: _fullName,
                  maxLength: 150,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(counterText: ''),
                ),
              ),
              Text(
                'Bilgileriniz, fotoğraf ve videonuz yalnızca talebinizle '
                'ilgilenen belediye personeline gösterilir. Video, çekildiği '
                'yerin konumunu içerebilir.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: AppSpacing.lg),
              if (_isSubmitting && _video != null) ...[
                const LinearProgressIndicator(),
                const SizedBox(height: AppSpacing.xs),
                const Text(
                  'Video yükleniyor. Bağlantınıza göre birkaç dakika '
                  'sürebilir, uygulamayı kapatmayın.',
                ),
                const SizedBox(height: AppSpacing.lg),
              ],
              FilledButton(
                onPressed: _isSubmitting ? null : _submit,
                style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
                child: Text(
                  _isSubmitting ? 'Gönderiliyor...' : 'Talebi Gönder',
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Üstünde etiketi olan form alanı.
class _Field extends StatelessWidget {
  const _Field({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(label, style: AppTextStyles.labelLarge),
          const SizedBox(height: AppSpacing.xs),
          child,
        ],
      ),
    );
  }
}
