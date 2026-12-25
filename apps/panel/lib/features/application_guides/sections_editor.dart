import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter/material.dart';

/// Rehberin başlıkları: ekleme, sürükleyerek sıralama, düzenleme ve silme.
class SectionsEditor extends StatelessWidget {
  const SectionsEditor({
    super.key,
    required this.sections,
    required this.onChanged,
  });

  final List<GuideSection> sections;
  final ValueChanged<List<GuideSection>> onChanged;

  void _reorder(int from, int to) {
    final List<GuideSection> items = [...sections];
    final GuideSection section = items.removeAt(from);
    items.insert(to > from ? to - 1 : to, section);
    onChanged(items);
  }

  /// [index] yoksa yeni başlık ekler.
  Future<void> _edit(BuildContext context, [int? index]) async {
    final GuideSection? section = await showDialog<GuideSection>(
      context: context,
      // Yanlışlıkla dışarı tıklanınca yazılan metin kaybolmasın.
      barrierDismissible: false,
      builder: (_) => _SectionDialog(
        section: index == null ? null : sections[index],
      ),
    );
    if (section == null) return;
    onChanged(
      index == null
          ? [...sections, section]
          : ([...sections]..[index] = section),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (sections.isEmpty)
          Text(
            'Henüz başlık yok. Örneğin “Gerekli belgeler” ekleyin.',
            style: Theme.of(context).textTheme.bodySmall,
          )
        else
          ReorderableListView(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            buildDefaultDragHandles: false,
            onReorder: _reorder,
            children: [
              for (final (int index, GuideSection section) in sections.indexed)
                ListTile(
                  key: ObjectKey(section),
                  contentPadding: EdgeInsets.zero,
                  onTap: () => _edit(context, index),
                  leading: ReorderableDragStartListener(
                    index: index,
                    child: const Tooltip(
                      message: 'Sürükleyerek sırala',
                      child: Icon(Icons.drag_handle),
                    ),
                  ),
                  title: Text('${index + 1}. ${section.title}'),
                  subtitle: Text(
                    section.lines.map((line) => line.text).join(' · '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: IconButton(
                    tooltip: 'Başlığı kaldır',
                    onPressed: () => onChanged([...sections]..removeAt(index)),
                    icon: const Icon(Icons.close),
                  ),
                ),
            ],
          ),
        const SizedBox(height: AppSpacing.md),
        Align(
          alignment: Alignment.centerLeft,
          child: OutlinedButton.icon(
            onPressed: () => _edit(context),
            icon: const Icon(Icons.add, size: 18),
            label: const Text('Başlık ekle'),
          ),
        ),
      ],
    );
  }
}

class _SectionDialog extends StatefulWidget {
  const _SectionDialog({required this.section});

  final GuideSection? section;

  @override
  State<_SectionDialog> createState() => _SectionDialogState();
}

class _SectionDialogState extends State<_SectionDialog> {
  final GlobalKey<FormState> _form = GlobalKey<FormState>();
  late final TextEditingController _title =
      TextEditingController(text: widget.section?.title);
  late final TextEditingController _body =
      TextEditingController(text: widget.section?.body);

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    Navigator.pop(
      context,
      GuideSection(title: _title.text.trim(), body: _body.text.trim()),
    );
  }

  static String? _required(String? value) =>
      (value ?? '').trim().isEmpty ? 'Bu alan zorunludur.' : null;

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text(
          widget.section == null ? 'Yeni başlık' : 'Başlığı düzenle',
        ),
        scrollable: true,
        content: Form(
          key: _form,
          child: SizedBox(
            width: 600,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: AppSpacing.sm),
                TextFormField(
                  controller: _title,
                  maxLength: 200,
                  decoration: const InputDecoration(
                    labelText: 'Başlık',
                    hintText: 'Gerekli belgeler',
                  ),
                  validator: _required,
                ),
                const SizedBox(height: AppSpacing.sm),
                TextFormField(
                  controller: _body,
                  minLines: 8,
                  maxLines: 14,
                  maxLength: 5000,
                  decoration: const InputDecoration(
                    labelText: 'Metin',
                    alignLabelWithHint: true,
                    contentPadding: EdgeInsets.all(AppSpacing.lg),
                    helperText: 'Madde yapmak için satıra tire ve boşlukla '
                        'başlayın: “- Kimlik fotokopisi”.',
                    helperMaxLines: 2,
                  ),
                  validator: _required,
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Vazgeç'),
          ),
          FilledButton(onPressed: _save, child: const Text('Tamam')),
        ],
      );
}
