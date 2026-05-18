import 'package:flutter/material.dart';

class FeatureItem {
  const FeatureItem({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.routeName,
    required this.tint,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final String routeName;
  final Color tint;
}

class EducationTopic {
  const EducationTopic({
    required this.tabLabel,
    required this.title,
    required this.description,
    required this.highlightTitle,
    required this.bullets,
  });

  final String tabLabel;
  final String title;
  final String description;
  final String highlightTitle;
  final List<String> bullets;
}

class GuideStep {
  const GuideStep({
    required this.number,
    required this.title,
    required this.description,
    required this.icon,
  });

  final int number;
  final String title;
  final String description;
  final IconData icon;
}

class ReminderItem {
  const ReminderItem({
    required this.title,
    required this.description,
    required this.timeLabel,
    required this.statusLabel,
    required this.icon,
  });

  final String title;
  final String description;
  final String timeLabel;
  final String statusLabel;
  final IconData icon;
}
