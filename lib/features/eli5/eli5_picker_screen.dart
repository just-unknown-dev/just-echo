import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../app/router.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../data/content_library.dart';
import '../../data/models/content.dart';
import '../../data/models/session.dart';
import '../../services/analysis/key_terms.dart';

class Eli5PickerScreen extends StatelessWidget {
  const Eli5PickerScreen({super.key});

  @override
  Widget build(BuildContext context) => DefaultTabController(
    length: 3,
    child: Scaffold(
      appBar: AppBar(
        title: const Text("Explain Like I'm Five"),
        actions: [
          IconButton(
            tooltip: 'Surprise me',
            icon: const Icon(Icons.casino_outlined),
            onPressed: () {
              final topics = ContentLibrary.topics;
              final t = topics[Random().nextInt(topics.length)];
              context.push(Routes.eli5Topic(t.id));
            },
          ),
        ],
        bottom: const TabBar(
          tabs: [
            Tab(text: 'Library'),
            Tab(text: 'Your topic'),
            Tab(text: 'From notes'),
          ],
        ),
      ),
      body: const TabBarView(children: [_LibraryTab(), _CustomTab(), _NotesTab()]),
    ),
  );
}

class _LibraryTab extends StatefulWidget {
  const _LibraryTab();

  @override
  State<_LibraryTab> createState() => _LibraryTabState();
}

class _LibraryTabState extends State<_LibraryTab> {
  String? _category;

  @override
  Widget build(BuildContext context) {
    final topics = ContentLibrary.topics.where((t) => _category == null || t.category == _category).toList();
    return PageBody(
      children: [
        const SizedBox(height: 8),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: const Text('All'),
                  selected: _category == null,
                  onSelected: (_) => setState(() => _category = null),
                ),
              ),
              for (final c in ContentLibrary.topicCategories)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(c),
                    selected: _category == c,
                    onSelected: (_) => setState(() => _category = c),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        LayoutBuilder(
          builder: (context, c) {
            final cols = c.maxWidth >= 600 ? 2 : 1;
            final w = (c.maxWidth - (cols - 1) * 10) / cols;
            return Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final t in topics) SizedBox(width: w, child: _TopicCard(topic: t)),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _TopicCard extends StatelessWidget {
  const _TopicCard({required this.topic});
  final Eli5Topic topic;

  @override
  Widget build(BuildContext context) => Card(
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: () => context.push(Routes.eli5Topic(topic.id)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(topic.title, style: context.text.titleMedium),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      TagChip(topic.category, color: context.echo.mode(PracticeMode.eli5)),
                      const SizedBox(width: 10),
                      DifficultyDots(topic.difficulty),
                    ],
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: context.colors.outline),
          ],
        ),
      ),
    ),
  );
}

class _CustomTab extends StatefulWidget {
  const _CustomTab();

  @override
  State<_CustomTab> createState() => _CustomTabState();
}

class _CustomTabState extends State<_CustomTab> {
  final _topic = TextEditingController();
  final _jargon = TextEditingController();

  @override
  void dispose() {
    _topic.dispose();
    _jargon.dispose();
    super.dispose();
  }

  void _start() {
    final title = _topic.text.trim();
    if (title.isEmpty) return;
    final jargon = _jargon.text.split(',').map((s) => s.trim()).where((s) => s.isNotEmpty).toList();
    context.push(Routes.eli5Custom(title, jargon: jargon));
  }

  @override
  Widget build(BuildContext context) => PageBody(
    children: [
      const SizedBox(height: 12),
      Text('Bring something from your work', style: context.text.titleLarge),
      const SizedBox(height: 6),
      Text(
        'A project, a process, a tool your team uses. If you can explain it to a five-year-old, '
        'you can explain it to anyone.',
        style: context.text.bodyMedium?.copyWith(color: context.colors.onSurfaceVariant),
      ),
      const SizedBox(height: 20),
      TextField(
        controller: _topic,
        textCapitalization: TextCapitalization.sentences,
        decoration: const InputDecoration(
          labelText: 'Topic',
          hintText: 'e.g. Our quarterly data migration',
        ),
        onSubmitted: (_) => _start(),
        onChanged: (_) => setState(() {}),
      ),
      const SizedBox(height: 12),
      TextField(
        controller: _jargon,
        decoration: const InputDecoration(
          labelText: 'Words to avoid (optional)',
          hintText: 'Comma-separated, e.g. ETL, schema, pipeline',
        ),
      ),
      const SizedBox(height: 20),
      FilledButton.icon(
        onPressed: _topic.text.trim().isEmpty ? null : _start,
        icon: const Icon(Icons.play_arrow_rounded),
        label: const Text('Start explaining'),
      ),
    ],
  );
}

class _NotesTab extends StatefulWidget {
  const _NotesTab();

  @override
  State<_NotesTab> createState() => _NotesTabState();
}

class _NotesTabState extends State<_NotesTab> {
  final _notes = TextEditingController();
  List<String> _terms = const [];
  String? _picked;

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  void _extract() {
    FocusScope.of(context).unfocus();
    setState(() {
      _terms = KeyTermExtractor.extract(_notes.text);
      _picked = _terms.isEmpty ? null : _terms.first;
    });
  }

  @override
  Widget build(BuildContext context) => PageBody(
    children: [
      const SizedBox(height: 12),
      Text('Paste your notes', style: context.text.titleLarge),
      const SizedBox(height: 6),
      Text(
        'Meeting notes, a doc, a slide. Just Echo picks out the terms worth explaining. '
        'Nothing leaves your device.',
        style: context.text.bodyMedium?.copyWith(color: context.colors.onSurfaceVariant),
      ),
      const SizedBox(height: 16),
      TextField(
        controller: _notes,
        minLines: 6,
        maxLines: 12,
        decoration: const InputDecoration(hintText: 'Paste text here...', alignLabelWithHint: true),
        onChanged: (_) => setState(() {}),
      ),
      const SizedBox(height: 12),
      OutlinedButton.icon(
        onPressed: _notes.text.trim().length < 20 ? null : _extract,
        icon: const Icon(Icons.auto_awesome_outlined),
        label: const Text('Find key terms'),
      ),
      if (_terms.isNotEmpty) ...[
        const SectionHeader('Pick one to explain', top: 24),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final t in _terms)
              ChoiceChip(
                label: Text(t),
                selected: _picked == t,
                onSelected: (_) => setState(() => _picked = t),
              ),
          ],
        ),
        const SizedBox(height: 20),
        FilledButton.icon(
          onPressed: _picked == null
              ? null
              : () => context.push(Routes.eli5Custom(
                    _picked!,
                    // The other terms are likely jargon too; watch for them.
                    jargon: _terms.where((t) => t != _picked).toList(),
                  )),
          icon: const Icon(Icons.play_arrow_rounded),
          label: Text(_picked == null ? 'Start explaining' : 'Explain "$_picked"'),
        ),
      ],
    ],
  );
}
