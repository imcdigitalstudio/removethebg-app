import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../theme.dart';
import '../widgets.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});
  static const site = 'https://removethebg.com';

  @override
  Widget build(BuildContext context) {
    Widget row(IconData i, String t, String url) => ListTile(
          leading: Icon(i, color: Pal.ink),
          title: Text(t, style: const TextStyle(fontWeight: FontWeight.w700, color: Pal.ink, fontSize: 16)),
          trailing: const Icon(Icons.chevron_right_rounded, color: Pal.dim),
          onTap: () => launchUrl(Uri.parse(url), mode: LaunchMode.inAppBrowserView),
        );
    return Scaffold(
      appBar: AppBar(title: const Text('About')),
      body: ListView(children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(20, 8, 20, 16),
          child: Row(children: [
            Logo(size: 56),
            SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('RemoveTheBG', style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800, color: Pal.ink)),
                Text('By IMC DIGITAL STUDIO', style: TextStyle(color: Pal.muted, fontWeight: FontWeight.w600)),
              ]),
            ),
          ]),
        ),
        const Divider(),
        row(Icons.help_outline_rounded, 'Help', '$site/help/'),
        row(Icons.mail_outline_rounded, 'Contact us', '$site/contact/'),
        row(Icons.lock_outline_rounded, 'Privacy policy', '$site/privacy/'),
        row(Icons.description_outlined, 'Terms of use', '$site/terms/'),
        const Divider(),
        const Padding(
          padding: EdgeInsets.fromLTRB(20, 12, 20, 0),
          child: Text(
              'Your photo is sent to our server and our cutout service only to remove its background. Finished pictures are made on your iPhone.',
              style: TextStyle(color: Pal.muted, fontSize: 14, height: 1.4, fontWeight: FontWeight.w500)),
        ),
      ]),
    );
  }
}
