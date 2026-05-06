import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Supported languages
class SupportedLanguage {
  final String code;
  final String name;
  final String nativeName;
  final String flag;

  const SupportedLanguage({
    required this.code,
    required this.name,
    required this.nativeName,
    required this.flag,
  });
}

const List<SupportedLanguage> supportedLanguages = [
  SupportedLanguage(code: 'fr', name: 'French', nativeName: 'Francais', flag: 'FR'),
  SupportedLanguage(code: 'en', name: 'English', nativeName: 'English', flag: 'EN'),
  SupportedLanguage(code: 'ar', name: 'Arabic', nativeName: 'العربية', flag: 'AR'),
];

/// Translations data
class Translations {
  static final Map<String, Map<String, String>> _translations = {
    // French translations
    'fr': {
      // App
      'app.name': 'StreamVision AI',
      'app.tagline': 'Diffusion Intelligente',
      'app.aiReady': 'IA Prete',

      // Navigation
      'nav.home': 'Accueil',
      'nav.browse': 'Explorer',
      'nav.goLive': 'Go Live',
      'nav.profile': 'Profil',

      // Onboarding
      'onboarding.welcome': 'Bienvenue sur StreamVision AI',
      'onboarding.welcomeSubtitle':
          'L\'application de streaming poussee par l\'IA pour les createurs de contenu',
      'onboarding.gestureTutorial': 'Controles Gestuels',
      'onboarding.gestureTutorialSubtitle':
          'Controler votre stream avec des gestes naturels',
      'onboarding.permissions': 'Permissions',
      'onboarding.permissionsSubtitle':
          'Accordez les permissions necessaires pour commencer',
      'onboarding.skip': 'Passer',
      'onboarding.next': 'Suivant',
      'onboarding.getStarted': 'Commencer',

      // Gestures
      'gestures.peaceSign': 'V de la Paix',
      'gestures.peaceSignDesc': 'Demarrer/Arreter',
      'gestures.thumbsUp': 'Pouce leve',
      'gestures.thumbsUpDesc': 'Prendre photo',
      'gestures.openPalm': 'Paume ouverte',
      'gestures.openPalmDesc': 'Pause stream',
      'gestures.armsCrossed': 'Bras croises',
      'gestures.armsCrossedDesc': 'Couper a noir',
      'gestures.pointingIndex': 'Index pointe',
      'gestures.pointingIndexDesc': 'Zoom highlight',
      'gestures.doubleThumbsUp': 'Double pouce',
      'gestures.doubleThumbsUpDesc': 'Reaction overlay',

      // Home
      'home.readyToStream': 'Pret a diffuser?',
      'home.heroSubtitle':
          'Demarrez votre live avec controles gestuels, cadrage intelligent et coaching en temps reel.',
      'home.startCamera': 'Demarrer la Camera',
      'home.settings': 'Parametres',
      'home.featured': 'En vedette',
      'home.trending': 'Tendances',
      'home.recentlyStarted': 'Commences recemment',

      // Browse Lives
      'browse.title': 'Explorer les Lives',
      'browse.search': 'Rechercher...',
      'browse.categories': 'Categories',
      'browse.all': 'Tous',
      'browse.gaming': 'Jeux',
      'browse.music': 'Musique',
      'browse.talk': 'Discussion',
      'browse.creative': 'Creation',
      'browse.sports': 'Sports',
      'browse.viewers': 'spectateurs',
      'browse.live': 'EN DIRECT',
      'browse.noLives': 'Aucun live pour le moment',
      'browse.startFirst': 'Soyez le premier a diffuser!',

      // Go Live
      'goLive.title': 'Commencer un Live',
      'goLive.streamTitle': 'Titre du stream',
      'goLive.streamTitleHint': 'Quel est le sujet de votre stream?',
      'goLive.category': 'Categorie',
      'goLive.selectCategory': 'Selectionnez une categorie',
      'goLive.goLive': 'COMMENCER LE LIVE',
      'goLive.goingLive': 'Vous etes en direct!',
      'goLive.endStream': 'Terminer le stream',
      'goLive.shareLink': 'Partager le lien',
      'goLive.copyLink': 'Copier le lien',

      // Live Viewer
      'viewer.chat': 'Chat',
      'viewer.sendMessage': 'Envoyer un message...',
      'viewer.send': 'Envoyer',
      'viewer.reactions': 'Reactions',
      'viewer.share': 'Partager',
      'viewer.report': 'Signaler',
      'viewer.mute': 'Muet',
      'viewer.fullscreen': 'Plein ecran',
      'viewer.leave': 'Quitter',

      // Profile
      'profile.title': 'Mon Profil',
      'profile.editProfile': 'Modifier le profil',
      'profile.myStreams': 'Mes Streams',
      'profile.followers': 'Abonnes',
      'profile.following': 'Abonnements',
      'profile.totalViews': 'Vues totales',
      'profile.settings': 'Parametres',
      'profile.darkMode': 'Mode Sombre',
      'profile.notifications': 'Notifications',
      'profile.privacy': 'Confidentialite',
      'profile.help': 'Aide',
      'profile.logout': 'Deconnexion',
      'profile.version': 'Version',

      // Photo Capture
      'photo.capture': 'Capturer',
      'photo.effects': 'Effets',
      'photo.filter': 'Filtre',
      'photo.download': 'Telecharger',
      'photo.saved': 'Photo sauvegardee!',
      'photo.saveError': 'Erreur lors de la sauvegarde',

      // Camera
      'camera.front': 'Avant',
      'camera.back': 'Arriere',
      'camera.scenes': 'Scenes',
      'camera.standard': 'Standard',
      'camera.portrait': 'Portrait',
      'camera.wide': 'Large',
      'camera.screen': 'Ecran',

      // Settings
      'settings.title': 'Parametres',
      'settings.appearance': 'Apparence',
      'settings.darkMode': 'Mode Sombre',
      'settings.lightMode': 'Mode Clair',
      'settings.language': 'Langue',
      'settings.camera': 'Camera',
      'settings.backgrounds': 'Arriere-plans',
      'settings.backgroundStyle': 'Style d\'arriere-plan',
      'settings.streaming': 'Diffusion',
      'settings.platform': 'Plateforme',
      'settings.streamKey': 'Cle de stream',
      'settings.streamQuality': 'Qualite',
      'settings.about': 'A propos',
      'settings.version': 'Version',

      // Coaching messages
      'coaching.photoSaved': 'Photo sauvegardee!',
      'coaching.recordingStarted': 'Enregistrement demarre',
      'coaching.recordingSaved': 'Enregistrement sauvegarde',
      'coaching.sceneSwitched': 'Mode change',
      'coaching.failedToCapture': 'Echec de capture',
      'coaching.positionWarning': 'Deplacez-vous vers le centre',
      'coaching.goodFraming': 'Bon cadrage!',

      // Common
      'common.save': 'Enregistrer',
      'common.cancel': 'Annuler',
      'common.done': 'Termine',
      'common.loading': 'Chargement...',
      'common.error': 'Erreur',
      'common.retry': 'Reessayer',
      'common.close': 'Fermer',
    },

    // English translations
    'en': {
      // App
      'app.name': 'StreamVision AI',
      'app.tagline': 'Intelligent Streaming',
      'app.aiReady': 'AI Ready',

      // Navigation
      'nav.home': 'Home',
      'nav.browse': 'Browse',
      'nav.goLive': 'Go Live',
      'nav.profile': 'Profile',

      // Onboarding
      'onboarding.welcome': 'Welcome to StreamVision AI',
      'onboarding.welcomeSubtitle':
          'The AI-powered streaming app for content creators',
      'onboarding.gestureTutorial': 'Gesture Controls',
      'onboarding.gestureTutorialSubtitle':
          'Control your stream with natural gestures',
      'onboarding.permissions': 'Permissions',
      'onboarding.permissionsSubtitle':
          'Grant necessary permissions to get started',
      'onboarding.skip': 'Skip',
      'onboarding.next': 'Next',
      'onboarding.getStarted': 'Get Started',

      // Gestures
      'gestures.peaceSign': 'Peace Sign',
      'gestures.peaceSignDesc': 'Start/Stop',
      'gestures.thumbsUp': 'Thumbs Up',
      'gestures.thumbsUpDesc': 'Take photo',
      'gestures.openPalm': 'Open Palm',
      'gestures.openPalmDesc': 'Pause stream',
      'gestures.armsCrossed': 'Arms Crossed',
      'gestures.armsCrossedDesc': 'Cut to black',
      'gestures.pointingIndex': 'Pointing Index',
      'gestures.pointingIndexDesc': 'Zoom highlight',
      'gestures.doubleThumbsUp': 'Double Thumbs Up',
      'gestures.doubleThumbsUpDesc': 'Reaction overlay',

      // Home
      'home.readyToStream': 'Ready to Stream?',
      'home.heroSubtitle':
          'Start your AI-powered live stream with gesture controls, smart framing, and real-time coaching.',
      'home.startCamera': 'Start Camera',
      'home.settings': 'Settings',
      'home.featured': 'Featured',
      'home.trending': 'Trending',
      'home.recentlyStarted': 'Recently Started',

      // Browse Lives
      'browse.title': 'Browse Lives',
      'browse.search': 'Search...',
      'browse.categories': 'Categories',
      'browse.all': 'All',
      'browse.gaming': 'Gaming',
      'browse.music': 'Music',
      'browse.talk': 'Talk',
      'browse.creative': 'Creative',
      'browse.sports': 'Sports',
      'browse.viewers': 'viewers',
      'browse.live': 'LIVE',
      'browse.noLives': 'No live streams right now',
      'browse.startFirst': 'Be the first to go live!',

      // Go Live
      'goLive.title': 'Go Live',
      'goLive.streamTitle': 'Stream Title',
      'goLive.streamTitleHint': 'What is your stream about?',
      'goLive.category': 'Category',
      'goLive.selectCategory': 'Select a category',
      'goLive.goLive': 'GO LIVE',
      'goLive.goingLive': 'You are live!',
      'goLive.endStream': 'End Stream',
      'goLive.shareLink': 'Share Link',
      'goLive.copyLink': 'Copy Link',

      // Live Viewer
      'viewer.chat': 'Chat',
      'viewer.sendMessage': 'Send a message...',
      'viewer.send': 'Send',
      'viewer.reactions': 'Reactions',
      'viewer.share': 'Share',
      'viewer.report': 'Report',
      'viewer.mute': 'Mute',
      'viewer.fullscreen': 'Fullscreen',
      'viewer.leave': 'Leave',

      // Profile
      'profile.title': 'My Profile',
      'profile.editProfile': 'Edit Profile',
      'profile.myStreams': 'My Streams',
      'profile.followers': 'Followers',
      'profile.following': 'Following',
      'profile.totalViews': 'Total Views',
      'profile.settings': 'Settings',
      'profile.darkMode': 'Dark Mode',
      'profile.notifications': 'Notifications',
      'profile.privacy': 'Privacy',
      'profile.help': 'Help',
      'profile.logout': 'Logout',
      'profile.version': 'Version',

      // Photo Capture
      'photo.capture': 'Capture',
      'photo.effects': 'Effects',
      'photo.filter': 'Filter',
      'photo.download': 'Download',
      'photo.saved': 'Photo saved!',
      'photo.saveError': 'Error saving photo',

      // Camera
      'camera.front': 'Front',
      'camera.back': 'Back',
      'camera.scenes': 'Scenes',
      'camera.standard': 'Standard',
      'camera.portrait': 'Portrait',
      'camera.wide': 'Wide',
      'camera.screen': 'Screen',

      // Settings
      'settings.title': 'Settings',
      'settings.appearance': 'Appearance',
      'settings.darkMode': 'Dark Mode',
      'settings.lightMode': 'Light Mode',
      'settings.language': 'Language',
      'settings.camera': 'Camera',
      'settings.backgrounds': 'Backgrounds',
      'settings.backgroundStyle': 'Background Style',
      'settings.streaming': 'Streaming',
      'settings.platform': 'Platform',
      'settings.streamKey': 'Stream Key',
      'settings.streamQuality': 'Quality',
      'settings.about': 'About',
      'settings.version': 'Version',

      // Coaching messages
      'coaching.photoSaved': 'Photo saved!',
      'coaching.recordingStarted': 'Recording started',
      'coaching.recordingSaved': 'Recording saved',
      'coaching.sceneSwitched': 'Scene switched',
      'coaching.failedToCapture': 'Failed to capture',
      'coaching.positionWarning': 'Move towards center',
      'coaching.goodFraming': 'Good framing!',

      // Common
      'common.save': 'Save',
      'common.cancel': 'Cancel',
      'common.done': 'Done',
      'common.loading': 'Loading...',
      'common.error': 'Error',
      'common.retry': 'Retry',
      'common.close': 'Close',
    },

    // Arabic translations
    'ar': {
      // App
      'app.name': 'StreamVision AI',
      'app.tagline': 'بث ذكي',
      'app.aiReady': 'الذكاء الاصطناعي جاهز',

      // Navigation
      'nav.home': 'الرئيسية',
      'nav.browse': 'استكشاف',
      'nav.goLive': 'بث مباشر',
      'nav.profile': 'الملف الشخصي',

      // Onboarding
      'onboarding.welcome': 'مرحباً بك في StreamVision AI',
      'onboarding.welcomeSubtitle':
          'تطبيق البث المدعوم بالذكاء الاصطناعي لمنشئي المحتوى',
      'onboarding.gestureTutorial': 'التحكم بالإيماءات',
      'onboarding.gestureTutorialSubtitle':
          'تحكم في البث الخاص بك بحركات طبيعية',
      'onboarding.permissions': 'الأذونات',
      'onboarding.permissionsSubtitle':
          'امنح الأذونات اللازمة للبدء',
      'onboarding.skip': 'تخطي',
      'onboarding.next': 'التالي',
      'onboarding.getStarted': 'ابدأ الآن',

      // Gestures
      'gestures.peaceSign': 'علامة السلام',
      'gestures.peaceSignDesc': 'بدء/إيقاف',
      'gestures.thumbsUp': 'إبهام للأعلى',
      'gestures.thumbsUpDesc': 'التقاط صورة',
      'gestures.openPalm': 'راحة اليد',
      'gestures.openPalmDesc': 'إيقاف مؤقت للبث',
      'gestures.armsCrossed': 'الذراعان متشابكتان',
      'gestures.armsCrossedDesc': 'قطع للأسود',
      'gestures.pointingIndex': 'السبابة',
      'gestures.pointingIndexDesc': 'تكبير مميز',
      'gestures.doubleThumbsUp': 'إبهامان للأعلى',
      'gestures.doubleThumbsUpDesc': 'طبقة تفاعلات',

      // Home
      'home.readyToStream': 'جاهز للبث؟',
      'home.heroSubtitle':
          'ابدأ البث المباشر المدعوم بالذكاء الاصطناعي مع التحكم بالإيماءات والتأطير الذكي والتدريب في الوقت الفعلي.',
      'home.startCamera': 'بدء الكاميرا',
      'home.settings': 'الإعدادات',
      'home.featured': 'مميز',
      'home.trending': 'الرائج',
      'home.recentlyStarted': 'بدأ مؤخراً',

      // Browse Lives
      'browse.title': 'استكشاف البث المباشر',
      'browse.search': 'بحث...',
      'browse.categories': 'الفئات',
      'browse.all': 'الكل',
      'browse.gaming': 'ألعاب',
      'browse.music': 'موسيقى',
      'browse.talk': 'محادثة',
      'browse.creative': 'إبداع',
      'browse.sports': 'رياضة',
      'browse.viewers': 'مشاهدين',
      'browse.live': 'مباشر',
      'browse.noLives': 'لا يوجد بث مباشر حالياً',
      'browse.startFirst': 'كن أول من يبث!',

      // Go Live
      'goLive.title': 'بدء بث مباشر',
      'goLive.streamTitle': 'عنوان البث',
      'goLive.streamTitleHint': 'عن ماذا يتناول بثك؟',
      'goLive.category': 'الفئة',
      'goLive.selectCategory': 'اختر فئة',
      'goLive.goLive': 'بدء البث',
      'goLive.goingLive': 'أنت تبث الآن!',
      'goLive.endStream': 'إنهاء البث',
      'goLive.shareLink': 'مشاركة الرابط',
      'goLive.copyLink': 'نسخ الرابط',

      // Live Viewer
      'viewer.chat': 'الدردشة',
      'viewer.sendMessage': 'أرسل رسالة...',
      'viewer.send': 'إرسال',
      'viewer.reactions': 'التفاعلات',
      'viewer.share': 'مشاركة',
      'viewer.report': 'إبلاغ',
      'viewer.mute': 'كتم',
      'viewer.fullscreen': 'ملء الشاشة',
      'viewer.leave': 'مغادرة',

      // Profile
      'profile.title': 'ملفي الشخصي',
      'profile.editProfile': 'تعديل الملف الشخصي',
      'profile.myStreams': 'بثوتي',
      'profile.followers': 'المتابعون',
      'profile.following': 'يتابع',
      'profile.totalViews': 'إجمالي المشاهدات',
      'profile.settings': 'الإعدادات',
      'profile.darkMode': 'الوضع الداكن',
      'profile.notifications': 'الإشعارات',
      'profile.privacy': 'الخصوصية',
      'profile.help': 'مساعدة',
      'profile.logout': 'تسجيل الخروج',
      'profile.version': 'الإصدار',

      // Photo Capture
      'photo.capture': 'التقاط',
      'photo.effects': 'التأثيرات',
      'photo.filter': 'الفلتر',
      'photo.download': 'تحميل',
      'photo.saved': 'تم حفظ الصورة!',
      'photo.saveError': 'خطأ في حفظ الصورة',

      // Camera
      'camera.front': 'أمامي',
      'camera.back': 'خلفي',
      'camera.scenes': 'المشاهد',
      'camera.standard': 'قياسي',
      'camera.portrait': 'طولي',
      'camera.wide': 'عريض',
      'camera.screen': 'شاشة',

      // Settings
      'settings.title': 'الإعدادات',
      'settings.appearance': 'المظهر',
      'settings.darkMode': 'الوضع الداكن',
      'settings.lightMode': 'الوضع الفاتح',
      'settings.language': 'اللغة',
      'settings.camera': 'الكاميرا',
      'settings.backgrounds': 'خلفيات',
      'settings.backgroundStyle': 'نوع الخلفية',
      'settings.streaming': 'البث',
      'settings.platform': 'المنصة',
      'settings.streamKey': 'مفتاح البث',
      'settings.streamQuality': 'الجودة',
      'settings.about': 'حول',
      'settings.version': 'الإصدار',

      // Coaching messages
      'coaching.photoSaved': 'تم حفظ الصورة!',
      'coaching.recordingStarted': 'بدأ التسجيل',
      'coaching.recordingSaved': 'تم حفظ التسجيل',
      'coaching.sceneSwitched': 'تم تبديل المشهد',
      'coaching.failedToCapture': 'فشل في الالتقاط',
      'coaching.positionWarning': 'تحرك نحو المنتصف',
      'coaching.goodFraming': 'تأطير جيد!',

      // Common
      'common.save': 'حفظ',
      'common.cancel': 'إلغاء',
      'common.done': 'تم',
      'common.loading': 'جارٍ التحميل...',
      'common.error': 'خطأ',
      'common.retry': 'إعادة المحاولة',
      'common.close': 'إغلاق',
    },
  };

  /// Get translation for a key
  static String get(String key, {String? language}) {
    final lang = language ?? 'en';
    return _translations[lang]?[key] ?? _translations['en']?[key] ?? key;
  }

  /// Get translation with provider
  static String of(BuildContext context, String key) {
    final store = Provider.of<dynamic>(context, listen: false);
    final lang = store.language as String? ?? 'en';
    return get(key, language: lang);
  }
}

/// Translation function helper
String t(String key, {String? language}) {
  return Translations.get(key, language: language);
}
