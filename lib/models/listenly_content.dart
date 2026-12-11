import 'package:flutter/material.dart';

enum ContentCategory {
  all('All', Icons.local_fire_department_rounded),
  stories('Audio Stories', Icons.theater_comedy_rounded),
  dramas('Audio Dramas', Icons.podcasts_rounded),
  summaries('15-Min Summaries', Icons.bolt_rounded),
  motivation('Motivation', Icons.fitness_center_rounded),
  spiritual('Spiritual', Icons.temple_hindu_rounded),
  learning('Learning', Icons.school_rounded),
  kids('Kids', Icons.child_care_rounded);

  final String label;
  final IconData icon;
  const ContentCategory(this.label, this.icon);
}

enum ContentLanguage {
  all('All Languages', 'All'),
  tamil('Tamil', 'தமிழ்'),
  english('English', 'English'),
  hindi('Hindi', 'हिंदी'),
  telugu('Telugu', 'తెలుగు'),
  malayalam('Malayalam', 'മലയാളം'),
  kannada('Kannada', 'ಕನ್ನಡ');

  final String name;
  final String nativeName;
  const ContentLanguage(this.name, this.nativeName);
}

class ListenlyEpisode {
  final String id;
  final String seriesId;
  final int episodeNumber;
  final String title;
  final String description;
  final double duration; // in seconds
  final bool isFree;
  final int coinCost;
  final String releaseDate;

  ListenlyEpisode({
    required this.id,
    required this.seriesId,
    required this.episodeNumber,
    required this.title,
    required this.description,
    required this.duration,
    this.isFree = false,
    this.coinCost = 10,
    required this.releaseDate,
  });
}

class ListenlyContentItem {
  final String id;
  final String title;
  final String author; // Narrator or author
  final String description;
  final String? coverUrl;
  final ContentCategory category;
  final ContentLanguage language;
  final bool isSeries;
  final bool isExclusive;
  final bool isTrending;
  final bool isTop10;
  final int? top10Rank;
  final double rating;
  final String listenersCount;
  final double duration; // seconds
  final List<ListenlyEpisode> episodes;
  final List<String> tags;
  final Color primaryColor;

  ListenlyContentItem({
    required this.id,
    required this.title,
    required this.author,
    required this.description,
    this.coverUrl,
    required this.category,
    required this.language,
    this.isSeries = false,
    this.isExclusive = false,
    this.isTrending = false,
    this.isTop10 = false,
    this.top10Rank,
    this.rating = 4.8,
    required this.listenersCount,
    required this.duration,
    this.episodes = const [],
    this.tags = const [],
    required this.primaryColor,
  });
}

