import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/listenly_content.dart';
import '../services/listenly_content_service.dart';
import '../services/audio_player_service.dart';
import '../widgets/coin_wallet_sheet.dart';

class SeriesDetailScreen extends StatelessWidget {
  final ListenlyContentItem item;

  const SeriesDetailScreen({super.key, required this.item});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final contentService = context.watch<ListenlyContentService>();
    final player = context.watch<AudioPlayerService>();

    return Scaffold(
      backgroundColor: cs.surface,
      body: CustomScrollView(
        slivers: [
          // Collapsible App Bar with Cover Art
          SliverAppBar(
            expandedHeight: 300,
            pinned: true,
            backgroundColor: item.primaryColor,
            leading: IconButton(
              icon: Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.4),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.arrow_back_rounded, color: Colors.white, size: 20),
              ),
              onPressed: () => Navigator.pop(context),
            ),
            actions: [
              // Coin Wallet Pill
              GestureDetector(
                onTap: () => CoinWalletSheet.show(context),
                child: Container(
                  margin: const EdgeInsets.only(right: 16),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.4),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.amber.withValues(alpha: 0.5)),
                  ),
                  child: Row(
                    children: [
                      const Text('🪙', style: TextStyle(fontSize: 13)),
                      const SizedBox(width: 4),
                      Text(
                        '${contentService.coins}',
                        style: const TextStyle(
                          color: Colors.amber,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          item.primaryColor,
                          item.primaryColor.withValues(alpha: 0.8),
                          cs.surface,
                        ],
                      ),
                    ),
                  ),
                  Center(
                    child: Hero(
                      tag: 'cover-${item.id}',
                      child: Container(
                        width: 140,
                        height: 190,
                        margin: const EdgeInsets.only(top: 40),
                        decoration: BoxDecoration(
                          color: item.primaryColor.withValues(alpha: 0.4),
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.35),
                              blurRadius: 16,
                              offset: const Offset(0, 8),
                            )
                          ],
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.15),
                            width: 1.5,
                          ),
                        ),
                        child: Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                item.category.icon,
                                size: 48,
                                color: Colors.white.withValues(alpha: 0.9),
                              ),
                              const SizedBox(height: 8),
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 8),
                                child: Text(
                                  item.title,
                                  textAlign: TextAlign.center,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Metadata & Action Buttons
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Title & Tags
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: item.primaryColor.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          item.language.nativeName,
                          style: TextStyle(
                            color: item.primaryColor,
                            fontWeight: FontWeight.bold,
                            fontSize: 11,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (item.isExclusive)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: Colors.amber.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text(
                            'ORIGINAL',
                            style: TextStyle(
                              color: Colors.amber,
                              fontWeight: FontWeight.bold,
                              fontSize: 10,
                            ),
                          ),
                        ),
                      const Spacer(),
                      Row(
                        children: [
                          const Icon(Icons.star_rounded, size: 16, color: Colors.amber),
                          const SizedBox(width: 3),
                          Text(
                            '${item.rating}',
                            style: tt.bodySmall?.copyWith(fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),

                  Text(
                    item.title,
                    style: tt.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    item.author,
                    style: tt.bodyMedium?.copyWith(
                      color: cs.onSurfaceVariant,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 8),

                  Row(
                    children: [
                      Icon(Icons.headset_rounded, size: 14, color: cs.onSurfaceVariant),
                      const SizedBox(width: 4),
                      Text(
                        item.listenersCount,
                        style: tt.labelSmall?.copyWith(color: cs.onSurfaceVariant),
                      ),
                      const SizedBox(width: 14),
                      Icon(Icons.view_carousel_rounded, size: 14, color: cs.onSurfaceVariant),
                      const SizedBox(width: 4),
                      Text(
                        '${item.episodes.isNotEmpty ? item.episodes.length : 1} Episodes',
                        style: tt.labelSmall?.copyWith(color: cs.onSurfaceVariant),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Description
                  Text(
                    item.description,
                    style: tt.bodySmall?.copyWith(
                      color: cs.onSurfaceVariant.withValues(alpha: 0.9),
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Big Play Episode 1 Button
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: item.primaryColor,
                      minimumSize: const Size.fromHeight(50),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      elevation: 4,
                    ),
                    icon: const Icon(Icons.play_arrow_rounded, size: 26),
                    label: Text(
                      item.episodes.isNotEmpty
                          ? 'Play Episode 1 (Free)'
                          : 'Play Audiobook Now',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                    onPressed: () {
                      final firstEp = item.episodes.isNotEmpty ? item.episodes.first : null;
                      contentService.playItem(context, item, episode: firstEp);
                    },
                  ),

                  const SizedBox(height: 24),
                  const Divider(height: 1),
                  const SizedBox(height: 16),

                  // Episodes Header
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'All Episodes',
                        style: tt.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      Text(
                        '${item.episodes.length} Episodes • Season 1',
                        style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // Episode List
          if (item.episodes.isEmpty)
            SliverToBoxAdapter(
              child: ListTile(
                leading: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: item.primaryColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(Icons.audiotrack_rounded, color: item.primaryColor),
                ),
                title: Text(item.title, style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: const Text('Complete Audiobook'),
                trailing: IconButton(
                  icon: const Icon(Icons.play_circle_fill_rounded, size: 36),
                  color: item.primaryColor,
                  onPressed: () => contentService.playItem(context, item),
                ),
              ),
            )
          else
            SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  final ep = item.episodes[index];
                  final unlocked = contentService.isEpisodeUnlocked(ep.id);
                  final isCurrentlyPlaying = player.currentItemId == ep.id && player.isPlaying;

                  return Container(
                    margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                    decoration: BoxDecoration(
                      color: isCurrentlyPlaying
                          ? item.primaryColor.withValues(alpha: 0.12)
                          : cs.surfaceContainerHigh,
                      borderRadius: BorderRadius.circular(14),
                      border: isCurrentlyPlaying
                          ? Border.all(color: item.primaryColor.withValues(alpha: 0.4))
                          : null,
                    ),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                      leading: Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: isCurrentlyPlaying
                              ? item.primaryColor
                              : (unlocked
                                  ? cs.surfaceContainerHighest
                                  : Colors.black.withValues(alpha: 0.2)),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Center(
                          child: isCurrentlyPlaying
                              ? const Icon(Icons.volume_up_rounded, color: Colors.white, size: 22)
                              : Text(
                                  '${ep.episodeNumber}',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: unlocked ? cs.onSurface : cs.onSurfaceVariant,
                                  ),
                                ),
                        ),
                      ),
                      title: Text(
                        ep.title,
                        style: tt.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: isCurrentlyPlaying ? item.primaryColor : cs.onSurface,
                        ),
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 2),
                          Text(
                            ep.description,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: tt.labelSmall?.copyWith(color: cs.onSurfaceVariant),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Text(
                                '${(ep.duration / 60).round()} mins',
                                style: tt.labelSmall?.copyWith(
                                  color: cs.onSurfaceVariant.withValues(alpha: 0.7),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(width: 8),
                              if (ep.isFree)
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                                  decoration: BoxDecoration(
                                    color: Colors.green.withValues(alpha: 0.15),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    'FREE',
                                    style: TextStyle(
                                      color: Colors.greenAccent.shade400,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 9,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                      trailing: unlocked
                          ? IconButton(
                              icon: Icon(
                                isCurrentlyPlaying
                                    ? Icons.pause_circle_filled_rounded
                                    : Icons.play_circle_fill_rounded,
                                size: 36,
                                color: item.primaryColor,
                              ),
                              onPressed: () {
                                if (isCurrentlyPlaying) {
                                  player.pause();
                                } else {
                                  contentService.playItem(context, item, episode: ep);
                                }
                              },
                            )
                          : OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                visualDensity: VisualDensity.compact,
                                padding: const EdgeInsets.symmetric(horizontal: 8),
                                side: BorderSide(color: Colors.amber.withValues(alpha: 0.6)),
                              ),
                              icon: const Icon(Icons.lock_rounded, size: 14, color: Colors.amber),
                              label: Text(
                                '${ep.coinCost} 🪙',
                                style: const TextStyle(
                                  color: Colors.amber,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                              onPressed: () => _showUnlockDialog(context, ep, contentService),
                            ),
                    ),
                  );
                },
                childCount: item.episodes.length,
              ),
            ),
          const SliverToBoxAdapter(child: SizedBox(height: 80)),
        ],
      ),
    );
  }

  void _showUnlockDialog(
    BuildContext context,
    ListenlyEpisode episode,
    ListenlyContentService service,
  ) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Text('🔒', style: TextStyle(fontSize: 36)),
        title: Text('Unlock Episode ${episode.episodeNumber}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              episode.title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              'Unlock this episode for ${episode.coinCost} coins, or join Listenly VIP for unlimited access to all episodes.',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.amber.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('🪙 Your Balance: '),
                  Text(
                    '${service.coins} Coins',
                    style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.amber),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              CoinWalletSheet.show(context);
            },
            child: const Text('Get VIP Pass'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: item.primaryColor),
            onPressed: () async {
              final ok = await service.unlockEpisode(episode);
              if (ctx.mounted) Navigator.pop(ctx);
              if (ok) {
                if (context.mounted) {
                  service.playItem(context, item, episode: episode);
                }
              } else {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Not enough coins! Recharge your wallet.')),
                  );
                  CoinWalletSheet.show(context);
                }
              }
            },
            child: Text('Unlock (${episode.coinCost} 🪙)'),
          ),
        ],
      ),
    );
  }
}

