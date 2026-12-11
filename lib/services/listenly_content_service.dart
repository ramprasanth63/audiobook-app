import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/listenly_content.dart';
import 'audio_player_service.dart';
import 'download_service.dart';
import 'api_service.dart';
import '../providers/auth_provider.dart';

class ListenlyContentService extends ChangeNotifier {
  static final ListenlyContentService _instance = ListenlyContentService._();
  factory ListenlyContentService() => _instance;
  ListenlyContentService._();

  int _coins = 150;
  int get coins => _coins;

  int _streakDays = 3;
  int get streakDays => _streakDays;

  bool _isVip = false;
  bool get isVip => _isVip;

  bool _dailyRewardClaimed = false;
  bool get dailyRewardClaimed => _dailyRewardClaimed;

  final Set<String> _unlockedEpisodeIds = {};
  bool isEpisodeUnlocked(String episodeId) =>
      _isVip || _unlockedEpisodeIds.contains(episodeId);

  ContentCategory _selectedCategory = ContentCategory.all;
  ContentCategory get selectedCategory => _selectedCategory;
  void setSelectedCategory(ContentCategory category) {
    _selectedCategory = category;
    notifyListeners();
  }

  ContentLanguage _selectedLanguage = ContentLanguage.all;
  ContentLanguage get selectedLanguage => _selectedLanguage;
  void setSelectedLanguage(ContentLanguage lang) {
    _selectedLanguage = lang;
    notifyListeners();
  }

  bool _initialized = false;
  bool get isInitialized => _initialized;

  Future<void> init() async {
    if (_initialized) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      _coins = prefs.getInt('listenly_coins') ?? 150;
      _streakDays = prefs.getInt('listenly_streak') ?? 3;
      _isVip = prefs.getBool('listenly_is_vip') ?? false;
      _dailyRewardClaimed = prefs.getBool('listenly_daily_claimed') ?? false;
      final savedUnlocked = prefs.getStringList('listenly_unlocked_episodes') ?? [];
      _unlockedEpisodeIds.addAll(savedUnlocked);

      // Seed mock audio for all items so AudioPlayerService can play them immediately
      await _seedContentAudio();
    } catch (e) {
      debugPrint('[ListenlyContent] Init error: $e');
    }
    _initialized = true;
    notifyListeners();
  }

  Future<void> _seedContentAudio() async {
    try {
      final dl = DownloadService();
      final base = await dl.downloadBasePath;
      final dummyAudioDir = Directory('$base/sample_audio');
      if (!dummyAudioDir.existsSync()) {
        dummyAudioDir.createSync(recursive: true);
      }
      final sampleAudioFile = File('${dummyAudioDir.path}/sample.mp3');
      if (!sampleAudioFile.existsSync()) {
        try {
          final data = await rootBundle.load('assets/audio/bell.mp3');
          await sampleAudioFile.writeAsBytes(data.buffer.asUint8List(), flush: true);
        } catch (_) {}
      }

      final audioPath = sampleAudioFile.existsSync() ? sampleAudioFile.path : '';

      // Register each content item and episode in DownloadService
      for (final item in allContent) {
        // Register top-level item
        await _registerInDownloadService(
          id: item.id,
          title: item.title,
          author: item.author,
          duration: item.duration,
          audioPath: audioPath,
          basePath: base,
        );

        // Register each episode
        for (final ep in item.episodes) {
          await _registerInDownloadService(
            id: ep.id,
            title: '${item.title} - ${ep.title}',
            author: item.author,
            duration: ep.duration,
            audioPath: audioPath,
            basePath: base,
          );
        }
      }
    } catch (e) {
      debugPrint('[ListenlyContent] Seed content audio error: $e');
    }
  }

  Future<void> _registerInDownloadService({
    required String id,
    required String title,
    required String author,
    required double duration,
    required String audioPath,
    required String basePath,
  }) async {
    final itemDir = Directory('$basePath/$id');
    if (!itemDir.existsSync()) itemDir.createSync(recursive: true);
    final itemAudio = File('${itemDir.path}/track.mp3');
    if (audioPath.isNotEmpty && !itemAudio.existsSync()) {
      try {
        final sample = File(audioPath);
        if (sample.existsSync()) {
          await sample.copy(itemAudio.path);
        }
      } catch (_) {}
    }

    final finalAudio = itemAudio.existsSync() ? itemAudio.path : audioPath;

    final sessionMap = {
      'id': id,
      'displayTitle': title,
      'displayAuthor': author,
      'duration': duration,
      'chapters': [
        {'title': 'Introduction & Context', 'start': 0.0, 'end': duration * 0.25},
        {'title': 'Part 1: Key Storyline', 'start': duration * 0.25, 'end': duration * 0.75},
        {'title': 'Conclusion & Outro', 'start': duration * 0.75, 'end': duration},
      ],
      'audioTracks': [
        {
          'index': 1,
          'startOffset': 0.0,
          'duration': duration,
          'title': title,
          'contentUrl': finalAudio,
        }
      ],
      'libraryItem': {
        'id': id,
        'media': {
          'metadata': {
            'title': title,
            'authorName': author,
          },
          'duration': duration,
          'chapters': [
            {'title': 'Introduction & Context', 'start': 0.0, 'end': duration * 0.25},
            {'title': 'Part 1: Key Storyline', 'start': duration * 0.25, 'end': duration * 0.75},
            {'title': 'Conclusion & Outro', 'start': duration * 0.75, 'end': duration},
          ],
        }
      }
    };

    DownloadService().registerSeededDownload(
      itemId: id,
      title: title,
      author: author,
      localPath: finalAudio,
      localDirPath: itemDir.path,
      sessionData: jsonEncode(sessionMap),
    );
  }

  Future<void> addCoins(int amount) async {
    _coins += amount;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('listenly_coins', _coins);
    } catch (_) {}
    notifyListeners();
  }

  Future<bool> unlockEpisode(ListenlyEpisode episode) async {
    if (_isVip || episode.isFree) return true;
    if (_coins < episode.coinCost) return false;

    _coins -= episode.coinCost;
    _unlockedEpisodeIds.add(episode.id);

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('listenly_coins', _coins);
      await prefs.setStringList(
        'listenly_unlocked_episodes',
        _unlockedEpisodeIds.toList(),
      );
    } catch (_) {}

    notifyListeners();
    return true;
  }

  Future<void> claimDailyReward() async {
    if (_dailyRewardClaimed) return;
    _coins += 20;
    _streakDays += 1;
    _dailyRewardClaimed = true;

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('listenly_coins', _coins);
      await prefs.setInt('listenly_streak', _streakDays);
      await prefs.setBool('listenly_daily_claimed', true);
    } catch (_) {}

    notifyListeners();
  }

  Future<void> toggleVip() async {
    _isVip = !_isVip;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('listenly_is_vip', _isVip);
    } catch (_) {}
    notifyListeners();
  }

  /// Start playback for an item or episode so the user can literally hear audio!
  Future<void> playItem(
    BuildContext context,
    ListenlyContentItem item, {
    ListenlyEpisode? episode,
  }) async {
    final playId = episode?.id ?? item.id;
    final playTitle = episode != null ? '${item.title}: ${episode.title}' : item.title;
    final dur = episode?.duration ?? item.duration;

    final chapters = [
      {'title': 'Chapter 1: Opening & Intro', 'start': 0.0, 'end': dur * 0.3},
      {'title': 'Chapter 2: Main Storyline', 'start': dur * 0.3, 'end': dur * 0.8},
      {'title': 'Chapter 3: Outro & Takeaways', 'start': dur * 0.8, 'end': dur},
    ];

    final api = ApiService(
      baseUrl: AuthProvider.defaultApiUrl,
      token: 'guest_token',
    );

    await AudioPlayerService().playItem(
      api: api,
      itemId: playId,
      title: playTitle,
      author: item.author,
      coverUrl: item.coverUrl,
      totalDuration: dur,
      chapters: chapters,
      episodeId: episode?.id,
      episodeTitle: episode?.title,
      fromUi: true,
    );
  }

  // ────────────────── Content Catalog (Kuku FM Inspiration) ──────────────────

  List<ListenlyContentItem> get filteredContent {
    return allContent.where((item) {
      final matchesCategory = _selectedCategory == ContentCategory.all ||
          item.category == _selectedCategory;
      final matchesLanguage = _selectedLanguage == ContentLanguage.all ||
          item.language == _selectedLanguage;
      return matchesCategory && matchesLanguage;
    }).toList();
  }

  List<ListenlyContentItem> get top10Content =>
      allContent.where((i) => i.isTop10).toList()
        ..sort((a, b) => (a.top10Rank ?? 99).compareTo(b.top10Rank ?? 99));

  List<ListenlyContentItem> get trendingStories =>
      allContent.where((i) => i.isTrending).toList();

  List<ListenlyContentItem> get seriesDramas =>
      allContent.where((i) => i.isSeries).toList();

  List<ListenlyContentItem> get bookSummaries =>
      allContent.where((i) => i.category == ContentCategory.summaries).toList();

  List<ListenlyContentItem> get motivationalAudio =>
      allContent.where((i) => i.category == ContentCategory.motivation).toList();

  List<ListenlyContentItem> get spiritualAudio =>
      allContent.where((i) => i.category == ContentCategory.spiritual).toList();

  List<ListenlyContentItem> get learningCourses =>
      allContent.where((i) => i.category == ContentCategory.learning).toList();

  static final List<ListenlyContentItem> allContent = [
    // 1. Ponniyin Selvan (Tamil Audio Drama Series)
    ListenlyContentItem(
      id: 'kuku-ponniyin-selvan',
      title: 'Ponniyin Selvan: Audio Drama',
      author: 'Kalki Krishnamurthy • Directed by Listenly Studios',
      description:
          'The epic Chola historical saga brought alive with a 40-member voice cast, cinematic orchestral background score, and 3D sound effects.',
      category: ContentCategory.dramas,
      language: ContentLanguage.tamil,
      isSeries: true,
      isExclusive: true,
      isTrending: true,
      isTop10: true,
      top10Rank: 1,
      rating: 4.9,
      listenersCount: '1.2M listens',
      duration: 3600.0,
      primaryColor: const Color(0xFFC88719),
      tags: ['Historical', 'Drama', 'Chola', 'Epic', 'Tamil Audio Series'],
      episodes: [
        ListenlyEpisode(
          id: 'ps-ep-1',
          seriesId: 'kuku-ponniyin-selvan',
          episodeNumber: 1,
          title: 'Aadi Perukku & The Messenger',
          description: 'Vanthiyathevan rides alongside the sparkling Kaveri river on the day of Aadi Perukku.',
          duration: 720.0,
          isFree: true,
          releaseDate: 'Season 1',
        ),
        ListenlyEpisode(
          id: 'ps-ep-2',
          seriesId: 'kuku-ponniyin-selvan',
          episodeNumber: 2,
          title: 'The Secret Meeting at Kadambur',
          description: 'Vanthiyathevan secretly overhears the conspirators plotting against the emperor.',
          duration: 850.0,
          isFree: false,
          coinCost: 10,
          releaseDate: 'Season 1',
        ),
        ListenlyEpisode(
          id: 'ps-ep-3',
          seriesId: 'kuku-ponniyin-selvan',
          episodeNumber: 3,
          title: 'Encounter with Kundavai',
          description: 'A perilous meeting with the brilliant princess of Chola empire.',
          duration: 910.0,
          isFree: false,
          coinCost: 10,
          releaseDate: 'Season 1',
        ),
        ListenlyEpisode(
          id: 'ps-ep-4',
          seriesId: 'kuku-ponniyin-selvan',
          episodeNumber: 4,
          title: 'The Storm in the Ocean',
          description: 'Vanthiyathevan sets sail to Lanka through a furious cyclone.',
          duration: 980.0,
          isFree: false,
          coinCost: 15,
          releaseDate: 'Season 1',
        ),
      ],
    ),

    // 2. Secret Billionaire (English / Hindi Audio Story Drama)
    ListenlyContentItem(
      id: 'kuku-secret-billionaire',
      title: 'Secret Billionaire: The Heir Returns',
      author: 'Vikram Rajput • Listenly Originals',
      description:
          'Working as an ordinary delivery boy, Arjun conceals an empire worth billions to find true love and avenge his father\'s betrayal.',
      category: ContentCategory.stories,
      language: ContentLanguage.english,
      isSeries: true,
      isExclusive: true,
      isTrending: true,
      isTop10: true,
      top10Rank: 2,
      rating: 4.8,
      listenersCount: '890K listens',
      duration: 3200.0,
      primaryColor: const Color(0xFF1E88E5),
      tags: ['Billionaire', 'Romance', 'Revenge', 'Drama'],
      episodes: [
        ListenlyEpisode(
          id: 'sb-ep-1',
          seriesId: 'kuku-secret-billionaire',
          episodeNumber: 1,
          title: 'Humiliated at the Grand Party',
          description: 'Arjun arrives at the luxury hotel only to be mocked by his fiancée\'s wealthy family.',
          duration: 650.0,
          isFree: true,
          releaseDate: 'Season 1',
        ),
        ListenlyEpisode(
          id: 'sb-ep-2',
          seriesId: 'kuku-secret-billionaire',
          episodeNumber: 2,
          title: 'The Black Card Revealed',
          description: 'A shocking phone call from Zurich restores Arjun\'s limitless inheritance.',
          duration: 780.0,
          isFree: false,
          coinCost: 10,
          releaseDate: 'Season 1',
        ),
        ListenlyEpisode(
          id: 'sb-ep-3',
          seriesId: 'kuku-secret-billionaire',
          episodeNumber: 3,
          title: 'Acquiring the Company',
          description: 'Arjun secretly buys out his former boss and steps into the boardroom.',
          duration: 820.0,
          isFree: false,
          coinCost: 10,
          releaseDate: 'Season 1',
        ),
      ],
    ),

    // 3. Atomic Habits - 15 Min Audio Summary
    ListenlyContentItem(
      id: 'kuku-atomic-habits',
      title: 'Atomic Habits: 15-Minute Mastery',
      author: 'James Clear • Narrated by Dr. S. K. Ramesh',
      description:
          'Transform your life with 1% daily improvements. The core framework of cue, craving, response, and reward condensed into a punchy audio guide.',
      category: ContentCategory.summaries,
      language: ContentLanguage.tamil,
      isSeries: false,
      isExclusive: false,
      isTrending: true,
      isTop10: true,
      top10Rank: 3,
      rating: 4.9,
      listenersCount: '750K listens',
      duration: 900.0, // 15 mins
      primaryColor: const Color(0xFFD97706),
      tags: ['Self-Help', 'Productivity', 'Habits', '15-Min Summary'],
    ),

    // 4. Psychology of Money - Key Lessons
    ListenlyContentItem(
      id: 'kuku-psychology-of-money',
      title: 'The Psychology of Money: Key Lessons',
      author: 'Morgan Housel • Listenly Learning',
      description:
          'Doing well with money isn\'t about what you know. It\'s about how you behave. Essential lessons on compounding, wealth vs status, and freedom.',
      category: ContentCategory.summaries,
      language: ContentLanguage.english,
      isSeries: false,
      isExclusive: false,
      isTrending: true,
      isTop10: true,
      top10Rank: 4,
      rating: 4.9,
      listenersCount: '620K listens',
      duration: 1020.0, // 17 mins
      primaryColor: const Color(0xFF059669),
      tags: ['Finance', 'Wealth', 'Mindset', 'Bestseller Summary'],
    ),

    // 5. Kurukshetra: The War of Dharma (Mahabharatham)
    ListenlyContentItem(
      id: 'kuku-kurukshetra-drama',
      title: 'Kurukshetra: The War of Dharma',
      author: 'Sage Vyasa • Adapted by Anand Kumar',
      description:
          '18 days that reshaped civilization. Dramatic audio enactment with intense dialogs, conch shells, and Krishna\'s timeless wisdom.',
      category: ContentCategory.spiritual,
      language: ContentLanguage.hindi,
      isSeries: true,
      isExclusive: true,
      isTrending: true,
      isTop10: true,
      top10Rank: 5,
      rating: 5.0,
      listenersCount: '1.5M listens',
      duration: 4200.0,
      primaryColor: const Color(0xFFDC2626),
      tags: ['Mahabharat', 'Krishna', 'Bhagavad Gita', 'Spiritual', 'Epic'],
      episodes: [
        ListenlyEpisode(
          id: 'mb-ep-1',
          seriesId: 'kuku-kurukshetra-drama',
          episodeNumber: 1,
          title: 'The Great Battlefield Conches',
          description: 'Arjuna faces moral collapse as Krishna raises the Panchajanya conch.',
          duration: 900.0,
          isFree: true,
          releaseDate: 'Day 1',
        ),
        ListenlyEpisode(
          id: 'mb-ep-2',
          seriesId: 'kuku-kurukshetra-drama',
          episodeNumber: 2,
          title: 'Bhishma\'s Unstoppable Arrows',
          description: 'The invincible grandsire unleashes heaven\'s celestial weapons.',
          duration: 1050.0,
          isFree: false,
          coinCost: 10,
          releaseDate: 'Day 9',
        ),
        ListenlyEpisode(
          id: 'mb-ep-3',
          seriesId: 'kuku-kurukshetra-drama',
          episodeNumber: 3,
          title: 'The Chakravyuha of Drona',
          description: 'Young Abhimanyu enters the labyrinthine formation alone.',
          duration: 1100.0,
          isFree: false,
          coinCost: 10,
          releaseDate: 'Day 13',
        ),
      ],
    ),

    // 6. Morning Habits of Champions
    ListenlyContentItem(
      id: 'kuku-morning-habits',
      title: 'Morning Habits of Champions',
      author: 'Coach Rajesh Kannan',
      description:
          'How world-class athletes, CEOs, and thinkers conquer their day before 7 AM. An energetic morning audio boost to supercharge your drive.',
      category: ContentCategory.motivation,
      language: ContentLanguage.tamil,
      isSeries: false,
      isExclusive: true,
      isTrending: true,
      isTop10: true,
      top10Rank: 6,
      rating: 4.8,
      listenersCount: '480K listens',
      duration: 780.0,
      primaryColor: const Color(0xFF7C3AED),
      tags: ['Motivation', 'Morning Routine', 'Tamil Motivation', 'Energy'],
    ),

    // 7. Financial Freedom & Stock Market 101
    ListenlyContentItem(
      id: 'kuku-financial-freedom',
      title: 'Financial Freedom & Stock Market 101',
      author: 'CA Ananya Sharma',
      description:
          'Master mutual funds, SIPs, Indian stock markets, and passive income generation through simple, jargon-free audio modules.',
      category: ContentCategory.learning,
      language: ContentLanguage.english,
      isSeries: true,
      isExclusive: true,
      isTrending: false,
      isTop10: true,
      top10Rank: 7,
      rating: 4.9,
      listenersCount: '340K listens',
      duration: 3600.0,
      primaryColor: const Color(0xFF0284C7),
      tags: ['Finance', 'Investing', 'SIP', 'Learning Course'],
      episodes: [
        ListenlyEpisode(
          id: 'ff-ep-1',
          seriesId: 'kuku-financial-freedom',
          episodeNumber: 1,
          title: 'Why Savings Accounts Make You Poorer',
          description: 'Understanding inflation and the silent erosion of purchasing power.',
          duration: 620.0,
          isFree: true,
          releaseDate: 'Lesson 1',
        ),
        ListenlyEpisode(
          id: 'ff-ep-2',
          seriesId: 'kuku-financial-freedom',
          episodeNumber: 2,
          title: 'Index Funds vs Active Mutual Funds',
          description: 'How to build a portfolio that beats 90% of active fund managers.',
          duration: 740.0,
          isFree: false,
          coinCost: 10,
          releaseDate: 'Lesson 2',
        ),
      ],
    ),

    // 8. The Ghost of Nilgiris (Audio Horror Thriller)
    ListenlyContentItem(
      id: 'kuku-ghost-nilgiris',
      title: 'The Ghost of Nilgiris: Whispering Pines',
      author: 'K. R. Narayanan • Audio Soundscape',
      description:
          'Headphones recommended. A spine-chilling journey into a mist-shrouded tea estate where the night watchman never came back.',
      category: ContentCategory.stories,
      language: ContentLanguage.tamil,
      isSeries: true,
      isExclusive: true,
      isTrending: true,
      isTop10: true,
      top10Rank: 8,
      rating: 4.7,
      listenersCount: '510K listens',
      duration: 2400.0,
      primaryColor: const Color(0xFF475569),
      tags: ['Horror', 'Thriller', '3D Audio', 'Mystery'],
      episodes: [
        ListenlyEpisode(
          id: 'gn-ep-1',
          seriesId: 'kuku-ghost-nilgiris',
          episodeNumber: 1,
          title: 'The Fog Rolls In',
          description: 'Strange footsteps echo on the cedar wood roof after midnight.',
          duration: 680.0,
          isFree: true,
          releaseDate: 'Night 1',
        ),
        ListenlyEpisode(
          id: 'gn-ep-2',
          seriesId: 'kuku-ghost-nilgiris',
          episodeNumber: 2,
          title: 'The Unopened Bungalow',
          description: 'A sealed diary from 1942 reveals the dark secret of the planter.',
          duration: 820.0,
          isFree: false,
          coinCost: 10,
          releaseDate: 'Night 2',
        ),
      ],
    ),

    // 9. Tenali Raman & The Magic Pot (Kids Audio)
    ListenlyContentItem(
      id: 'kuku-tenali-raman',
      title: 'Tenali Raman & The Royal Secrets',
      author: 'Traditional Tales • Retold by Meena Akka',
      description:
          'Witty, delightful, and educational stories of Vijayanagara court jester Tenali Raman, with lively animal voices and sound effects.',
      category: ContentCategory.kids,
      language: ContentLanguage.telugu,
      isSeries: false,
      isExclusive: false,
      isTrending: false,
      isTop10: true,
      top10Rank: 9,
      rating: 4.9,
      listenersCount: '390K listens',
      duration: 840.0,
      primaryColor: const Color(0xFFEA580C),
      tags: ['Kids', 'Humor', 'Bedtime', 'Tenali Raman'],
    ),

    // 10. Chhatrapati Shivaji Maharaj
    ListenlyContentItem(
      id: 'kuku-shivaji-maharaj',
      title: 'Chhatrapati Shivaji: The Lion of Deccan',
      author: 'Historical Annals • Listenly Biographies',
      description:
          'The incredible rise of Swarajya: guerrilla warfare, surgical valor, forts in the Sahyadris, and military brilliance.',
      category: ContentCategory.stories,
      language: ContentLanguage.hindi,
      isSeries: false,
      isExclusive: true,
      isTrending: true,
      isTop10: true,
      top10Rank: 10,
      rating: 5.0,
      listenersCount: '1.1M listens',
      duration: 1800.0,
      primaryColor: const Color(0xFFB45309),
      tags: ['History', 'Biography', 'Shivaji', 'Valor'],
    ),
  ];
}
