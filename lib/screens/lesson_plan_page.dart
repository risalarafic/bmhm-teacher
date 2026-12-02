import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../bloc/lesson_plan_bloc/lesson_plan_bloc.dart';
import '../bloc/lesson_plan_bloc/lesson_plan_bloc_model.dart';
import '../models/class_routine.dart';
import '../models/lesson_plan.dart';
import '../models/teacher_subject.dart';
import '../service/base_service.dart';
import '../utils/common_methods.dart';
import '../utils/constants/colors.dart';
import '../widgets/ai_chat/skilled_ai_button.dart';
import '../widgets/lesson_plan/lesson_plan_card.dart';
import '../widgets/lesson_plan/lesson_plan_detail_sheet.dart';
import '../widgets/lesson_plan/new_lesson_plan_sheet.dart';
import 'skilled_ai_page.dart';

class LessonPlanPage extends StatefulWidget {
  const LessonPlanPage({super.key, required this.bloc});

  final LessonPlanBloc bloc;

  static Widget create(BuildContext context) {
    final service = Provider.of<BaseService>(context, listen: false);
    return Provider<LessonPlanBloc>(
      create: (_) => LessonPlanBloc(service: service),
      child: Consumer<LessonPlanBloc>(
        builder: (_, bloc, _) => LessonPlanPage(bloc: bloc),
      ),
      dispose: (_, bloc) => bloc.dispose(),
    );
  }

  @override
  State<LessonPlanPage> createState() => _LessonPlanPageState();
}

class _LessonPlanPageState extends State<LessonPlanPage> {
  LessonPlanBloc get bloc => widget.bloc;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      bloc.load(context);
    });
  }

  Future<void> _create(LessonPlanBlocModel model) async {
    final created = await showNewLessonPlanSheet(
      context,
      initialDate: model.selectedDate,
      subjects: model.subjects,
    );
    if (created == null || !mounted) return;
    await bloc.save(created);
    if (!mounted) return;
    showSnackBarMessage('Lesson plan saved.', context, AppColors.primary);
  }

  Future<void> _open(LessonPlan plan) async {
    final deleted = await showLessonPlanDetail(context, plan);
    if (!deleted || !mounted) return;
    await bloc.delete(plan.id);
    if (!mounted) return;
    showSnackBarMessage('Lesson plan deleted.', context, AppColors.primary);
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<LessonPlanBlocModel>(
      stream: bloc.modelStream,
      initialData: bloc.current,
      builder: (context, snapshot) {
        final model = snapshot.data ?? LessonPlanBlocModel();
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
                'Lesson Plan',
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
                _WeekHeader(
                  model: model,
                  onPrevious: () => bloc.shiftWeek(-1),
                  onNext: () => bloc.shiftWeek(1),
                  onSelect: bloc.selectDate,
                ),
                if (model.subjects.length > 1)
                  _SubjectFilters(
                    subjects: model.subjects,
                    selectedKey: model.subjectKey,
                    onSelect: bloc.selectSubject,
                  ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                  child: Text(
                    _dayHeading(model),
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

  String _dayHeading(LessonPlanBlocModel model) {
    final label = DateFormat(
      'EEEE, d MMM',
    ).format(model.selectedDate).toUpperCase();
    final count = model.visiblePlans.length;
    if (count == 0) return label;
    final noun = count == 1 ? 'PLAN' : 'PLANS';
    return '$label  ·  $count $noun';
  }

  Widget _body(LessonPlanBlocModel model) {
    if (model.isLoading) {
      return Center(child: CircularProgressIndicator(color: AppColors.primary));
    }
    if (model.error != null && model.plans.isEmpty) {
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

    final plans = model.visiblePlans;
    if (plans.isEmpty) {
      final day = ClassRoutine.weekdayLabelFor(
        ClassRoutine.selectedWeekdayFor(model.selectedDate),
      );
      final subject = model.subjectKey?.split('||').first;
      final title = subject == null || subject.isEmpty
          ? 'No lesson plan for $day.'
          : 'No $subject lesson plan for $day.';
      return ListView(
        padding: const EdgeInsets.fromLTRB(32, 48, 32, 96),
        children: [
          Icon(
            Icons.edit_calendar_outlined,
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
            'Tap New to add a topic, textbook page, and class activities.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.grey, fontSize: 14, height: 1.4),
          ),
        ],
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
      itemCount: plans.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final plan = plans[index];
        return LessonPlanCard(plan: plan, onTap: () => _open(plan));
      },
    );
  }
}

class _WeekHeader extends StatelessWidget {
  const _WeekHeader({
    required this.model,
    required this.onPrevious,
    required this.onNext,
    required this.onSelect,
  });

  final LessonPlanBlocModel model;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final ValueChanged<DateTime> onSelect;

  @override
  Widget build(BuildContext context) {
    final start = model.weekStart;
    final end = start.add(const Duration(days: 4));
    final label =
        '${DateFormat('d MMM').format(start)} – ${DateFormat('d MMM yyyy').format(end)}';

    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 4),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                onPressed: onPrevious,
                icon: const Icon(Icons.chevron_left),
                color: AppColors.textDark,
              ),
              Expanded(
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                    color: AppColors.textDark,
                  ),
                ),
              ),
              IconButton(
                onPressed: onNext,
                icon: const Icon(Icons.chevron_right),
                color: AppColors.textDark,
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
            child: Row(
              children: [
                for (final date in model.schoolDays)
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(
                        right: date == model.schoolDays.last ? 0 : 6,
                      ),
                      child: _DayChip(
                        date: date,
                        selected: _sameDay(date, model.selectedDate),
                        hasPlans: model.hasPlansOn(date),
                        onTap: () => onSelect(date),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  bool _sameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }
}

class _DayChip extends StatelessWidget {
  const _DayChip({
    required this.date,
    required this.selected,
    required this.hasPlans,
    required this.onTap,
  });

  final DateTime date;
  final bool selected;
  final bool hasPlans;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final weekday = ClassRoutine.apiWeekday(date) ?? 1;
    final color = selected ? AppColors.white : AppColors.textDark;
    return Material(
      color: selected ? AppColors.primary : AppColors.white,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            children: [
              Text(
                ClassRoutine.weekdayShortFor(weekday),
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                  color: color,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '${date.day}',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 14,
                  color: color,
                ),
              ),
              const SizedBox(height: 4),
              Container(
                width: 5,
                height: 5,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: hasPlans
                      ? (selected ? AppColors.white : AppColors.primary)
                      : Colors.transparent,
                ),
              ),
            ],
          ),
        ),
      ),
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
      height: 44,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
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
