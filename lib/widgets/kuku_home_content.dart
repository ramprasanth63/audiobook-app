import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/listenly_content.dart';
import '../services/listenly_content_service.dart';
import '../services/audio_player_service.dart';
import '../screens/series_detail_screen.dart';
import 'coin_wallet_sheet.dart';

class KukuHomeContent extends StatelessWidget {
  const KukuHomeContent({super.key});

  @override
  Widget build(BuildContext context) {
    final contentService = context.watch<ListenlyContentService>();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 1. Language Filter Chips (Tamil, English, Hindi, Telugu, etc.)
        _buildLanguageSelector(context, contentService),

        const SizedBox(height: 10),

        // 2. Category Selector Pills
        _buildCategoryPills(context, contentService),

        const SizedBox(height: 16),

        // 3. Featured Hero Banner
        _buildHeroBanner(context, contentService),

        const SizedBox(height: 20),

        // 4. Daily Streak & Coins Banner
        _buildStreakBanner(context, contentService),

        const SizedBox(height: 24),

        // 5. Top 10 in India Ranking Carousel
        _buildTop10Section(context, contentService),

        const SizedBox(height: 28),

        // 6. Serialized Audio Dramas (Episodes & Seasons)
        _buildContentSection(
          context: context,
          title: '🔥 Trending Audio Dramas',
          subtitle: 'Episodic stories with cinema-grade soundscapes',
          items: contentService.seriesDramas,
          isSeries: true,
        ),

        const SizedBox(height: 28),

        // 7. 15-Minute Book Summaries
        _buildContentSection(
          context: context,
          title: '⚡ 15-Minute Bestseller Summaries',
          subtitle: 'Key takeaways from the world\'s top books',
          items: contentService.bookSummaries,
          isSeries: false,
        ),

        const SizedBox(height: 28),

        // 8. Spiritual & Indian Epics
        _buildContentSection(
          context: context,
          title: '🕉️ Spiritual & Indian Epics',
          subtitle: 'Timeless wisdom, mythological lore, and scriptures',
          items: contentService.spiritualAudio,
          isSeries: true,
        ),

        const SizedBox(height: 28),

        // 9. Motivation & Daily Drive
        _buildContentSection(
          context: context,
          title: '🚀 Motivation & Personal Growth',
          subtitle: 'Fuel your day with high-energy coaching',
          items: contentService.motivationalAudio,
          isSeries: false,
        ),

        const SizedBox(height: 28),

        // 10. Learning & Career Audio Courses
        _buildContentSection(
          context: context,
          title: '🎓 Learn Something New',
          subtitle: 'Finance, communication, and business skills',
          items: contentService.learningCourses,
          isSeries: true,
        ),

        const SizedBox(height: 40),
      ],
    );
  }

  // ── 1. Language Selector ──
  Widget _buildLanguageSelector(
    BuildContext context,
    ListenlyContentService service,
  ) {
    return SizedBox(
      height: 34,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: ContentLanguage.values.length,
        itemBuilder: (context, index) {
          final lang = ContentLanguage.values[index];
          final isSelected = service.selectedLanguage == lang;

          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: FilterChip(
              selected: isSelected,
              label: Text(
                lang == ContentLanguage.all ? lang.name : '${lang.nativeName} (${lang.name})',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                ),
              ),
              onSelected: (_) => service.setSelectedLanguage(lang),
              visualDensity: VisualDensity.compact,
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              padding: const EdgeInsets.symmetric(horizontal: 4),
            ),
          );
        },
      ),
    );
  }

  // ── 2. Category Selector Pills ──
  Widget _buildCategoryPills(
    BuildContext context,
    ListenlyContentService service,
  ) {
    return SizedBox(
      height: 38,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: ContentCategory.values.length,
        itemBuilder: (context, index) {
          final cat = ContentCategory.values[index];
          final isSelected = service.selectedCategory == cat;
          final cs = Theme.of(context).colorScheme;

          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: InkWell(
              onTap: () => service.setSelectedCategory(cat),
              borderRadius: BorderRadius.circular(20),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: isSelected ? cs.primary : cs.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: isSelected
                      ? [
                          BoxShadow(
                            color: cs.primary.withValues(alpha: 0.3),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          )
                        ]
                      : null,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      cat.icon,
                      size: 15,
                      color: isSelected ? cs.onPrimary : cs.onSurfaceVariant,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      cat.label,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                        color: isSelected ? cs.onPrimary : cs.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  // ── 3. Hero Featured Banner ──
  Widget _buildHeroBanner(
    BuildContext context,
    ListenlyContentService service,
  ) {
    final topStory = service.filteredContent.isNotEmpty
        ? service.filteredContent.first
        : ListenlyContentService.allContent.first;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      height: 185,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            topStory.primaryColor,
            topStory.primaryColor.withValues(alpha: 0.75),
            Colors.black.withValues(alpha: 0.9),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: topStory.primaryColor.withValues(alpha: 0.35),
            blurRadius: 14,
            offset: const Offset(0, 6),
          )
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -20,
            bottom: -20,
            child: Icon(
              topStory.category.icon,
              size: 160,
              color: Colors.white.withValues(alpha: 0.08),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.3),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        '⭐ FEATURED ORIGINAL',
                        style: TextStyle(
                          color: Colors.amber.shade300,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        topStory.language.nativeName,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      topStory.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      topStory.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.8),
                        fontSize: 11,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
                Row(
                  children: [
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: Colors.black87,
                        visualDensity: VisualDensity.compact,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      icon: const Icon(Icons.play_arrow_rounded, size: 20),
                      label: const Text(
                        'Listen Now',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      onPressed: () {
                        if (topStory.isSeries) {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => SeriesDetailScreen(item: topStory),
                            ),
                          );
                        } else {
                          service.playItem(context, topStory);
                        }
                      },
                    ),
                    const SizedBox(width: 10),
                    if (topStory.isSeries)
                      OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: Colors.white70),
                          visualDensity: VisualDensity.compact,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => SeriesDetailScreen(item: topStory),
                            ),
                          );
                        },
                        child: Text('${topStory.episodes.length} Episodes'),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── 4. Daily Streak & Coins Banner ──
  Widget _buildStreakBanner(
    BuildContext context,
    ListenlyContentService service,
  ) {
    final cs = Theme.of(context).colorScheme;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.amber.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          const Text('🔥', style: TextStyle(fontSize: 22)),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${service.streakDays}-Day Listening Streak',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                ),
                Text(
                  service.dailyRewardClaimed
                      ? 'Reward claimed! Keep listening today.'
                      : 'Listen today to collect +20 Free Coins',
                  style: TextStyle(
                    fontSize: 11,
                    color: cs.onSurfaceVariant.withValues(alpha: 0.8),
                  ),
                ),
              ],
            ),
          ),
          InkWell(
            onTap: () => CoinWalletSheet.show(context),
            borderRadius: BorderRadius.circular(20),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFF59E0B), Color(0xFFD97706)],
                ),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('🪙', style: TextStyle(fontSize: 12)),
                  const SizedBox(width: 4),
                  Text(
                    '${service.coins}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── 5. Top 10 in India Ranking Carousel ──
  Widget _buildTop10Section(
    BuildContext context,
    ListenlyContentService service,
  ) {
    final tt = Theme.of(context).textTheme;
    final top10 = service.top10Content;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              const Text('🇮🇳', style: TextStyle(fontSize: 18)),
              const SizedBox(width: 6),
              Text(
                'Top 10 in India Today',
                style: tt.titleMedium?.copyWith(fontWeight: FontWeight.w800),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 215,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: top10.length,
            itemBuilder: (context, index) {
              final item = top10[index];
              return _Top10Card(item: item, rank: index + 1);
            },
          ),
        ),
      ],
    );
  }

  // ── 6. Generic Content Section (Audio Dramas, Summaries, etc.) ──
  Widget _buildContentSection({
    required BuildContext context,
    required String title,
    required String subtitle,
    required List<ListenlyContentItem> items,
    required bool isSeries,
  }) {
    if (items.isEmpty) return const SizedBox.shrink();
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: tt.titleMedium?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: tt.labelSmall?.copyWith(color: cs.onSurfaceVariant),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 220,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: items.length,
            itemBuilder: (context, index) {
              final item = items[index];
              return _ContentPosterCard(item: item, isSeries: isSeries);
            },
          ),
        ),
      ],
    );
  }
}

// ── Top 10 Card with giant ranking number ──
class _Top10Card extends StatelessWidget {
  final ListenlyContentItem item;
  final int rank;

  const _Top10Card({required this.item, required this.rank});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final service = context.read<ListenlyContentService>();

    return GestureDetector(
      onTap: () {
        if (item.isSeries) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => SeriesDetailScreen(item: item),
            ),
          );
        } else {
          service.playItem(context, item);
        }
      },
      child: Container(
        width: 145,
        margin: const EdgeInsets.only(right: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Poster stack with huge rank digit
            Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  height: 160,
                  width: 140,
                  decoration: BoxDecoration(
                    color: item.primaryColor.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(14),
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        item.primaryColor,
                        item.primaryColor.withValues(alpha: 0.6),
                        cs.surfaceContainerHighest,
                      ],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.2),
                        blurRadius: 8,
                        offset: const Offset(0, 4),
                      )
                    ],
                  ),
                  child: Stack(
                    children: [
                      Center(
                        child: Icon(
                          item.category.icon,
                          size: 44,
                          color: Colors.white.withValues(alpha: 0.85),
                        ),
                      ),
                      Positioned(
                        top: 8,
                        right: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.5),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            item.language.nativeName,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        bottom: 8,
                        right: 8,
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.play_arrow_rounded, size: 18, color: Colors.black),
                        ),
                      ),
                    ],
                  ),
                ),
                // Stylized rank badge
                Positioned(
                  left: -8,
                  bottom: -10,
                  child: Text(
                    '$rank',
                    style: TextStyle(
                      fontSize: 54,
                      fontWeight: FontWeight.w900,
                      color: Colors.amber.shade400,
                      shadows: [
                        Shadow(
                          color: Colors.black.withValues(alpha: 0.8),
                          offset: const Offset(2, 2),
                          blurRadius: 4,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              item.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
            ),
            Text(
              item.author,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: cs.onSurfaceVariant,
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Standard Content Poster Card ──
class _ContentPosterCard extends StatelessWidget {
  final ListenlyContentItem item;
  final bool isSeries;

  const _ContentPosterCard({required this.item, required this.isSeries});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final service = context.read<ListenlyContentService>();
    final player = context.watch<AudioPlayerService>();
    final isPlayingThis = player.currentItemId == item.id && player.isPlaying;

    return GestureDetector(
      onTap: () {
        if (isSeries && item.episodes.isNotEmpty) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => SeriesDetailScreen(item: item),
            ),
          );
        } else {
          service.playItem(context, item);
        }
      },
      child: Container(
        width: 135,
        margin: const EdgeInsets.only(right: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 155,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    item.primaryColor,
                    item.primaryColor.withValues(alpha: 0.5),
                    cs.surfaceContainerHighest,
                  ],
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.15),
                    blurRadius: 6,
                    offset: const Offset(0, 3),
                  )
                ],
              ),
              child: Stack(
                children: [
                  Center(
                    child: Icon(
                      item.category.icon,
                      size: 40,
                      color: Colors.white.withValues(alpha: 0.85),
                    ),
                  ),
                  if (item.isExclusive)
                    Positioned(
                      top: 6,
                      left: 6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.amber,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Text(
                          'ORIGINAL',
                          style: TextStyle(
                            fontSize: 8,
                            fontWeight: FontWeight.w900,
                            color: Colors.black,
                          ),
                        ),
                      ),
                    ),
                  Positioned(
                    top: 6,
                    right: 6,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.5),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        item.language.nativeName,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: 6,
                    right: 6,
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: isPlayingThis ? cs.primary : Colors.white,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        isPlayingThis ? Icons.volume_up_rounded : Icons.play_arrow_rounded,
                        size: 16,
                        color: isPlayingThis ? Colors.white : Colors.black,
                      ),
                    ),
                  ),
                  if (item.episodes.isNotEmpty)
                    Positioned(
                      bottom: 6,
                      left: 6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.6),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          '${item.episodes.length} Eps',
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              item.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
            ),
            Text(
              item.author,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: cs.onSurfaceVariant,
                fontSize: 10,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
