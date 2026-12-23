import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/constants/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../shared/widgets/module_page.dart';
import '../../../city_guide/data/models/city_guide.dart';
import '../../../city_guide/data/models/city_place.dart';
import '../../../city_guide/data/repositories/city_guide_repository.dart';
import '../../data/models/citizen_request.dart';
import '../providers/white_desk_provider.dart';
import '../widgets/prototype_notice.dart';

/// Yeni talep formu.
class NewRequestPage extends StatefulWidget {
  const NewRequestPage({super.key});

  @override
  State<NewRequestPage> createState() => _NewRequestPageState();
}

class _NewRequestPageState extends State<NewRequestPage> {
  static const String _otherNeighborhood = 'Diğer';
  static const int _minDescriptionLength = 10;
  static const int _maxDescriptionLength = 500;
  static final RegExp _nonDigits = RegExp(r'\D');
  static final RegExp _phonePattern = RegExp(r'^0?[2-5]\d{9}$');

  final GlobalKey<FormState> _form = GlobalKey<FormState>();
  final TextEditingController _address = TextEditingController();
  final TextEditingController _description = TextEditingController();
  final TextEditingController _fullName = TextEditingController();
  final TextEditingController _phone = TextEditingController();

  List<String> _neighborhoods = const [_otherNeighborhood];
  RequestCategory? _category;
  String? _neighborhood;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _loadNeighborhoods();
  }

  @override
  void dispose() {
    _address.dispose();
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
      // Liste alınamazsa "Diğer" seçilip adres alanı doldurulabilir.
    }
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (_isSubmitting || !_form.currentState!.validate()) return;

    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    setState(() => _isSubmitting = true);
    final CitizenRequest? request =
        await context.read<WhiteDeskProvider>().submit(
              RequestDetails(
                category: _category!,
                neighborhood: _neighborhood!,
                address: _address.text.trim(),
                description: _description.text.trim(),
                fullName: _fullName.text.trim(),
                phone: _phone.text.trim(),
              ),
            );
    if (!mounted) return;

    if (request == null) {
      setState(() => _isSubmitting = false);
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Talep oluşturulamadı. Lütfen tekrar deneyin.'),
        ),
      );
      return;
    }
    context.pushReplacement(AppRoutes.whiteDeskRequest(request.trackingNumber));
  }

  static String? _required(String? value) =>
      value == null || value.trim().isEmpty ? 'Bu alan zorunludur.' : null;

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
        const PrototypeNotice(),
        const SizedBox(height: AppSpacing.lg),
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
                label: 'Adres tarifi',
                child: TextFormField(
                  key: const ValueKey<String>('request-address'),
                  controller: _address,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    hintText: 'Cadde, sokak veya yakın bir nokta',
                  ),
                  validator: _required,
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
                label: 'Ad soyad',
                child: TextFormField(
                  key: const ValueKey<String>('request-name'),
                  controller: _fullName,
                  textInputAction: TextInputAction.next,
                  textCapitalization: TextCapitalization.words,
                  validator: _required,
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
              FilledButton(
                onPressed: _isSubmitting ? null : _submit,
                style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
                child: Text(
                  _isSubmitting ? 'Oluşturuluyor...' : 'Talebi Oluştur',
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
