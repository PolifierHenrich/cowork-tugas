import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/ui.dart';
import '../../auth/data/auth_error.dart';
import '../data/group_models.dart';
import '../data/groups_repository.dart';
import 'group_widgets.dart';

/// Layar "C1 · Buat grup" di Figma.
class CreateGroupScreen extends ConsumerStatefulWidget {
  const CreateGroupScreen({super.key});

  @override
  ConsumerState<CreateGroupScreen> createState() => _CreateGroupScreenState();
}

class _CreateGroupScreenState extends ConsumerState<CreateGroupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _desc = TextEditingController();
  GroupColor _color = GroupColor.blue;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _name.addListener(() => setState(() {})); // pratinjau inisial ikut berubah
  }

  @override
  void dispose() {
    _name.dispose();
    _desc.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      final id = await ref.read(groupsRepositoryProvider).createGroup(
            name: _name.text.trim(),
            description: _desc.text.trim(),
            color: _color,
          );
      refreshGroups(ref);
      if (!mounted) return;
      showMessage(context, 'Grup dibuat. Undang teman-temanmu!');
      context.pushReplacement('/groups/$id/invite');
    } catch (e) {
      if (mounted) showMessage(context, authErrorMessage(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final previewName = _name.text.trim().isEmpty ? 'Grup' : _name.text.trim();
    return Scaffold(
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 12, 24, 0),
                child: AppTopBar(title: 'Grup baru', onBack: () => context.pop()),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
                  children: [
                    Center(child: GroupTile(name: previewName, color: _color, size: 96)),
                    const SizedBox(height: 24),
                    AppTextField(
                      label: 'Nama grup',
                      controller: _name,
                      hint: 'Kelompok 3 Basis Data',
                      icon: Icons.groups_outlined,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      validator: (v) => (v == null || v.trim().isEmpty) ? 'Nama grup wajib diisi' : null,
                    ),
                    const SizedBox(height: 14),
                    AppTextField(
                      label: 'Mata kuliah / deskripsi (opsional)',
                      controller: _desc,
                      hint: 'Basis Data — Kelas B',
                      icon: Icons.menu_book_outlined,
                      textCapitalization: TextCapitalization.sentences,
                      onSubmitted: (_) => _submit(),
                    ),
                    const SizedBox(height: 20),
                    Text('Warna grup', style: AppText.caption.copyWith(color: c.textSecondary)),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        for (final color in GroupColor.values)
                          Semantics(
                            label: 'Warna ${color.name}',
                            selected: color == _color,
                            button: true,
                            child: GestureDetector(
                              onTap: () => setState(() => _color = color),
                              child: Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: groupSolid(color, c),
                                  shape: BoxShape.circle,
                                  border: color == _color ? Border.all(color: c.textPrimary, width: 3) : null,
                                ),
                                child: color == _color ? Icon(Icons.check_rounded, color: c.onPrimary, size: 20) : null,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                child: PrimaryButton(label: 'Buat grup', loading: _loading, onPressed: _submit),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
