/// ─── app_translations.dart ────────────────────────────────────────
/// Moteur de traduction centralisé — FR / EN / AR
/// Usage depuis n'importe quelle page :
///   final t = context.read<AppStore>().t;
///   Text(t('login'))

enum AppLanguage { fr, en, ar }

class AppTranslations {
  final AppLanguage language;
  const AppTranslations(this.language);

  bool get isRtl => language == AppLanguage.ar;

  String call(String key) => _translate(language, key);

  static String _translate(AppLanguage lang, String key) =>
      _strings[lang]?[key] ?? _strings[AppLanguage.fr]![key] ?? key;

  // ─── Dictionnaire complet ──────────────────────────────────────
  static const Map<AppLanguage, Map<String, String>> _strings = {
    // ════════════════════════════════════════════════ FRANÇAIS ════
    AppLanguage.fr: {
      // Navigation
      'nav_home': 'Accueil',
      'nav_explore': 'Explorer',
      'nav_live': 'Live',
      'nav_profile': 'Profil',
      'nav_notifications': 'Notifications',

      // Auth
      'login': 'Se connecter',
      'logout': 'Déconnexion',
      'register': 'Créer un compte',
      'email': 'Email',
      'password': 'Mot de passe',
      'username': 'Nom d\'utilisateur',
      'display_name': 'Nom affiché',
      'forgot_password': 'Mot de passe oublié ?',
      'no_account': 'Pas encore de compte ?',
      'already_account': 'Déjà un compte ?',
      'auth_error_user_not_found': 'Aucun compte avec cet email.',
      'auth_error_wrong_password': 'Mot de passe incorrect.',
      'auth_error_email_used': 'Cet email est déjà utilisé.',
      'auth_error_username_used': 'Ce nom d\'utilisateur est pris.',
      'auth_error_weak_password':
          'Mot de passe trop faible (min. 6 caractères).',
      'auth_error_invalid_email': 'Adresse email invalide.',
      'auth_error_network': 'Erreur réseau. Vérifiez votre connexion.',
      'auth_error_generic': 'Une erreur s\'est produite. Réessayez.',

      // Profil
      'profile': 'Profil',
      'create_profile': 'Créez votre profil',
      'login_prompt':
          'Connectez-vous pour accéder à votre profil, vos photos et vos lives.',
      'bio_hint': 'Appuyez pour ajouter une bio...',
      'bio_placeholder': 'Décrivez-vous...',
      'followers': 'Abonnés',
      'following': 'Abonnements',
      'lives': 'Lives',
      'verified': 'Vérifié',

      // Photos
      'photos': 'Photos',
      'no_photos': 'Aucune photo',
      'publish_first': 'Publiez votre première photo !',
      'publish_photo': 'Publier une photo',
      'publishing': 'Publication...',
      'publish': 'Publier',
      'publishing_in_progress': 'Publication en cours...',
      'photo_published': 'Photo publiée avec succès !',
      'publish_error': 'Erreur lors de la publication : ',
      'avatar_updated': 'Photo de profil mise à jour !',
      'delete_photo': 'Supprimer la photo ?',
      'delete_irreversible': 'Cette action est irréversible.',

      // Stats
      'stats': 'Stats',
      'total_lives': 'Total de lives',
      'total_followers': 'Abonnés',
      'photos_published': 'Photos publiées',
      'member_since': 'Membre depuis',

      // Live
      'go_live': 'Démarrer un live',
      'end_live': 'Terminer le live',
      'viewers': 'spectateurs',
      'live_title': 'Titre du live',
      'live_category': 'Catégorie',
      'live_ended': 'Live terminé',
      'send_message': 'Envoyer un message...',
      'join_live': 'Rejoindre le live',

      // Explore
      'explore': 'Explorer',
      'search': 'Rechercher...',
      'trending': 'Tendances',
      'categories': 'Catégories',
      'no_results': 'Aucun résultat',

      // Actions communes
      'save': 'Enregistrer',
      'cancel': 'Annuler',
      'delete': 'Supprimer',
      'confirm': 'Confirmer',
      'edit': 'Modifier',
      'share': 'Partager',
      'report': 'Signaler',
      'block': 'Bloquer',
      'follow': 'Suivre',
      'unfollow': 'Ne plus suivre',
      'loading': 'Chargement...',
      'retry': 'Réessayer',
      'error': 'Erreur',
      'success': 'Succès',
      'ok': 'OK',

      // Paramètres
      'settings': 'Paramètres',
      'dark_mode': 'Mode sombre',
      'light_mode': 'Mode clair',
      'language': 'Langue',
      'notifications': 'Notifications',
      'privacy': 'Confidentialité',
      'help': 'Aide',
      'about': 'À propos',

      // Erreurs génériques
      'network_error': 'Erreur réseau. Vérifiez votre connexion.',
      'unknown_error': 'Une erreur est survenue.',
      'permission_denied': 'Permission refusée.',
    },

    // ════════════════════════════════════════════════ ENGLISH ═════
    AppLanguage.en: {
      // Navigation
      'nav_home': 'Home',
      'nav_explore': 'Explore',
      'nav_live': 'Live',
      'nav_profile': 'Profile',
      'nav_notifications': 'Notifications',

      // Auth
      'login': 'Sign in',
      'logout': 'Sign out',
      'register': 'Create account',
      'email': 'Email',
      'password': 'Password',
      'username': 'Username',
      'display_name': 'Display name',
      'forgot_password': 'Forgot password?',
      'no_account': 'Don\'t have an account?',
      'already_account': 'Already have an account?',
      'auth_error_user_not_found': 'No account found with this email.',
      'auth_error_wrong_password': 'Incorrect password.',
      'auth_error_email_used': 'This email is already in use.',
      'auth_error_username_used': 'This username is already taken.',
      'auth_error_weak_password': 'Password too weak (min. 6 characters).',
      'auth_error_invalid_email': 'Invalid email address.',
      'auth_error_network': 'Network error. Check your connection.',
      'auth_error_generic': 'Something went wrong. Please try again.',

      // Profile
      'profile': 'Profile',
      'create_profile': 'Create your profile',
      'login_prompt':
          'Sign in to access your profile, photos and live streams.',
      'bio_hint': 'Tap to add a bio...',
      'bio_placeholder': 'Describe yourself...',
      'followers': 'Followers',
      'following': 'Following',
      'lives': 'Lives',
      'verified': 'Verified',

      // Photos
      'photos': 'Photos',
      'no_photos': 'No photos yet',
      'publish_first': 'Publish your first photo!',
      'publish_photo': 'Publish a photo',
      'publishing': 'Publishing...',
      'publish': 'Publish',
      'publishing_in_progress': 'Publishing...',
      'photo_published': 'Photo published successfully!',
      'publish_error': 'Publishing error: ',
      'avatar_updated': 'Profile picture updated!',
      'delete_photo': 'Delete photo?',
      'delete_irreversible': 'This action cannot be undone.',

      // Stats
      'stats': 'Stats',
      'total_lives': 'Total lives',
      'total_followers': 'Followers',
      'photos_published': 'Published photos',
      'member_since': 'Member since',

      // Live
      'go_live': 'Go live',
      'end_live': 'End live',
      'viewers': 'viewers',
      'live_title': 'Stream title',
      'live_category': 'Category',
      'live_ended': 'Stream ended',
      'send_message': 'Send a message...',
      'join_live': 'Join stream',

      // Explore
      'explore': 'Explore',
      'search': 'Search...',
      'trending': 'Trending',
      'categories': 'Categories',
      'no_results': 'No results found',

      // Common actions
      'save': 'Save',
      'cancel': 'Cancel',
      'delete': 'Delete',
      'confirm': 'Confirm',
      'edit': 'Edit',
      'share': 'Share',
      'report': 'Report',
      'block': 'Block',
      'follow': 'Follow',
      'unfollow': 'Unfollow',
      'loading': 'Loading...',
      'retry': 'Retry',
      'error': 'Error',
      'success': 'Success',
      'ok': 'OK',

      // Settings
      'settings': 'Settings',
      'dark_mode': 'Dark mode',
      'light_mode': 'Light mode',
      'language': 'Language',
      'notifications': 'Notifications',
      'privacy': 'Privacy',
      'help': 'Help',
      'about': 'About',

      // Errors
      'network_error': 'Network error. Check your connection.',
      'unknown_error': 'Something went wrong.',
      'permission_denied': 'Permission denied.',
    },

    // ══════════════════════════════════════════════════ ARABIC ════
    AppLanguage.ar: {
      // Navigation
      'nav_home': 'الرئيسية',
      'nav_explore': 'استكشاف',
      'nav_live': 'بث مباشر',
      'nav_profile': 'الملف الشخصي',
      'nav_notifications': 'الإشعارات',

      // Auth
      'login': 'تسجيل الدخول',
      'logout': 'تسجيل الخروج',
      'register': 'إنشاء حساب',
      'email': 'البريد الإلكتروني',
      'password': 'كلمة المرور',
      'username': 'اسم المستخدم',
      'display_name': 'الاسم المعروض',
      'forgot_password': 'نسيت كلمة المرور؟',
      'no_account': 'ليس لديك حساب؟',
      'already_account': 'لديك حساب بالفعل؟',
      'auth_error_user_not_found': 'لا يوجد حساب بهذا البريد الإلكتروني.',
      'auth_error_wrong_password': 'كلمة المرور غير صحيحة.',
      'auth_error_email_used': 'هذا البريد الإلكتروني مستخدم بالفعل.',
      'auth_error_username_used': 'اسم المستخدم هذا محجوز.',
      'auth_error_weak_password': 'كلمة المرور ضعيفة جداً (6 أحرف على الأقل).',
      'auth_error_invalid_email': 'عنوان البريد الإلكتروني غير صالح.',
      'auth_error_network': 'خطأ في الشبكة. تحقق من اتصالك.',
      'auth_error_generic': 'حدث خطأ ما. يرجى المحاولة مرة أخرى.',

      // Profile
      'profile': 'الملف الشخصي',
      'create_profile': 'أنشئ ملفك الشخصي',
      'login_prompt': 'سجّل دخولك للوصول إلى ملفك الشخصي وصورك وبثوثاتك.',
      'bio_hint': 'اضغط لإضافة نبذة...',
      'bio_placeholder': 'صِف نفسك...',
      'followers': 'المتابعون',
      'following': 'المتابَعون',
      'lives': 'البث المباشر',
      'verified': 'موثّق',

      // Photos
      'photos': 'الصور',
      'no_photos': 'لا توجد صور',
      'publish_first': 'انشر صورتك الأولى!',
      'publish_photo': 'نشر صورة',
      'publishing': 'جارٍ النشر...',
      'publish': 'نشر',
      'publishing_in_progress': 'جارٍ النشر...',
      'photo_published': 'تم نشر الصورة بنجاح!',
      'publish_error': 'خطأ في النشر: ',
      'avatar_updated': 'تم تحديث صورة الملف الشخصي!',
      'delete_photo': 'حذف الصورة؟',
      'delete_irreversible': 'هذا الإجراء لا يمكن التراجع عنه.',

      // Stats
      'stats': 'الإحصاء',
      'total_lives': 'إجمالي البث المباشر',
      'total_followers': 'المتابعون',
      'photos_published': 'الصور المنشورة',
      'member_since': 'عضو منذ',

      // Live
      'go_live': 'بدء البث',
      'end_live': 'إنهاء البث',
      'viewers': 'مشاهد',
      'live_title': 'عنوان البث',
      'live_category': 'الفئة',
      'live_ended': 'انتهى البث',
      'send_message': 'أرسل رسالة...',
      'join_live': 'الانضمام إلى البث',

      // Explore
      'explore': 'استكشاف',
      'search': 'بحث...',
      'trending': 'الرائج',
      'categories': 'الفئات',
      'no_results': 'لا توجد نتائج',

      // Common actions
      'save': 'حفظ',
      'cancel': 'إلغاء',
      'delete': 'حذف',
      'confirm': 'تأكيد',
      'edit': 'تعديل',
      'share': 'مشاركة',
      'report': 'إبلاغ',
      'block': 'حظر',
      'follow': 'متابعة',
      'unfollow': 'إلغاء المتابعة',
      'loading': 'جارٍ التحميل...',
      'retry': 'إعادة المحاولة',
      'error': 'خطأ',
      'success': 'نجاح',
      'ok': 'حسناً',

      // Settings
      'settings': 'الإعدادات',
      'dark_mode': 'الوضع الداكن',
      'light_mode': 'الوضع الفاتح',
      'language': 'اللغة',
      'notifications': 'الإشعارات',
      'privacy': 'الخصوصية',
      'help': 'المساعدة',
      'about': 'حول التطبيق',

      // Errors
      'network_error': 'خطأ في الشبكة. تحقق من اتصالك.',
      'unknown_error': 'حدث خطأ ما.',
      'permission_denied': 'تم رفض الإذن.',
    },
  };
}
