import 'package:flutter/material.dart';

enum StudioPage {
  dashboard('Dashboard', Icons.space_dashboard_outlined, 'Workspace'),
  profile('Profile & hero', Icons.person_outline, 'Content'),
  about('About', Icons.article_outlined, 'Content'),
  skills('Skills', Icons.auto_awesome_outlined, 'Content'),
  experience('Experience', Icons.work_outline, 'Content'),
  projects('Projects', Icons.grid_view_outlined, 'Content'),
  education('Education', Icons.school_outlined, 'Content'),
  certifications('Certifications', Icons.workspace_premium_outlined, 'Content'),
  achievements('Achievements', Icons.emoji_events_outlined, 'Content'),
  services('Services', Icons.handyman_outlined, 'Content'),
  resume('Resume', Icons.description_outlined, 'Content'),
  contact('Contact & enquiries', Icons.mail_outline, 'Content'),
  appearance('Appearance Studio', Icons.palette_outlined, 'Design studio'),
  layout('Layout Builder', Icons.view_quilt_outlined, 'Design studio'),
  media('Media Library', Icons.perm_media_outlined, 'Design studio'),
  seo('SEO', Icons.travel_explore, 'Design studio'),
  settings('Settings', Icons.settings_outlined, 'Design studio'),
  history('Version history', Icons.history, 'Design studio');

  const StudioPage(this.label, this.icon, this.group);
  final String label;
  final IconData icon;
  final String group;
  String get path => '/admin/$name';

  static StudioPage at(String path) => StudioPage.values.firstWhere(
    (page) => page.path == path,
    orElse: () => dashboard,
  );
}
