import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../data/content/privacy_policy.dart';

/// The privacy policy, readable offline inside the app.
class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final body = context.text.bodyLarge?.copyWith(height: 1.5);
    return Scaffold(
      appBar: AppBar(title: const Text('Privacy policy')),
      body: PageBody(
        children: [
          Text(
            'Last updated $privacyPolicyUpdated',
            style: context.text.bodyMedium?.copyWith(color: context.colors.onSurfaceVariant),
          ),
          for (final section in privacyPolicy) ...[
            const SizedBox(height: 22),
            Text(section.heading, style: context.text.titleMedium),
            const SizedBox(height: 8),
            for (final p in section.paragraphs)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: p.startsWith('• ')
                    ? Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('•  ', style: body),
                          Expanded(child: Text(p.substring(2), style: body)),
                        ],
                      )
                    : Text(p, style: body),
              ),
          ],
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}
