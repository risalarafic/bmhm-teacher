import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../bloc/study_material_bloc/study_material_bloc.dart';
import '../bloc/study_material_bloc/study_material_bloc_model.dart';
import '../models/study_material.dart';
import '../models/teacher_subject.dart';
import '../service/base_service.dart';
import '../utils/common_methods.dart';
import '../utils/constants/colors.dart';
import '../widgets/ai_chat/skilled_ai_button.dart';
import '../widgets/study_material/new_study_material_sheet.dart';
import '../widgets/study_material/study_material_card.dart';
import '../widgets/study_material/study_material_detail_sheet.dart';
import 'skilled_ai_page.dart';

class StudyMaterialPage extends StatefulWidget {
  const StudyMaterialPage({super.key, required this.bloc});

  final StudyMaterialBloc bloc;

  static Widget create(BuildContext context) {
    final service = Provider.of<BaseService>(context, listen: false);
    return Provider<StudyMaterialBloc>(
      create: (_) => StudyMaterialBloc(service: service),
      child: Consumer<StudyMaterialBloc>(
        builder: (_, bloc, _) => StudyMaterialPage(bloc: bloc),
      ),
      dispose: (_, bloc) => bloc.dispose(),
    );
  }

  @override
  State<StudyMaterialPage> createState() => _StudyMaterialPageState();
}

class _StudyMaterialPageState extends State<StudyMaterialPage> {
  StudyMaterialBloc get bloc => widget.bloc;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      bloc.load(context);
    });
  }

  Future<void> _create(StudyMaterialBlocModel model) async {
    final created = await showNewStudyMaterialSheet(
      context,
      subjects: model.subjects,
      formClass: teacher?.formClass ?? '',
    );
    if (created == null || !mounted) return;
    await bloc.save(created.material, sourcePath: created.sourcePath);
    if (!mounted) return;
    showSnackBarMessage('Study material saved.', context, AppColors.primary);
  }

  Future<void> _open(StudyMaterial material) async {
    final deleted = await showStudyMaterialDetail(context, material);
    if (!deleted || !mounted) return;
    await bloc.delete(material);
    if (!mounted) return;
    showSnackBarMessage('Study material deleted.', context, AppColors.primary);
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<StudyMaterialBlocModel>(
      stream: bloc.modelStream,
      initialData: bloc.current,
      builder: (context, snapshot) {
        final model = snapshot.data ?? StudyMaterialBlocModel();
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle.light,
          child: Scaffold(
            backgroundColor: AppColors.bg,
            appBar: AppBar(
              backgroundColor: AppColors.primary,
              foregroundColor: AppColors.white,
              elevation: 0,
              centerTitle: true,
              leading: IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.arrow_back),
              ),
              title: const Text(
                'Study Material',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 20),
              ),
              actions: [
                TextButton.icon(
                  onPressed: model.isLoading ? null : () => _create(model),
                  icon: Icon(
                    Icons.add,
                    color: model.isLoading
                        ? AppColors.white.withValues(alpha: 0.5)
                        : AppColors.white,
                    size: 20,
                  ),
                  label: Text(
                    'New',
                    style: TextStyle(
                      color: model.isLoading
                          ? AppColors.white.withValues(alpha: 0.5)
                          : AppColors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                    ),
                  ),
                ),
              ],
            ),
            floatingActionButton: SkilledAiButton(
              onPressed: () => open(context, SkilledAiPage.create(context)),
            ),
            body: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (model.subjects.length > 1)
                  _SubjectFilters(
                    subjects: model.subjects,
                    selectedKey: model.subjectKey,
                    onSelect: bloc.selectSubject,
                  ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                  child: Text(
                    _heading(model),
                    style: TextStyle(
                      color: AppColors.primary,
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.6,
                    ),
                  ),
                ),
                Expanded(child: _body(model)),
              ],
            ),
          ),
        );
      },
    );
  }

  String _heading(StudyMaterialBlocModel model) {
    final count = model.visibleMaterials.length;
    if (count == 0) return 'MY MATERIALS';
    final noun = count == 1 ? 'ITEM' : 'ITEMS';
    return 'MY MATERIALS  ·  $count $noun';
  }

  Widget _body(StudyMaterialBlocModel model) {
    if (model.isLoading) {
      return Center(child: CircularProgressIndicator(color: AppColors.primary));
    }
    if (model.error != null && model.materials.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Text(
            model.error!,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.grey, fontSize: 15),
          ),
        ),
      );
    }

    final items = model.visibleMaterials;
    if (items.isEmpty) {
      final subject = model.subjectKey?.split('||').first;
      final title = subject == null || subject.isEmpty
          ? 'No study materials yet.'
          : 'No $subject materials yet.';
      return ListView(
        padding: const EdgeInsets.fromLTRB(32, 48, 32, 96),
        children: [
          Icon(
            Icons.folder_outlined,
            size: 48,
            color: AppColors.primary.withValues(alpha: 0.7),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.textDark,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Tap New to add a note or file for your class.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.grey, fontSize: 14, height: 1.4),
          ),
        ],
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final item = items[index];
        return StudyMaterialCard(material: item, onTap: () => _open(item));
      },
    );
  }
}

class _SubjectFilters extends StatelessWidget {
  const _SubjectFilters({
    required this.subjects,
    required this.selectedKey,
    required this.onSelect,
  });

  final List<TeacherSubject> subjects;
  final String? selectedKey;
  final ValueChanged<String?> onSelect;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
        children: [
          _FilterChip(
            label: 'All',
            selected: selectedKey == null,
            onTap: () => onSelect(null),
          ),
          for (final subject in subjects) ...[
            const SizedBox(width: 8),
            _FilterChip(
              label: subject.classLabel.isEmpty
                  ? subject.name
                  : '${subject.name} · ${subject.classLabel}',
              selected: selectedKey == '${subject.name}||${subject.classLabel}',
              onTap: () => onSelect('${subject.name}||${subject.classLabel}'),
            ),
          ],
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.primary : AppColors.white,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.border,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: selected ? AppColors.white : AppColors.textDark,
            ),
          ),
        ),
      ),
    );
  }
}
