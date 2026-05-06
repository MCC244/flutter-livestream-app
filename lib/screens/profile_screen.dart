import 'package:flutter/foundation.dart' show kIsWeb;
import 'dart:io' show File;
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../models/user_model.dart';
import '../models/live_stream_model.dart';
import '../store/app_store.dart';
import '../store/app_translations.dart';
import '../utils/theme.dart';
import 'login_screen.dart';

/// ─── Profile Screen ───────────────────────────────────────────────
/// Toutes les chaînes passent par store.t('clé') — zéro string hardcodé.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabCtrl;
  bool _isEditingBio = false;
  bool _isUploadingPhoto = false;
  final _bioCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    _bioCtrl.dispose();
    super.dispose();
  }

  // ─── Settings bottom sheet ─────────────────────────────────────
  void _showSettingsSheet(AppStore store) {
    final isDark = store.isDarkMode;
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.getCard(isDark),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => StatefulBuilder(
        builder: (ctx, setSheet) {
          final t = store.t;
          return Directionality(
            textDirection: store.textDirection,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Handle
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.getBorder(isDark),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // ── Dark / Light toggle ──
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Icon(
                            isDark
                                ? Icons.dark_mode_rounded
                                : Icons.light_mode_rounded,
                            color: AppColors.primary,
                            size: 22,
                          ),
                          const SizedBox(width: 12),
                          Text(
                            isDark ? t('dark_mode') : t('light_mode'),
                            style: TextStyle(
                              color: AppColors.getTextPrimary(isDark),
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      Switch.adaptive(
                        value: isDark,
                        activeColor: AppColors.primary,
                        onChanged: (_) async {
                          await store.toggleDarkMode();
                          setSheet(() {});
                        },
                      ),
                    ],
                  ),

                  const SizedBox(height: 20),
                  Divider(color: AppColors.getBorder(isDark)),
                  const SizedBox(height: 16),

                  // ── Language selector ──
                  Text(
                    t('language'),
                    style: TextStyle(
                      color: AppColors.getTextSecondary(isDark),
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      _langChip(
                        '🇫🇷',
                        'FR',
                        AppLanguage.fr,
                        store,
                        isDark,
                        setSheet,
                      ),
                      const SizedBox(width: 10),
                      _langChip(
                        '🇬🇧',
                        'EN',
                        AppLanguage.en,
                        store,
                        isDark,
                        setSheet,
                      ),
                      const SizedBox(width: 10),
                      _langChip(
                        '🇸🇦',
                        'AR',
                        AppLanguage.ar,
                        store,
                        isDark,
                        setSheet,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _langChip(
    String flag,
    String label,
    AppLanguage lang,
    AppStore store,
    bool isDark,
    StateSetter setSheet,
  ) {
    final selected = store.appLanguage == lang;
    return GestureDetector(
      onTap: () async {
        await store.setLanguage(lang); // persiste + notifyListeners global
        setSheet(() {});
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.primary.withOpacity(0.15)
              : AppColors.getBackground(isDark),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.getBorder(isDark),
            width: selected ? 2 : 1,
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(flag, style: const TextStyle(fontSize: 18)),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: selected
                    ? AppColors.primary
                    : AppColors.getTextSecondary(isDark),
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Avatar ────────────────────────────────────────────────────
  Future<void> _pickAndUploadAvatar(AppStore store) async {
    final picker = ImagePicker();
    final file = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );
    if (file == null || store.currentUser == null) return;
    try {
      String url;
      if (kIsWeb) {
        url = await store.firestore.uploadAvatar(
          userId: store.currentUser!.uid,
          imageBytes: await file.readAsBytes(),
        );
      } else {
        url = await store.firestore.uploadAvatar(
          userId: store.currentUser!.uid,
          imageFile: File(file.path),
        );
      }
      store.setCurrentUser(store.currentUser!.copyWith(avatarUrl: url));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(store.t('avatar_updated')),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${store.t('error')}: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  // ─── Publish photo ─────────────────────────────────────────────
  Future<void> _pickAndPublishPhoto(AppStore store) async {
    final picker = ImagePicker();
    final file = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );
    if (file == null || store.currentUser == null) return;

    setState(() => _isUploadingPhoto = true);
    try {
      if (kIsWeb) {
        await store.firestore.publishPhoto(
          userId: store.currentUser!.uid,
          imageBytes: await file.readAsBytes(),
        );
      } else {
        await store.firestore.publishPhoto(
          userId: store.currentUser!.uid,
          imageFile: File(file.path),
        );
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(store.t('photo_published')),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${store.t('publish_error')}$e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isUploadingPhoto = false);
    }
  }

  Future<void> _saveBio(AppStore store) async {
    if (store.currentUser == null) return;
    await store.auth.updateProfile(
      uid: store.currentUser!.uid,
      bio: _bioCtrl.text.trim(),
    );
    store.setCurrentUser(
      store.currentUser!.copyWith(bio: _bioCtrl.text.trim()),
    );
    setState(() => _isEditingBio = false);
  }

  // ─── Build ─────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final isDark = store.isDarkMode;

    if (!store.isLoggedIn) return _buildGuestView(store);

    return Directionality(
      textDirection: store.textDirection,
      child: Scaffold(
        backgroundColor: AppColors.getBackground(isDark),
        body: StreamBuilder<AppUser?>(
          stream: store.firestore.getUserStream(store.currentUser!.uid),
          builder: (context, snap) {
            final user = snap.data ?? store.currentUser!;
            return NestedScrollView(
              headerSliverBuilder: (_, __) => [_buildSliverHeader(user, store)],
              body: TabBarView(
                controller: _tabCtrl,
                children: [
                  _buildPhotosTab(user, store),
                  _buildStatsTab(user, store),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  // ─── Sliver Header ─────────────────────────────────────────────
  SliverAppBar _buildSliverHeader(AppUser user, AppStore store) {
    final isDark = store.isDarkMode;
    final t = store.t;

    return SliverAppBar(
      expandedHeight: 340,
      floating: false,
      pinned: true,
      backgroundColor: AppColors.getBackground(isDark),
      actions: [
        IconButton(
          icon: Icon(
            Icons.tune_rounded,
            color: AppColors.getTextPrimary(isDark),
          ),
          tooltip: t('settings'),
          onPressed: () => _showSettingsSheet(store),
        ),
        IconButton(
          icon: Icon(
            isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
            color: AppColors.getTextPrimary(isDark),
          ),
          tooltip: isDark ? t('light_mode') : t('dark_mode'),
          onPressed: () => store.toggleDarkMode(),
        ),
        IconButton(
          icon: Icon(
            Icons.logout_rounded,
            color: AppColors.getTextPrimary(isDark),
          ),
          tooltip: t('logout'),
          onPressed: () async => await store.logout(),
        ),
      ],
      flexibleSpace: FlexibleSpaceBar(
        background: Container(
          color: AppColors.getBackground(isDark),
          child: SafeArea(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const SizedBox(height: 12),

                // Avatar
                Stack(
                  children: [
                    GestureDetector(
                      onTap: () => _pickAndUploadAvatar(store),
                      child: CircleAvatar(
                        radius: 50,
                        backgroundColor: AppColors.primary.withOpacity(0.2),
                        backgroundImage: user.avatarUrl != null
                            ? CachedNetworkImageProvider(user.avatarUrl!)
                            : null,
                        child: user.avatarUrl == null
                            ? Text(
                                user.displayName.isNotEmpty
                                    ? user.displayName[0].toUpperCase()
                                    : '?',
                                style: const TextStyle(
                                  fontSize: 36,
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.w700,
                                ),
                              )
                            : null,
                      ),
                    ),
                    Positioned(
                      bottom: 2,
                      right: 2,
                      child: Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: AppColors.getBackground(isDark),
                            width: 2,
                          ),
                        ),
                        child: const Icon(
                          Icons.camera_alt,
                          size: 14,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ).animate().scale(duration: 400.ms, curve: Curves.elasticOut),

                const SizedBox(height: 8),

                // Name
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      user.displayName,
                      style: AppTypography.heading2(
                        AppColors.getTextPrimary(isDark),
                      ),
                    ),
                    if (user.isVerified) ...[
                      const SizedBox(width: 6),
                      const Icon(
                        Icons.verified,
                        size: 18,
                        color: AppColors.primary,
                      ),
                    ],
                  ],
                ),
                Text(
                  '@${user.username}',
                  style: AppTypography.bodySmall(
                    AppColors.getTextSecondary(isDark),
                  ),
                ),

                const SizedBox(height: 8),

                // Bio
                if (_isEditingBio)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _bioCtrl,
                            textDirection: store.textDirection,
                            style: TextStyle(
                              color: AppColors.getTextPrimary(isDark),
                              fontSize: 13,
                            ),
                            maxLines: 2,
                            decoration: InputDecoration(
                              hintText: t('bio_placeholder'),
                              hintStyle: TextStyle(
                                color: AppColors.getTextTertiary(isDark),
                              ),
                              isDense: true,
                              contentPadding: const EdgeInsets.all(10),
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(
                            Icons.check,
                            color: AppColors.success,
                          ),
                          onPressed: () => _saveBio(store),
                        ),
                        IconButton(
                          icon: Icon(
                            Icons.close,
                            color: AppColors.getTextTertiary(isDark),
                          ),
                          onPressed: () =>
                              setState(() => _isEditingBio = false),
                        ),
                      ],
                    ),
                  )
                else
                  GestureDetector(
                    onTap: () {
                      _bioCtrl.text = user.bio;
                      setState(() => _isEditingBio = true);
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 32),
                      child: Text(
                        user.bio.isEmpty ? t('bio_hint') : user.bio,
                        textDirection: store.textDirection,
                        style: TextStyle(
                          color: user.bio.isEmpty
                              ? AppColors.getTextTertiary(isDark)
                              : AppColors.getTextSecondary(isDark),
                          fontSize: 13,
                        ),
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),

                const SizedBox(height: 12),

                // Stats row
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _statItem(
                      user.followersCount.toString(),
                      t('followers'),
                      isDark,
                    ),
                    _divider(isDark),
                    _statItem(
                      user.followingCount.toString(),
                      t('following'),
                      isDark,
                    ),
                    _divider(isDark),
                    _statItem(user.totalStreams.toString(), t('lives'), isDark),
                  ],
                ),

                const SizedBox(height: 12),

                // TabBar
                TabBar(
                  controller: _tabCtrl,
                  labelColor: AppColors.primary,
                  unselectedLabelColor: AppColors.getTextTertiary(isDark),
                  indicatorColor: AppColors.primary,
                  tabs: [
                    Tab(
                      icon: const Icon(Icons.photo_library_outlined),
                      text: t('photos'),
                    ),
                    Tab(
                      icon: const Icon(Icons.bar_chart_rounded),
                      text: t('stats'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _statItem(String value, String label, bool isDark) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16),
    child: Column(
      children: [
        Text(
          value,
          style: TextStyle(
            color: AppColors.getTextPrimary(isDark),
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
        Text(
          label,
          style: AppTypography.caption(AppColors.getTextSecondary(isDark)),
        ),
      ],
    ),
  );

  Widget _divider(bool isDark) =>
      Container(width: 1, height: 28, color: AppColors.getBorder(isDark));

  // ─── Photos Tab ──────────────────────────────────────────────────
  Widget _buildPhotosTab(AppUser user, AppStore store) {
    final isDark = store.isDarkMode;
    final t = store.t;

    return StreamBuilder<List<AppPhoto>>(
      stream: store.firestore.getUserPhotos(user.uid),
      builder: (_, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(color: AppColors.primary),
          );
        }
        final photos = snap.data ?? [];

        return Stack(
          children: [
            if (photos.isEmpty)
              Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.photo_camera_outlined,
                      size: 56,
                      color: AppColors.getTextTertiary(isDark),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      t('no_photos'),
                      style: AppTypography.heading3(
                        AppColors.getTextSecondary(isDark),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      t('publish_first'),
                      style: AppTypography.bodySmall(
                        AppColors.getTextTertiary(isDark),
                      ),
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton.icon(
                      onPressed: _isUploadingPhoto
                          ? null
                          : () => _pickAndPublishPhoto(store),
                      icon: _isUploadingPhoto
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.add_photo_alternate_outlined),
                      label: Text(
                        _isUploadingPhoto
                            ? t('publishing')
                            : t('publish_photo'),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 12,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppRadius.lg),
                        ),
                      ),
                    ).animate().fadeIn(delay: 200.ms),
                  ],
                ),
              )
            else
              GridView.builder(
                padding: const EdgeInsets.fromLTRB(2, 2, 2, 88),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  crossAxisSpacing: 2,
                  mainAxisSpacing: 2,
                ),
                itemCount: photos.length,
                itemBuilder: (_, i) => GestureDetector(
                  onLongPress: () => _confirmDeletePhoto(photos[i], store),
                  child: CachedNetworkImage(
                    imageUrl: photos[i].imageUrl,
                    fit: BoxFit.cover,
                    placeholder: (_, __) => Container(
                      color: AppColors.getCard(isDark),
                      child: Icon(
                        Icons.image,
                        color: AppColors.getTextTertiary(isDark),
                      ),
                    ),
                  ).animate().fadeIn(delay: Duration(milliseconds: i * 40)),
                ),
              ),

            if (photos.isNotEmpty)
              Positioned(
                bottom: 20,
                right: 20,
                child:
                    FloatingActionButton.extended(
                      onPressed: _isUploadingPhoto
                          ? null
                          : () => _pickAndPublishPhoto(store),
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      icon: _isUploadingPhoto
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.add_photo_alternate_outlined),
                      label: Text(
                        _isUploadingPhoto ? t('publishing') : t('publish'),
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ).animate().scale(
                      delay: 100.ms,
                      duration: 300.ms,
                      curve: Curves.elasticOut,
                    ),
              ),

            if (_isUploadingPhoto)
              Container(
                color: Colors.black.withOpacity(0.35),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const CircularProgressIndicator(color: AppColors.primary),
                      const SizedBox(height: 14),
                      Text(
                        t('publishing_in_progress'),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  Future<void> _confirmDeletePhoto(AppPhoto photo, AppStore store) async {
    final t = store.t;
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => Directionality(
        textDirection: store.textDirection,
        child: AlertDialog(
          title: Text(t('delete_photo')),
          content: Text(t('delete_irreversible')),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(t('cancel')),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
              child: Text(t('delete')),
            ),
          ],
        ),
      ),
    );
    if (ok == true) await store.firestore.deletePhoto(photo);
  }

  // ─── Stats Tab ──────────────────────────────────────────────────
  Widget _buildStatsTab(AppUser user, AppStore store) {
    final isDark = store.isDarkMode;
    final t = store.t;

    return StreamBuilder<List<AppPhoto>>(
      stream: store.firestore.getUserPhotos(user.uid),
      builder: (_, snap) {
        final photoCount = snap.data?.length ?? 0;
        return ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            _statCard(
              '🎥',
              t('total_lives'),
              user.totalStreams.toString(),
              isDark,
            ),
            _statCard(
              '👥',
              t('total_followers'),
              user.followersCount.toString(),
              isDark,
            ),
            _statCard(
              '📸',
              t('photos_published'),
              photoCount.toString(),
              isDark,
            ),
            _statCard(
              '📅',
              t('member_since'),
              _formatDate(user.createdAt),
              isDark,
            ),
          ],
        );
      },
    );
  }

  Widget _statCard(String emoji, String label, String value, bool isDark) =>
      Container(
        margin: const EdgeInsets.only(bottom: AppSpacing.md),
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: BoxDecoration(
          color: AppColors.getCard(isDark),
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(color: AppColors.getBorder(isDark)),
        ),
        child: Row(
          children: [
            Text(emoji, style: const TextStyle(fontSize: 28)),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.body(AppColors.getTextSecondary(isDark)),
              ),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                value,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.end,
                style: AppTypography.heading3(AppColors.getTextPrimary(isDark)),
              ),
            ),
          ],
        ),
      ).animate().fadeIn().slideX(begin: -0.05);

  String _formatDate(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

  // ─── Guest View ─────────────────────────────────────────────────
  Widget _buildGuestView(AppStore store) {
    final isDark = store.isDarkMode;
    final t = store.t;

    return Directionality(
      textDirection: store.textDirection,
      child: Scaffold(
        backgroundColor: AppColors.getBackground(isDark),
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          actions: [
            IconButton(
              icon: Icon(
                isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
                color: AppColors.getTextPrimary(isDark),
              ),
              onPressed: () => store.toggleDarkMode(),
            ),
            IconButton(
              icon: Icon(
                Icons.tune_rounded,
                color: AppColors.getTextPrimary(isDark),
              ),
              onPressed: () => _showSettingsSheet(store),
            ),
          ],
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: SingleChildScrollView(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withOpacity(0.15),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.person_outline,
                      size: 44,
                      color: AppColors.primary,
                    ),
                  ).animate().scale(curve: Curves.elasticOut, duration: 500.ms),

                  const SizedBox(height: AppSpacing.xl),
                  Text(
                    t('create_profile'),
                    style: AppTypography.heading2(
                      AppColors.getTextPrimary(isDark),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    t('login_prompt'),
                    style: AppTypography.bodySmall(
                      AppColors.getTextSecondary(isDark),
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppSpacing.xxxl),

                  SizedBox(
                    width: double.infinity,
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: AppGradients.primaryGradient,
                        borderRadius: BorderRadius.circular(AppRadius.lg),
                      ),
                      child: ElevatedButton(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const LoginScreen(),
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          shadowColor: Colors.transparent,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                        ),
                        child: Text(
                          t('login'),
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
