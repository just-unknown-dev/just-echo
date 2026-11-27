import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';

/// "12.3 MB", rounded for people.
String formatMegabytes(int bytes) {
  final mb = bytes / 1000000;
  return mb >= 10 ? '${mb.round()} MB' : '${mb.toStringAsFixed(1)} MB';
}

/// "1.3 GB" for big downloads, else megabytes.
String formatDownloadSize(int bytes) =>
    bytes >= 1000000000 ? '${(bytes / 1e9).toStringAsFixed(1)} GB' : formatMegabytes(bytes);

/// The shared look of a Settings entry for an optional, downloadable model:
/// icon, title and explanation, then download progress, a notice, a small
/// print line and buttons.
class ModelTileLayout extends StatelessWidget {
  const ModelTileLayout({
    super.key,
    required this.icon,
    required this.title,
    required this.body,
    this.trailing,
    this.progress,
    this.notices = const [],
    this.footnote,
    this.actions = const [],
  });

  final IconData icon;
  final String title;
  final String body;

  /// Beside the title, e.g. an on/off switch.
  final Widget? trailing;

  /// Download progress (0..1), or null for no bar.
  final double? progress;

  /// Banners under the text, e.g. why the device can't run the model.
  final List<Widget> notices;

  final String? footnote;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final muted = context.text.bodySmall?.copyWith(color: context.colors.onSurfaceVariant);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 2, right: 16),
                child: Icon(icon, color: context.colors.onSurfaceVariant),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(child: Text(title, style: context.text.titleMedium)),
                        ?trailing,
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(body, style: context.text.bodyMedium?.copyWith(color: context.colors.onSurfaceVariant)),
                    if (progress != null) ...[
                      const SizedBox(height: 10),
                      LinearProgressIndicator(value: progress, borderRadius: BorderRadius.circular(4)),
                    ],
                    for (final n in notices) Padding(padding: const EdgeInsets.only(top: 10), child: n),
                    if (footnote != null) ...[
                      const SizedBox(height: 8),
                      Text(footnote!, style: muted),
                    ],
                  ],
                ),
              ),
            ],
          ),
          if (actions.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Wrap(
                alignment: WrapAlignment.end,
                spacing: 8,
                runSpacing: 4,
                children: actions,
              ),
            ),
        ],
      ),
    );
  }
}
