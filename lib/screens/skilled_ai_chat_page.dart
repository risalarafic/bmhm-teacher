import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../bloc/skilled_ai_bloc/skilled_ai_bloc.dart';
import '../models/skilled_ai_document.dart';
import '../bloc/skilled_ai_bloc/skilled_ai_bloc_model.dart';
import '../models/skilled_ai.dart';
import '../provider/theme_provider.dart';
import '../utils/common_methods.dart';
import '../utils/constants/colors.dart';
import '../widgets/ai_chat/ai_activity_tile.dart';
import '../widgets/ai_chat/ai_message_card.dart';

class SkilledAiChatPage extends StatefulWidget {
  const SkilledAiChatPage({super.key, required this.bloc});

  final SkilledAiBloc bloc;

  @override
  State<SkilledAiChatPage> createState() => _SkilledAiChatPageState();
}

class _SkilledAiChatPageState extends State<SkilledAiChatPage> {
  SkilledAiBloc get bloc => widget.bloc;

  final _composer = TextEditingController();
  final _scroll = ScrollController();
  late final StreamSubscription<SkilledAiBlocModel> _subscription;
  String? _picked;
  bool _collecting = true;

  @override
  void initState() {
    super.initState();
    _subscription = bloc.modelStream.listen((_) => _scrollToEnd());
    _scrollToEnd();
  }

  @override
  void dispose() {
    _subscription.cancel();
    _composer.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    });
  }

  Future<void> _send() async {
    final text = _composer.text.trim();
    if (text.isEmpty || bloc.current.isReplying || !bloc.current.hasSelection) {
      return;
    }
    _composer.clear();
    if (bloc.current.messages.isEmpty) {
      bloc.updateDraft(text);
      final started = await bloc.startConversation();
      if (!started || !mounted) return;
      setState(() => _collecting = false);
      return;
    }
    await bloc.send(text);
  }

  void _commitPick(SkilledAiBlocModel model) {
    final picked = _picked;
    if (picked == null || model.isReplying || model.hasSelection) return;
    setState(() => _picked = null);
    if (model.grade == null) {
      bloc.selectGrade(picked);
    } else if (model.subject == null) {
      bloc.selectSubject(picked);
    } else {
      bloc.selectActivity(
        skilledAiActivityChoices
            .firstWhere((choice) => choice.activity.label == picked)
            .activity,
      );
    }
  }

  void _newChat() {
    _composer.clear();
    bloc.newChat();
    setState(() {
      _picked = null;
      _collecting = true;
    });
  }

  Future<void> _copy(String text) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    showSnackBarMessage('Response copied.', context, AppColors.primary);
  }

  String _downloadKey(AiChatMessage message) {
    final id = message.documentId?.trim() ?? '';
    if (skilledAiDocumentIdOk(id)) return id;
    return 'missing:${message.id}';
  }

  Future<void> _download(AiChatMessage message) async {
    final outcome = await bloc.downloadDocument(message.id);
    if (!mounted || outcome == null) return;
    showSnackBarMessage(
      outcome.message,
      context,
      outcome.ok ? AppColors.primary : AppColors.red,
    );
  }

  Future<void> _share(AiChatMessage message) async {
    final outcome = await bloc.shareDocument(message.id);
    if (!mounted || outcome == null) return;
    showSnackBarMessage(
      outcome.message,
      context,
      outcome.ok ? AppColors.primary : AppColors.red,
    );
  }

  @override
  Widget build(BuildContext context) {
    context.watch<ThemeProvider>();
    return StreamBuilder<SkilledAiBlocModel>(
      stream: bloc.modelStream,
      initialData: bloc.current,
      builder: (context, snapshot) {
        final model = snapshot.data ?? bloc.current;
        final waitingLabel = model.awaitingDocument
            ? 'Skilled AI is creating your document...'
            : 'Skilled AI is writing...';
        final choosing = _collecting && model.messages.isEmpty && !model.hasSelection;
        final showIntake = _collecting || model.messages.isNotEmpty;
        final turns = showIntake ? _intakeTurns(model) : const <_IntakeTurn>[];
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle.light,
          child: Scaffold(
            backgroundColor: AppColors.bg,
            appBar: AppBar(
              backgroundColor: AppColors.primary,
              foregroundColor: AppColors.white,
              elevation: 0,
              toolbarHeight: 74,
              centerTitle: false,
              titleSpacing: 0,
              leading: IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.arrow_back),
              ),
              title: _TeacherGreeting(name: teacher?.name),
              actions: [
                TextButton(
                  onPressed: model.isReplying ? null : _newChat,
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.white,
                    disabledForegroundColor: Colors.white38,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                  ),
                  child: const Text(
                    'New Chat',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ),
            body: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: Column(
                  children: [
                    if (model.contextLabel.isNotEmpty)
                      _ContextBar(label: model.contextLabel),
                    Expanded(
                      child: model.messages.isEmpty && turns.isEmpty && !model.isReplying
                          ? const Center(
                              child: Padding(
                                padding: EdgeInsets.symmetric(horizontal: 32),
                                child: Text(
                                  'Ask a question for this class.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: AppColors.grey,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            )
                          : ListView.separated(
                              controller: _scroll,
                              padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                              itemCount: turns.length +
                                  model.messages.length +
                                  (model.isReplying ? 1 : 0),
                              separatorBuilder: (_, _) => const SizedBox(height: 12),
                              itemBuilder: (context, index) {
                                if (index < turns.length) {
                                  return _IntakeBubble(turn: turns[index]);
                                }
                                final messageIndex = index - turns.length;
                                if (messageIndex >= model.messages.length) {
                                  return AiTypingIndicator(label: waitingLabel);
                                }
                                final message = model.messages[messageIndex];
                                final downloadKey = _downloadKey(message);
                                return AiMessageCard(
                                  message: message,
                                  onCopy: () => _copy(message.text),
                                  download: model.downloads[downloadKey],
                                  onDownload: () => _download(message),
                                  onShare: () => _share(message),
                                  onRetry: message.canRetry && !model.isReplying
                                      ? bloc.retry
                                      : null,
                                );
                              },
                            ),
                    ),
                    if (choosing)
                      _ChoiceComposer(
                        hint: _choiceHint(model),
                        value: _picked,
                        options: _choiceOptions(model),
                        enabled: !model.isReplying,
                        onChanged: (value) => setState(() => _picked = value),
                        onSend: () => _commitPick(model),
                      )
                    else
                      _Composer(
                        controller: _composer,
                        enabled: !model.isReplying,
                        followUp: model.messages.isNotEmpty,
                        onSend: _send,
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  List<_IntakeTurn> _intakeTurns(SkilledAiBlocModel model) {
    final turns = <_IntakeTurn>[
      const _IntakeTurn('First, which grade is this for?', fromTeacher: false),
    ];
    final grade = model.grade;
    if (grade == null) return turns;
    turns.add(_IntakeTurn(grade, fromTeacher: true));
    turns.add(const _IntakeTurn('Which subject is this for?', fromTeacher: false));
    final subject = model.subject;
    if (subject == null) return turns;
    turns.add(_IntakeTurn(subject, fromTeacher: true));
    turns.add(const _IntakeTurn('What should I help you create?', fromTeacher: false));
    final activity = model.activity;
    if (activity == null) return turns;
    turns.add(_IntakeTurn(activity.label, fromTeacher: true));
    turns.add(
      _IntakeTurn(
        activity == SkilledAiActivity.chat
            ? 'What would you like to ask?'
            : 'What topic should this cover?',
        fromTeacher: false,
      ),
    );
    return turns;
  }

  String _choiceHint(SkilledAiBlocModel model) {
    if (model.grade == null) return 'Select grade';
    if (model.subject == null) return 'Select subject';
    return 'Select activity';
  }

  List<String> _choiceOptions(SkilledAiBlocModel model) {
    if (model.grade == null) return skilledAiGrades;
    if (model.subject == null) return skilledAiSubjects;
    return [for (final choice in skilledAiActivityChoices) choice.activity.label];
  }
}

class _IntakeTurn {
  const _IntakeTurn(this.text, {required this.fromTeacher});

  final String text;
  final bool fromTeacher;
}

class _IntakeBubble extends StatelessWidget {
  const _IntakeBubble({required this.turn});

  final _IntakeTurn turn;

  @override
  Widget build(BuildContext context) {
    final mine = turn.fromTeacher;
    final width = MediaQuery.sizeOf(context).width;
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: width > 720 ? 460 : width * 0.78),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: mine ? AppColors.primary : AppColors.white,
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(18),
              topRight: const Radius.circular(18),
              bottomLeft: Radius.circular(mine ? 18 : 6),
              bottomRight: Radius.circular(mine ? 6 : 18),
            ),
            border: mine ? null : Border.all(color: AppColors.border),
          ),
          child: Text(
            turn.text,
            style: TextStyle(
              color: mine ? AppColors.white : AppColors.textDark,
              fontSize: 15,
              fontWeight: FontWeight.w600,
              height: 1.35,
            ),
          ),
        ),
      ),
    );
  }
}

class _ChoiceComposer extends StatelessWidget {
  const _ChoiceComposer({
    required this.hint,
    required this.value,
    required this.options,
    required this.enabled,
    required this.onChanged,
    required this.onSend,
  });

  final String hint;
  final String? value;
  final List<String> options;
  final bool enabled;
  final ValueChanged<String?> onChanged;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    final canSend = enabled && value != null;
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
        decoration: const BoxDecoration(
          color: AppColors.white,
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: Row(
          children: [
            Expanded(
              child: Container(
                height: 48,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: AppColors.fieldBg,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    isExpanded: true,
                    value: value,
                    hint: Text(
                      hint,
                      style: const TextStyle(
                        color: AppColors.grey,
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    icon: const Icon(Icons.keyboard_arrow_down_rounded, color: AppColors.grey),
                    style: const TextStyle(
                      color: AppColors.textDark,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                    items: [
                      for (final option in options)
                        DropdownMenuItem(value: option, child: Text(option)),
                    ],
                    onChanged: enabled ? onChanged : null,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Material(
              color: canSend ? AppColors.primary : AppColors.grey,
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: canSend ? onSend : null,
                child: const Padding(
                  padding: EdgeInsets.all(12),
                  child: Icon(Icons.send_rounded, color: AppColors.white, size: 20),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TeacherGreeting extends StatelessWidget {
  const _TeacherGreeting({required this.name});

  final String? name;

  @override
  Widget build(BuildContext context) {
    final trimmed = name?.trim() ?? '';
    final hello = trimmed.isEmpty ? 'Hello' : 'Hello, $trimmed';
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Flexible(
              child: Text(
                hello,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  height: 1.15,
                ),
              ),
            ),
            const SizedBox(width: 6),
            ClipOval(
              child: Transform.scale(
                scale: 1.18,
                child: Image.asset(
                  'assets/images/skilled_ai.jpg',
                  width: 24,
                  height: 24,
                  fit: BoxFit.cover,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        const Text(
          'Your AI Teaching Assistant for smarter & faster teaching.',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: Colors.white70,
            fontSize: 11,
            height: 1.25,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

class _ContextBar extends StatelessWidget {
  const _ContextBar({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: const BoxDecoration(
        color: AppColors.white,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Text(
        label.isEmpty ? 'Class context' : label,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          color: AppColors.textDark,
          fontSize: 13,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _Composer extends StatelessWidget {
  const _Composer({
    required this.controller,
    required this.enabled,
    required this.followUp,
    required this.onSend,
  });

  final TextEditingController controller;
  final bool enabled;
  final bool followUp;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
        decoration: const BoxDecoration(
          color: AppColors.white,
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: controller,
                enabled: enabled,
                minLines: 1,
                maxLines: 4,
                textInputAction: TextInputAction.send,
                onSubmitted: enabled ? (_) => onSend() : null,
                style: const TextStyle(
                  color: AppColors.textDark,
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                ),
                decoration: InputDecoration(
                  hintText: followUp ? 'Ask a follow-up' : 'Ask a question for this class',
                  hintStyle: const TextStyle(
                    color: AppColors.grey,
                    fontWeight: FontWeight.w500,
                  ),
                  filled: true,
                  fillColor: AppColors.fieldBg,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Material(
              color: enabled ? AppColors.primary : AppColors.grey,
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: enabled ? onSend : null,
                child: const Padding(
                  padding: EdgeInsets.all(12),
                  child: Icon(Icons.send_rounded, color: AppColors.white, size: 20),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
