import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data.dart';
import '../strings.dart';

final privacyUrl = Uri.parse('$dataBase/privacy.html');
final impressumUrl = Uri.parse('$dataBase/impressum.html');

/// Privacy policy and Impressum links (Play user-data policy, § 5 DDG).
class LegalLinks extends StatelessWidget {
  const LegalLinks({super.key, this.color});
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final style = TextButton.styleFrom(foregroundColor: color, textStyle: const TextStyle(fontSize: 13, decoration: TextDecoration.underline));
    return Wrap(
      alignment: WrapAlignment.center,
      children: [
        TextButton(key: const ValueKey('privacyLink'), style: style, onPressed: () => launchUrl(privacyUrl, mode: LaunchMode.externalApplication), child: Text(tx(context, 'privacy'))),
        TextButton(key: const ValueKey('impressumLink'), style: style, onPressed: () => launchUrl(impressumUrl, mode: LaunchMode.externalApplication), child: Text(tx(context, 'impressum'))),
      ],
    );
  }
}
