import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../utils/common_methods.dart';
import '../utils/constants/colors.dart';
import '../widgets/homework/task_item_card.dart';
import '../widgets/messages/new_broadcast_sheet.dart';
import 'chat_page.dart';

class MessagesPage extends StatefulWidget {
  const MessagesPage({super.key, this.initialTab = 0});

  final int initialTab;

  @override
  State<MessagesPage> createState() => _MessagesPageState();
}

class _MessagesPageState extends State<MessagesPage> {
  late int _tabIndex;

  final _chats = [
    _ChatThread(
      name: 'Mr. Amin',
      relation: 'Parent of Fahad Amin',
      preview: 'Thank you, sir.',
      timeLabel: '9:15 AM',
      unread: 1,
      messages: const [
        ChatMessage(
          text: 'Please remind Fahad about the lab notebook for tomorrow.',
          fromTeacher: true,
          timeLabel: '9:02 AM',
        ),
        ChatMessage(
          text: 'Thank you, sir.',
          fromTeacher: false,
          timeLabel: '9:15 AM',
        ),
      ],
    ),
    _ChatThread(
      name: 'Mrs. Akther',
      relation: 'Parent of Tanzina Akther',
      preview: 'Will she get the homework ...',
      timeLabel: 'Yesterday',
      messages: const [
        ChatMessage(
          text: 'Tanzina was absent yesterday. Will she get the homework from someone in class?',
          fromTeacher: false,
          timeLabel: 'Yesterday',
        ),
      ],
    ),
    _ChatThread(
      name: 'Mr. Hasan',
      relation: 'Parent of Rakib Hasan',
      preview: 'Okay, noted.',
      timeLabel: 'Mon',
      messages: const [
        ChatMessage(
          text: 'Please sign the permission slip for the science trip.',
          fromTeacher: true,
          timeLabel: 'Mon',
        ),
        ChatMessage(
          text: 'Okay, noted.',
          fromTeacher: false,
          timeLabel: 'Mon',
        ),
      ],
    ),
  ];

  final _broadcasts = [
    BroadcastItem(
      title: 'Holiday notice',
      details: 'School will remain closed this Friday.',
      audience: 'All classes',
      dateLabel: 'Today',
    ),
  ];

  bool get _isChats => _tabIndex == 0;

  @override
  void initState() {
    super.initState();
    _tabIndex = widget.initialTab;
  }

  Future<void> _openChat(_ChatThread chat) async {
    setState(() => chat.unread = 0);
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ChatPage(
          name: chat.name,
          relation: chat.relation,
          initialMessages: chat.messages,
          onMessageSent: (text) {
            setState(() {
              chat.preview = text;
              chat.timeLabel = 'Now';
              chat.messages = [
                ...chat.messages,
                ChatMessage(
                  text: text,
                  fromTeacher: true,
                  timeLabel: 'Now',
                ),
              ];
            });
          },
        ),
      ),
    );
  }

  Future<void> _newBroadcast() async {
    final created = await showNewBroadcastSheet(context);
    if (created == null || !mounted) return;
    setState(() => _broadcasts.insert(0, created));
    if (!mounted) return;
    showSnackBarMessage('Broadcast sent.', context, AppColors.primary);
  }

  @override
  Widget build(BuildContext context) {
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
            'Messages',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 20,
            ),
          ),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(48),
            child: Row(
              children: [
                _TabLabel(
                  label: 'Chats',
                  selected: _isChats,
                  onTap: () => setState(() => _tabIndex = 0),
                ),
                _TabLabel(
                  label: 'Broadcast',
                  selected: !_isChats,
                  onTap: () => setState(() => _tabIndex = 1),
                ),
              ],
            ),
          ),
        ),
        floatingActionButton: _isChats
            ? null
            : Material(
                color: AppColors.primary,
                elevation: 4,
                shadowColor: Colors.black26,
                borderRadius: BorderRadius.circular(28),
                child: InkWell(
                  onTap: _newBroadcast,
                  borderRadius: BorderRadius.circular(28),
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.campaign, color: AppColors.white, size: 20),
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
        body: _isChats ? _chatsList() : _broadcastList(),
      ),
    );
  }

  Widget _chatsList() {
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      itemCount: _chats.length,
      itemBuilder: (context, index) {
        return _ChatCard(
          chat: _chats[index],
          onTap: () => _openChat(_chats[index]),
        );
      },
    );
  }

  Widget _broadcastList() {
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
      itemCount: _broadcasts.length,
      itemBuilder: (context, index) {
        final item = _broadcasts[index];
        return TaskItemCard(
          title: item.title,
          details: item.details,
          badge: item.audience,
          dateLabel: item.dateLabel,
        );
      },
    );
  }
}

class _ChatThread {
  _ChatThread({
    required this.name,
    required this.relation,
    required this.preview,
    required this.timeLabel,
    required this.messages,
    this.unread = 0,
  });

  final String name;
  final String relation;
  String preview;
  String timeLabel;
  int unread;
  List<ChatMessage> messages;

  String get initial {
    final parts = name
        .replaceAll(RegExp(r'^(Mr|Mrs|Ms|Dr)\.?\s+', caseSensitive: false), '')
        .trim();
    if (parts.isEmpty) return name.isEmpty ? '?' : name[0].toUpperCase();
    return parts[0].toUpperCase();
  }
}

class _ChatCard extends StatelessWidget {
  const _ChatCard({required this.chat, required this.onTap});

  final _ChatThread chat;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 46,
                  height: 46,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    chat.initial,
                    style: const TextStyle(
                      color: AppColors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 18,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        chat.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textDark,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        chat.relation,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        chat.preview,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.grey,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      chat.timeLabel,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                    if (chat.unread > 0) ...[
                      const SizedBox(height: 8),
                      Container(
                        width: 22,
                        height: 22,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          shape: BoxShape.circle,
                        ),
                        child: Text(
                          '${chat.unread}',
                          style: const TextStyle(
                            color: AppColors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TabLabel extends StatelessWidget {
  const _TabLabel({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 10, bottom: 10),
              child: Text(
                label,
                style: TextStyle(
                  color: selected
                      ? AppColors.white
                      : AppColors.white.withValues(alpha: 0.55),
                  fontSize: 15,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
                ),
              ),
            ),
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              height: 3,
              width: selected ? 72 : 0,
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
