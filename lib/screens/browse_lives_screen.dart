import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:stream_vision_ai/generated/l10n/app_localizations.dart';
import '../models/live_stream_model.dart';
import '../store/app_store.dart';
import '../utils/theme.dart';
import 'live_viewer_screen.dart';

class BrowseLivesScreen extends StatefulWidget {
  const BrowseLivesScreen({super.key});

  @override
  State<BrowseLivesScreen> createState() => _BrowseLivesScreenState();
}

class _BrowseLivesScreenState extends State<BrowseLivesScreen> {
  final _searchCtrl = TextEditingController();
  StreamCategory? _selectedCategory;
  String _searchQuery = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final isDark = store.isDarkMode;
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      backgroundColor: AppColors.getBackground(isDark),
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(isDark, l10n),
            _buildSearchBar(isDark, l10n),
            _buildCategoryFilter(isDark, l10n),
            Expanded(child: _buildStreamList(store, isDark, l10n)),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(bool isDark, AppLocalizations l10n) => Padding(
    padding: const EdgeInsets.fromLTRB(
      AppSpacing.lg,
      AppSpacing.lg,
      AppSpacing.lg,
      AppSpacing.sm,
    ),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          l10n.browseTitle,
          style: AppTypography.heading2(AppColors.getTextPrimary(isDark)),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: AppColors.error.withOpacity(0.15),
            borderRadius: BorderRadius.circular(AppRadius.full),
            border: Border.all(color: AppColors.error.withOpacity(0.4)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: const BoxDecoration(
                  color: AppColors.error,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 5),
              Text(
                l10n.browseLive,
                style: const TextStyle(
                  color: AppColors.error,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  ).animate().fadeIn();

  Widget _buildSearchBar(bool isDark, AppLocalizations l10n) => Padding(
    padding: const EdgeInsets.symmetric(
      horizontal: AppSpacing.lg,
      vertical: AppSpacing.sm,
    ),
    child: TextField(
      controller: _searchCtrl,
      style: TextStyle(color: AppColors.getTextPrimary(isDark)),
      onChanged: (v) => setState(() => _searchQuery = v.toLowerCase()),
      decoration: InputDecoration(
        hintText: l10n.browseSearch,
        hintStyle: TextStyle(color: AppColors.getTextTertiary(isDark)),
        prefixIcon: Icon(
          Icons.search,
          color: AppColors.getTextTertiary(isDark),
        ),
        suffixIcon: _searchQuery.isNotEmpty
            ? IconButton(
                icon: Icon(
                  Icons.clear,
                  color: AppColors.getTextTertiary(isDark),
                ),
                onPressed: () {
                  _searchCtrl.clear();
                  setState(() => _searchQuery = '');
                },
              )
            : null,
      ),
    ),
  ).animate().fadeIn(delay: 100.ms);

  Widget _buildCategoryFilter(bool isDark, AppLocalizations l10n) => SizedBox(
    height: 40,
    child: ListView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      children: [
        _categoryChip(null, l10n.browseAll, isDark),
        ...StreamCategory.values.map(
          (c) => _categoryChip(c, '${c.emoji} ${c.label}', isDark),
        ),
      ],
    ),
  ).animate().fadeIn(delay: 200.ms);

  Widget _categoryChip(StreamCategory? cat, String label, bool isDark) {
    final selected = _selectedCategory == cat;
    return Padding(
      padding: const EdgeInsets.only(right: AppSpacing.sm),
      child: FilterChip(
        label: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: selected ? Colors.white : AppColors.getTextSecondary(isDark),
            fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
          ),
        ),
        selected: selected,
        onSelected: (_) => setState(() => _selectedCategory = cat),
        selectedColor: AppColors.primary,
        backgroundColor: AppColors.getCard(isDark),
        side: BorderSide(
          color: selected ? AppColors.primary : AppColors.getBorder(isDark),
        ),
        showCheckmark: false,
      ),
    );
  }

  Widget _buildStreamList(AppStore store, bool isDark, AppLocalizations l10n) {
    return StreamBuilder<List<LiveStream>>(
      stream: store.firestore.getLiveStreams(category: _selectedCategory),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return _buildShimmer(isDark);
        }

        if (snapshot.hasError) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.wifi_off_rounded,
                  size: 48,
                  color: AppColors.getTextTertiary(isDark),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  l10n.networkError,
                  style: AppTypography.body(AppColors.getTextSecondary(isDark)),
                ),
              ],
            ),
          );
        }

        var streams = snapshot.data ?? [];

        if (_searchQuery.isNotEmpty) {
          streams = streams
              .where(
                (s) =>
                    s.title.toLowerCase().contains(_searchQuery) ||
                    s.streamerName.toLowerCase().contains(_searchQuery) ||
                    s.streamerUsername.toLowerCase().contains(_searchQuery),
              )
              .toList();
        }

        if (streams.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.live_tv_outlined,
                  size: 64,
                  color: AppColors.getTextTertiary(isDark),
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  l10n.browseNoLives,
                  style: AppTypography.heading3(
                    AppColors.getTextSecondary(isDark),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  l10n.browseStartFirst,
                  style: AppTypography.bodySmall(
                    AppColors.getTextTertiary(isDark),
                  ),
                ),
              ],
            ),
          );
        }

        return GridView.builder(
          padding: const EdgeInsets.all(AppSpacing.lg),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            childAspectRatio: 0.72,
            crossAxisSpacing: AppSpacing.md,
            mainAxisSpacing: AppSpacing.md,
          ),
          itemCount: streams.length,
          itemBuilder: (ctx, i) => _buildStreamCard(streams[i], isDark, i)
              .animate()
              .fadeIn(delay: Duration(milliseconds: i * 60))
              .scale(begin: const Offset(0.9, 0.9)),
        );
      },
    );
  }

  Widget _buildStreamCard(LiveStream stream, bool isDark, int index) {
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => LiveViewerScreen(stream: stream)),
      ),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.getCard(isDark),
          borderRadius: BorderRadius.circular(AppRadius.lg),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(isDark ? 0.3 : 0.08),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ClipRRect(
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(AppRadius.lg),
                    ),
                    child: stream.thumbnailUrl != null
                        ? CachedNetworkImage(
                            imageUrl: stream.thumbnailUrl!,
                            fit: BoxFit.cover,
                            placeholder: (_, __) => Container(
                              color: AppColors.getBorder(isDark),
                              child: Icon(
                                Icons.videocam,
                                size: 32,
                                color: AppColors.getTextTertiary(isDark),
                              ),
                            ),
                            errorWidget: (_, __, ___) =>
                                _thumbnailPlaceholder(stream, isDark),
                          )
                        : _thumbnailPlaceholder(stream, isDark),
                  ),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.vertical(
                        top: Radius.circular(AppRadius.lg),
                      ),
                      gradient: AppGradients.darkOverlay,
                    ),
                  ),
                  Positioned(
                    top: 8,
                    left: 8,
                    right: 8,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            gradient: AppGradients.liveGradient,
                            borderRadius: BorderRadius.circular(AppRadius.full),
                          ),
                          child: const Text(
                            '🔴 LIVE',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 9,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.6),
                            borderRadius: BorderRadius.circular(AppRadius.full),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.visibility,
                                size: 10,
                                color: Colors.white,
                              ),
                              const SizedBox(width: 3),
                              Text(
                                _formatViewers(stream.viewerCount),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Positioned(
                    bottom: 8,
                    left: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.65),
                        borderRadius: BorderRadius.circular(AppRadius.full),
                      ),
                      child: Text(
                        '${stream.category.emoji} ${stream.category.label}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.sm),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 16,
                    backgroundColor: AppColors.primary.withOpacity(0.2),
                    backgroundImage: stream.streamerAvatar != null
                        ? CachedNetworkImageProvider(stream.streamerAvatar!)
                        : null,
                    child: stream.streamerAvatar == null
                        ? Text(
                            stream.streamerName.isNotEmpty
                                ? stream.streamerName[0].toUpperCase()
                                : '?',
                            style: const TextStyle(
                              color: AppColors.primary,
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          )
                        : null,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          stream.title,
                          style: TextStyle(
                            color: AppColors.getTextPrimary(isDark),
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          stream.streamerName,
                          style: TextStyle(
                            color: AppColors.getTextTertiary(isDark),
                            fontSize: 11,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _thumbnailPlaceholder(LiveStream stream, bool isDark) => Container(
    decoration: BoxDecoration(
      gradient: LinearGradient(
        colors: [
          AppColors.primary.withOpacity(0.3),
          AppColors.secondary.withOpacity(0.3),
        ],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
    ),
    child: Center(
      child: Text(stream.category.emoji, style: const TextStyle(fontSize: 36)),
    ),
  );

  String _formatViewers(int count) {
    if (count >= 1000) return '${(count / 1000).toStringAsFixed(1)}K';
    return count.toString();
  }

  Widget _buildShimmer(bool isDark) {
    return GridView.builder(
      padding: const EdgeInsets.all(AppSpacing.lg),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 0.72,
        crossAxisSpacing: AppSpacing.md,
        mainAxisSpacing: AppSpacing.md,
      ),
      itemCount: 6,
      itemBuilder: (_, i) =>
          Container(
                decoration: BoxDecoration(
                  color: AppColors.getCard(isDark),
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                ),
                child: Column(
                  children: [
                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                          color: AppColors.getBorder(isDark),
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(AppRadius.lg),
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(AppSpacing.sm),
                      child: Column(
                        children: [
                          Container(
                            height: 12,
                            decoration: BoxDecoration(
                              color: AppColors.getBorder(isDark),
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Container(
                            height: 10,
                            width: 80,
                            decoration: BoxDecoration(
                              color: AppColors.getBorder(isDark),
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              )
              .animate(onPlay: (c) => c.repeat(reverse: true))
              .shimmer(duration: 1200.ms, color: AppColors.getCard(isDark)),
    );
  }
}
