part of 'portal.dart';

extension _Conversations on _ThreadState {
  String label(String fa, String en) => _t(context, fa, en);
  Future<bool> confirmRemoval() async =>
      await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text(label('از تاریخچه حذف شود؟', 'Remove from history?')),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: Text(label('لغو', 'Cancel')),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: Text(label('حذف', 'Delete')),
            ),
          ],
        ),
      ) ??
      false;

  Future<void> switchChat([String? id]) async {
    if (sending || switching) return;
    setState(() => switching = true);
    try {
      final r = id == null
          ? await widget.session.call('conversations', {'action': 'create'})
          : {'id': id};
      if (!mounted) return;
      setState(() {
        widget.session.currentChat = r['id'] as String;
        widget.session.answers.clear();
        widget.session.evidence.clear();
        editor.clear();
        pending = null;
        pdf = null;
        error = null;
        useMeds = false;
        verifying = false;
        multi = false;
        parent = null;
        olderTurns = false;
      });
      await loadAssistantHistory();
    } catch (e) {
      failed(e);
    } finally {
      if (mounted) setState(() => switching = false);
    }
  }

  Future<void> historySheet() async {
    try {
      final result = await widget.session.call('conversations', {
        'action': 'list',
      });
      if (!mounted) return;
      final rows = (result['items'] as List).cast<Map>();
      String filter = '';
      final choice = await showModalBottomSheet<List>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        showDragHandle: true,
        builder: (c) => StatefulBuilder(
          builder: (c, update) => Padding(
            padding: EdgeInsets.fromLTRB(
              18,
              0,
              18,
              MediaQuery.viewInsetsOf(c).bottom,
            ),
            child: SizedBox(
              height: MediaQuery.sizeOf(c).height * .65,
              child: Column(
                children: [
                  TextField(
                    decoration: InputDecoration(
                      prefixIcon: const Icon(Icons.search),
                      hintText: label('جست‌وجو در عنوان‌ها', 'Search titles'),
                    ),
                    onChanged: (v) => update(() => filter = v.toLowerCase()),
                  ),
                  Expanded(
                    child: ListView(
                      children: [
                        for (final row in rows)
                          if (row['title'].toString().toLowerCase().contains(
                            filter,
                          ))
                            ListTile(
                              selected: row['id'] == widget.session.currentChat,
                              leading: const Icon(
                                Icons.chat_bubble_outline_rounded,
                              ),
                              title: Text(
                                row['title'],
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              subtitle: Text(
                                MaterialLocalizations.of(c).formatMediumDate(
                                  DateTime.fromMillisecondsSinceEpoch(
                                    row['updated'] * 1000,
                                  ),
                                ),
                              ),
                              onTap: () => Navigator.pop(c, ['open', row]),
                              trailing: PopupMenuButton<String>(
                                onSelected: (v) => Navigator.pop(c, [v, row]),
                                itemBuilder: (_) => [
                                  PopupMenuItem(
                                    value: 'rename',
                                    child: Text(label('تغییر نام', 'Rename')),
                                  ),
                                  PopupMenuItem(
                                    value: 'delete',
                                    child: Text(label('حذف', 'Delete')),
                                  ),
                                ],
                              ),
                            ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      if (choice == null || !mounted) return;
      final row = choice.last as Map;
      final id = row['id'] as String;
      if (choice.first == 'open') {
        await switchChat(id);
        return;
      }
      String? title;
      if (choice.first == 'rename') {
        var value = row['title'] as String;
        title = await showDialog<String>(
          context: context,
          builder: (c) => AlertDialog(
            content: TextFormField(
              initialValue: value,
              maxLength: 64,
              onChanged: (v) => value = v,
            ),
            actions: [
              FilledButton(
                onPressed: () => Navigator.pop(c, value.trim()),
                child: Text(label('ذخیره', 'Save')),
              ),
            ],
          ),
        );
        if (title == null || title.isEmpty) return;
      } else if (!await confirmRemoval())
        return;
      await widget.session.call('conversations', {
        'action': choice.first,
        'id': id,
        if (title != null) 'title': title,
      });
      if (!mounted) return;
      if (choice.first == 'delete' && widget.session.currentChat == id) {
        await switchChat('');
      } else if (widget.session.currentChat == id) {
        await loadAssistantHistory();
      }
    } catch (e) {
      failed(e);
    }
  }

  Widget chatHeader() => Row(
    children: [
      IconButton(
        tooltip: label('تاریخچه', 'History'),
        onPressed: sending || switching ? null : historySheet,
        icon: const Icon(Icons.history_rounded),
      ),
      Expanded(
        child: Text(
          title15.isEmpty ? label('گفت‌وگو', 'Chat') : title15,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.titleSmall,
        ),
      ),
      TextButton.icon(
        onPressed: sending || switching ? null : () => switchChat(),
        icon: const Icon(Icons.add_comment_outlined, size: 18),
        label: Text(label('گفت‌وگوی جدید', 'New chat')),
      ),
    ],
  );

  Widget startPanel() {
    final professional = [
      'physician',
      'pharmacist',
    ].contains(widget.session.user?['role']);
    final prompts = [
      professional
          ? label('مرور شواهد نارسایی قلبی', 'Review heart failure evidence')
          : label(
              'فشار خون را چطور اندازه بگیرم؟',
              'How do I measure blood pressure?',
            ),
      label('عوارض متفورمین چیست؟', 'What are metformin side effects?'),
    ];
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(
              radius: 25,
              backgroundColor: Theme.of(context).colorScheme.primaryContainer,
              child: const Icon(Icons.auto_awesome_outlined),
            ),
            const SizedBox(height: 12),
            Text(
              label(
                'چه چیزی را بررسی کنیم؟',
                'What would you like to explore?',
              ),
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 14),
            for (final prompt in prompts)
              ActionChip(
                avatar: const Icon(Icons.arrow_outward, size: 17),
                label: Text(prompt),
                onPressed: sending || switching
                    ? null
                    : () {
                        editor.text = prompt;
                        send();
                      },
              ),
          ],
        ),
      ),
    );
  }

  Widget turnTools(Map info, String q, String answer) {
    final id = info['turn_id'];
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (info['created'] is int)
          Text(
            TimeOfDay.fromDateTime(
              DateTime.fromMillisecondsSinceEpoch(info['created'] * 1000),
            ).format(context),
            style: Theme.of(context).textTheme.labelSmall,
          ),
        IconButton(
          tooltip: label('کپی', 'Copy'),
          icon: const Icon(Icons.copy_outlined, size: 18),
          onPressed: () => Clipboard.setData(ClipboardData(text: answer)),
        ),
        if (id != null)
          PopupMenuButton<String>(
            enabled: !sending,
            onSelected: (v) async {
              try {
                if (v == 'delete') {
                  if (!await confirmRemoval()) return;
                  await widget.session.call('conversations', {
                    'action': 'remove_turn',
                    'id': widget.session.currentChat,
                    'turn': id,
                  });
                  if (mounted) {
                    setState(() {
                      parent = null;
                    });
                    await loadAssistantHistory();
                  }
                } else {
                  setState(() {
                    parent = v == 'reply' ? id : null;
                    pending = null;
                    editor.text = v == 'reply' ? '' : q;
                  });
                  if (v == 'again') await send();
                }
              } catch (e) {
                failed(e);
              }
            },
            itemBuilder: (_) => [
              PopupMenuItem(
                value: 'reply',
                child: Text(label('پاسخ به این نوبت', 'Reply')),
              ),
              PopupMenuItem(
                value: 'edit',
                child: Text(
                  label('ویرایش به‌صورت سؤال تازه', 'Edit as new question'),
                ),
              ),
              PopupMenuItem(
                value: 'again',
                child: Text(label('پاسخ دوباره', 'Regenerate')),
              ),
              PopupMenuItem(
                value: 'delete',
                child: Text(label('حذف این نوبت', 'Delete turn')),
              ),
            ],
          ),
      ],
    );
  }

  Widget sourceList(List<String> refs) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      for (final ref in refs) ...[
        SelectableText(ref, textDirection: TextDirection.ltr),
        for (final link in RegExp(r'https://[^\s|]+').allMatches(ref))
          TextButton.icon(
            icon: const Icon(Icons.open_in_new, size: 16),
            label: Text(Uri.tryParse(link.group(0)!)?.host ?? 'HTTPS'),
            onPressed: () async {
              try {
                await openSource(link.group(0)!);
              } catch (e) {
                failed(e);
              }
            },
          ),
        const Divider(),
      ],
    ],
  );
}

Widget _formattedAnswer(String text, Color ink) {
  final chunks = text.split('\x60\x60\x60');
  return Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      for (var i = 0; i < chunks.length; i++)
        if (i.isOdd)
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              IconButton(
                icon: const Icon(Icons.copy, size: 16),
                tooltip: 'Copy',
                onPressed: () =>
                    Clipboard.setData(ClipboardData(text: chunks[i])),
              ),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: SelectableText(
                  chunks[i],
                  textDirection: TextDirection.ltr,
                  style: TextStyle(fontFamily: 'monospace', color: ink),
                ),
              ),
            ],
          )
        else
          for (final line in chunks[i].trim().split('\n'))
            if (line.startsWith('|'))
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: SelectableText(
                  line,
                  style: TextStyle(fontFamily: 'monospace', color: ink),
                ),
              )
            else
              SelectableText.rich(
                TextSpan(
                  style: TextStyle(
                    height: 1.65,
                    color: ink,
                    fontWeight: line.startsWith('#') ? FontWeight.bold : null,
                  ),
                  children: [
                    for (final match
                        in RegExp(r'\*\*[^*]+\*\*|[^*]+|\*').allMatches(
                          line
                              .replaceFirst(RegExp(r'^#{1,6}\s+'), '')
                              .replaceFirst(RegExp(r'^- '), '• '),
                        ))
                      if (match.group(0)!.startsWith('**'))
                        TextSpan(
                          text: match.group(0)!.replaceAll('**', ''),
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        )
                      else
                        TextSpan(text: match.group(0)),
                  ],
                ),
              ),
    ],
  );
}
