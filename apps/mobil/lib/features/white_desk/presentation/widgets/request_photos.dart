import 'dart:typed_data';

import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/localization/app_language.dart';
import '../../../../core/widgets/section_header.dart';
import '../providers/white_desk_provider.dart';

/// Vatandaşın "Öncesi" ve belediyenin "Sonrası" fotoğrafları, iki sütunda.
class RequestPhotos extends StatelessWidget {
  const RequestPhotos({super.key, required this.request});

  final CitizenRequest request;

  @override
  Widget build(BuildContext context) {
    final String? afterId = request.afterPhotoId;
    final List<(String id, String label)> photos = [
      for (final String id in request.photoIds) (id, context.tr('Öncesi')),
    ];
    // Sonuç, ilk fotoğrafın yanında durur.
    if (afterId != null) {
      photos.insert(
        photos.isEmpty ? 0 : 1,
        (afterId, context.tr('Sonrası')),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          title: afterId == null
              ? context.tr('Gönderdiğiniz Fotoğraflar')
              : request.photoIds.isEmpty
                  ? context.tr('Sonuç Fotoğrafı')
                  : context.tr('Öncesi ve Sonrası'),
        ),
        const SizedBox(height: AppSpacing.md),
        LayoutBuilder(
          builder: (context, constraints) {
            final double width = photos.length == 1
                ? constraints.maxWidth
                : ((constraints.maxWidth - AppSpacing.md) / 2).floorToDouble();
            return Wrap(
              spacing: AppSpacing.md,
              runSpacing: AppSpacing.md,
              children: [
                for (final (String id, String label) in photos)
                  SizedBox(
                    key: ValueKey<String>(id),
                    width: width,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (afterId != null) ...[
                          Text(
                            label,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: AppSpacing.xs),
                        ],
                        _Photo(
                          code: request.trackingCode,
                          photoId: id,
                          label: label,
                        ),
                      ],
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

/// Yetkiyle indirilen fotoğraf; dokununca büyür.
class _Photo extends StatefulWidget {
  const _Photo({
    required this.code,
    required this.photoId,
    required this.label,
  });

  final String code;
  final String photoId;
  final String label;

  @override
  State<_Photo> createState() => _PhotoState();
}

class _PhotoState extends State<_Photo> {
  late Future<Uint8List> _bytes = _fetch();

  Future<Uint8List> _fetch() =>
      context.read<WhiteDeskProvider>().fetchPhoto(widget.code, widget.photoId);

  void _enlarge(Uint8List bytes) => showDialog<void>(
        context: context,
        builder: (context) => Dialog.fullscreen(
          backgroundColor: Colors.black,
          child: SafeArea(
            child: Stack(
              fit: StackFit.expand,
              children: [
                InteractiveViewer(
                  maxScale: 5,
                  child: Image.memory(bytes, semanticLabel: widget.label),
                ),
                Align(
                  alignment: Alignment.topRight,
                  child: IconButton.filled(
                    tooltip: context.tr('Kapat'),
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ),
              ],
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1,
      child: Material(
        color: context.palette.surfaceHigh,
        borderRadius: BorderRadius.circular(AppRadius.md),
        clipBehavior: Clip.antiAlias,
        child: FutureBuilder<Uint8List>(
          future: _bytes,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            final Uint8List? bytes = snapshot.data;
            if (bytes == null) {
              return InkWell(
                onTap: () => setState(() {
                  _bytes = _fetch();
                }),
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  child: Center(
                    child: Text(
                      context.tr(
                        'Fotoğraf yüklenemedi. Yeniden denemek için dokunun.',
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              );
            }
            return Tooltip(
              message: context.tr('Büyüt'),
              child: InkWell(
                onTap: () => _enlarge(bytes),
                child: Ink.image(
                  image: MemoryImage(bytes),
                  fit: BoxFit.cover,
                  child: Semantics(image: true, label: widget.label),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
