import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../bloc/assessment_bloc/assessment_bloc.dart';
import '../bloc/assessment_bloc/assessment_bloc_model.dart';
import '../models/assessment.dart';
import '../service/base_service.dart';
import '../utils/common_methods.dart';
import '../utils/constants/colors.dart';
import '../widgets/assessment/assessment_card.dart';
import '../widgets/assessment/new_assessment_sheet.dart';
import 'assessment_marks_page.dart';

class AssessmentPage extends StatefulWidget {
  const AssessmentPage({super.key, required this.bloc});

  final AssessmentBloc bloc;

  static Widget create(BuildContext context) {
    final service = Provider.of<BaseService>(context, listen: false);
    return Provider<AssessmentBloc>(
      create: (_) => AssessmentBloc(service: service),
      child: Consumer<AssessmentBloc>(
        builder: (_, bloc, _) => AssessmentPage(bloc: bloc),
      ),
      dispose: (_, bloc) => bloc.dispose(),
    );
  }

  @override
  State<AssessmentPage> createState() => _AssessmentPageState();
}

class _AssessmentPageState extends State<AssessmentPage> {
  AssessmentBloc get bloc => widget.bloc;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      bloc.load(context);
    });
  }

  Future<void> _create(AssessmentBlocModel model) async {
    final created = await showNewAssessmentSheet(
      context,
      subjects: model.subjects,
      formClass: model.formClass,
      roster: model.roster,
    );
    if (created == null || !mounted) return;
    await bloc.save(created);
    if (!mounted) return;
    showSnackBarMessage('Assessment saved.', context, AppColors.primary);
  }

  void _open(Assessment assessment) {
    open(context, AssessmentMarksPage(bloc: bloc, assessmentId: assessment.id));
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AssessmentBlocModel>(
      stream: bloc.modelStream,
      initialData: bloc.current,
      builder: (context, snapshot) {
        final model = snapshot.data ?? AssessmentBlocModel();
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle.light,
          child: Scaffold(
            backgroundColor: AppColors.bg,
            appBar: AppBar(
              backgroundColor: AppColors.primary,
              foregroundColor: AppColors.white,
              elevation: 0,
              leading: IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.arrow_back),
              ),
              title: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Assessment',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 20),
                  ),
                  if (model.formClass.isNotEmpty)
                    Text(
                      model.formClass,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: Colors.white70,
                      ),
                    ),
                ],
              ),
            ),
            floatingActionButton: Material(
              color: AppColors.primary,
              elevation: 4,
              shadowColor: Colors.black26,
              borderRadius: BorderRadius.circular(28),
              child: InkWell(
                onTap: model.isLoading ? null : () => _create(model),
                borderRadius: BorderRadius.circular(28),
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.add, color: AppColors.white, size: 20),
                      SizedBox(width: 6),
                      Text(
                        'New',
                        style: TextStyle(
                          color: AppColors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            body: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _TypeFilters(
                  selected: model.typeFilter,
                  onSelect: bloc.selectType,
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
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

  String _heading(AssessmentBlocModel model) {
    final count = model.visibleAssessments.length;
    if (model.typeFilter != null) {
      final noun = count == 1 ? 'ASSESSMENT' : 'ASSESSMENTS';
      return '${model.typeFilter!.toUpperCase()}  ·  $count $noun';
    }
    if (count == 0) return 'MY ASSESSMENTS';
    final noun = count == 1 ? 'ASSESSMENT' : 'ASSESSMENTS';
    return 'MY ASSESSMENTS  ·  $count $noun';
  }

  Widget _body(AssessmentBlocModel model) {
    if (model.isLoading) {
      return Center(child: CircularProgressIndicator(color: AppColors.primary));
    }
    if (model.error != null && model.assessments.isEmpty) {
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

    final items = model.visibleAssessments;
    if (items.isEmpty) {
      final filtered = model.typeFilter != null;
      return ListView(
        padding: const EdgeInsets.fromLTRB(32, 48, 32, 96),
        children: [
          Icon(
            Icons.fact_check_outlined,
            size: 48,
            color: AppColors.primary.withValues(alpha: 0.7),
          ),
          const SizedBox(height: 12),
          Text(
            filtered ? 'No ${model.typeFilter} yet.' : 'No assessments yet.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.textDark,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Tap New to record a class test, quiz, project, or oral mark.',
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
        return AssessmentCard(assessment: item, onTap: () => _open(item));
      },
    );
  }
}

class _TypeFilters extends StatelessWidget {
  const _TypeFilters({required this.selected, required this.onSelect});

  final String? selected;
  final ValueChanged<String?> onSelect;

  @override
  Widget build(BuildContext context) {
    final options = ['All', ...AssessmentTypes.values];
    return SizedBox(
      height: 48,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
        itemCount: options.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final label = options[index];
          final isAll = label == 'All';
          final isSelected = isAll ? selected == null : selected == label;
          return Material(
            color: isSelected ? AppColors.primary : AppColors.white,
            borderRadius: BorderRadius.circular(20),
            child: InkWell(
              onTap: () => onSelect(isAll ? null : label),
              borderRadius: BorderRadius.circular(20),
              child: Container(
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isSelected ? AppColors.primary : AppColors.border,
                  ),
                ),
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: isSelected ? AppColors.white : AppColors.textDark,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
