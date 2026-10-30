import 'package:flutter/material.dart';

import '../../core/brand/app_brand.dart';
import '../../core/l10n/l10n_scope.dart';
import 'widgets/profile_sub_screen.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return ProfileSubScreenScaffold(
      title: s.aboutBrand(AppBrand.name),
      children: [
        ProfileNoteCard(
          text: s.aboutBody(AppBrand.name),
        ),
        ProfileInfoCard(
          title: s.appSection,
          rows: [
            (s.nameLabel, AppBrand.partnerName),
            (s.taglineLabel, AppBrand.tagline),
            (s.versionLabel, '1.0.0'),
            (s.marketLabel, 'Aminabad, Lucknow'),
          ],
        ),
        ProfileInfoCard(
          title: s.companySection,
          rows: [
            (s.support, 'support@lanecart.in'),
            (s.websiteLabel, 'www.lanecart.in'),
          ],
        ),
      ],
    );
  }
}
