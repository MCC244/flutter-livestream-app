import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';
import 'app_localizations_fr.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en'),
    Locale('fr'),
  ];

  /// Nom de l'application
  ///
  /// In fr, this message translates to:
  /// **'StreamVision AI'**
  String get appName;

  /// No description provided for @appTagline.
  ///
  /// In fr, this message translates to:
  /// **'Diffusion Intelligente'**
  String get appTagline;

  /// No description provided for @appAiReady.
  ///
  /// In fr, this message translates to:
  /// **'IA Prête'**
  String get appAiReady;

  /// No description provided for @navHome.
  ///
  /// In fr, this message translates to:
  /// **'Accueil'**
  String get navHome;

  /// No description provided for @navBrowse.
  ///
  /// In fr, this message translates to:
  /// **'Explorer'**
  String get navBrowse;

  /// No description provided for @navGoLive.
  ///
  /// In fr, this message translates to:
  /// **'Go Live'**
  String get navGoLive;

  /// No description provided for @navProfile.
  ///
  /// In fr, this message translates to:
  /// **'Profil'**
  String get navProfile;

  /// No description provided for @navNotifications.
  ///
  /// In fr, this message translates to:
  /// **'Notifications'**
  String get navNotifications;

  /// No description provided for @login.
  ///
  /// In fr, this message translates to:
  /// **'Se connecter'**
  String get login;

  /// No description provided for @logout.
  ///
  /// In fr, this message translates to:
  /// **'Déconnexion'**
  String get logout;

  /// No description provided for @register.
  ///
  /// In fr, this message translates to:
  /// **'Créer un compte'**
  String get register;

  /// No description provided for @email.
  ///
  /// In fr, this message translates to:
  /// **'Email'**
  String get email;

  /// No description provided for @password.
  ///
  /// In fr, this message translates to:
  /// **'Mot de passe'**
  String get password;

  /// No description provided for @username.
  ///
  /// In fr, this message translates to:
  /// **'Nom d\'utilisateur'**
  String get username;

  /// No description provided for @displayName.
  ///
  /// In fr, this message translates to:
  /// **'Nom affiché'**
  String get displayName;

  /// No description provided for @forgotPassword.
  ///
  /// In fr, this message translates to:
  /// **'Mot de passe oublié ?'**
  String get forgotPassword;

  /// No description provided for @noAccount.
  ///
  /// In fr, this message translates to:
  /// **'Pas encore de compte ?'**
  String get noAccount;

  /// No description provided for @alreadyAccount.
  ///
  /// In fr, this message translates to:
  /// **'Déjà un compte ?'**
  String get alreadyAccount;

  /// No description provided for @authErrorUserNotFound.
  ///
  /// In fr, this message translates to:
  /// **'Aucun compte avec cet email.'**
  String get authErrorUserNotFound;

  /// No description provided for @authErrorWrongPassword.
  ///
  /// In fr, this message translates to:
  /// **'Mot de passe incorrect.'**
  String get authErrorWrongPassword;

  /// No description provided for @authErrorEmailUsed.
  ///
  /// In fr, this message translates to:
  /// **'Cet email est déjà utilisé.'**
  String get authErrorEmailUsed;

  /// No description provided for @authErrorUsernameUsed.
  ///
  /// In fr, this message translates to:
  /// **'Ce nom d\'utilisateur est pris.'**
  String get authErrorUsernameUsed;

  /// No description provided for @authErrorWeakPassword.
  ///
  /// In fr, this message translates to:
  /// **'Mot de passe trop faible (min. 6 caractères).'**
  String get authErrorWeakPassword;

  /// No description provided for @authErrorInvalidEmail.
  ///
  /// In fr, this message translates to:
  /// **'Adresse email invalide.'**
  String get authErrorInvalidEmail;

  /// No description provided for @authErrorNetwork.
  ///
  /// In fr, this message translates to:
  /// **'Erreur réseau. Vérifiez votre connexion.'**
  String get authErrorNetwork;

  /// No description provided for @authErrorGeneric.
  ///
  /// In fr, this message translates to:
  /// **'Une erreur s\'est produite. Réessayez.'**
  String get authErrorGeneric;

  /// No description provided for @onboardingWelcome.
  ///
  /// In fr, this message translates to:
  /// **'Bienvenue sur StreamVision AI'**
  String get onboardingWelcome;

  /// No description provided for @onboardingWelcomeSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'L\'application de streaming propulsée par l\'IA pour les créateurs de contenu.'**
  String get onboardingWelcomeSubtitle;

  /// No description provided for @onboardingGestureTutorial.
  ///
  /// In fr, this message translates to:
  /// **'Contrôles Gestuels'**
  String get onboardingGestureTutorial;

  /// No description provided for @onboardingGestureTutorialSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Contrôlez votre stream avec des gestes naturels.'**
  String get onboardingGestureTutorialSubtitle;

  /// No description provided for @onboardingPermissions.
  ///
  /// In fr, this message translates to:
  /// **'Permissions'**
  String get onboardingPermissions;

  /// No description provided for @onboardingPermissionsSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Accordez les permissions nécessaires pour commencer.'**
  String get onboardingPermissionsSubtitle;

  /// No description provided for @onboardingSkip.
  ///
  /// In fr, this message translates to:
  /// **'Passer'**
  String get onboardingSkip;

  /// No description provided for @onboardingNext.
  ///
  /// In fr, this message translates to:
  /// **'Suivant'**
  String get onboardingNext;

  /// No description provided for @onboardingGetStarted.
  ///
  /// In fr, this message translates to:
  /// **'Commencer'**
  String get onboardingGetStarted;

  /// No description provided for @gesturesPeaceSign.
  ///
  /// In fr, this message translates to:
  /// **'V de la Paix'**
  String get gesturesPeaceSign;

  /// No description provided for @gesturesPeaceSignDesc.
  ///
  /// In fr, this message translates to:
  /// **'Démarrer/Arrêter'**
  String get gesturesPeaceSignDesc;

  /// No description provided for @gesturesThumbsUp.
  ///
  /// In fr, this message translates to:
  /// **'Pouce levé'**
  String get gesturesThumbsUp;

  /// No description provided for @gesturesThumbsUpDesc.
  ///
  /// In fr, this message translates to:
  /// **'Prendre une photo'**
  String get gesturesThumbsUpDesc;

  /// No description provided for @gesturesOpenPalm.
  ///
  /// In fr, this message translates to:
  /// **'Paume ouverte'**
  String get gesturesOpenPalm;

  /// No description provided for @gesturesOpenPalmDesc.
  ///
  /// In fr, this message translates to:
  /// **'Pause stream'**
  String get gesturesOpenPalmDesc;

  /// No description provided for @gesturesArmsCrossed.
  ///
  /// In fr, this message translates to:
  /// **'Bras croisés'**
  String get gesturesArmsCrossed;

  /// No description provided for @gesturesArmsCrossedDesc.
  ///
  /// In fr, this message translates to:
  /// **'Couper au noir'**
  String get gesturesArmsCrossedDesc;

  /// No description provided for @gesturesPointingIndex.
  ///
  /// In fr, this message translates to:
  /// **'Index pointé'**
  String get gesturesPointingIndex;

  /// No description provided for @gesturesPointingIndexDesc.
  ///
  /// In fr, this message translates to:
  /// **'Zoom highlight'**
  String get gesturesPointingIndexDesc;

  /// No description provided for @gesturesDoubleThumbsUp.
  ///
  /// In fr, this message translates to:
  /// **'Double pouce'**
  String get gesturesDoubleThumbsUp;

  /// No description provided for @gesturesDoubleThumbsUpDesc.
  ///
  /// In fr, this message translates to:
  /// **'Réaction overlay'**
  String get gesturesDoubleThumbsUpDesc;

  /// No description provided for @permissionsCamera.
  ///
  /// In fr, this message translates to:
  /// **'Caméra'**
  String get permissionsCamera;

  /// No description provided for @permissionsCameraDesc.
  ///
  /// In fr, this message translates to:
  /// **'Nécessaire pour la détection de gestes et le streaming.'**
  String get permissionsCameraDesc;

  /// No description provided for @permissionsMicrophone.
  ///
  /// In fr, this message translates to:
  /// **'Microphone'**
  String get permissionsMicrophone;

  /// No description provided for @permissionsMicrophoneDesc.
  ///
  /// In fr, this message translates to:
  /// **'Nécessaire pour l\'audio pendant le streaming.'**
  String get permissionsMicrophoneDesc;

  /// No description provided for @permissionsStorage.
  ///
  /// In fr, this message translates to:
  /// **'Stockage'**
  String get permissionsStorage;

  /// No description provided for @permissionsStorageDesc.
  ///
  /// In fr, this message translates to:
  /// **'Nécessaire pour sauvegarder vos enregistrements.'**
  String get permissionsStorageDesc;

  /// No description provided for @homeReadyToStream.
  ///
  /// In fr, this message translates to:
  /// **'Prêt à diffuser ?'**
  String get homeReadyToStream;

  /// No description provided for @homeHeroSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Démarrez votre live avec contrôles gestuels, cadrage intelligent et coaching en temps réel.'**
  String get homeHeroSubtitle;

  /// No description provided for @homeStartCamera.
  ///
  /// In fr, this message translates to:
  /// **'Démarrer la Caméra'**
  String get homeStartCamera;

  /// No description provided for @homeSettings.
  ///
  /// In fr, this message translates to:
  /// **'Paramètres'**
  String get homeSettings;

  /// No description provided for @homeFeatured.
  ///
  /// In fr, this message translates to:
  /// **'En vedette'**
  String get homeFeatured;

  /// No description provided for @homeTrending.
  ///
  /// In fr, this message translates to:
  /// **'Tendances'**
  String get homeTrending;

  /// No description provided for @homeRecentlyStarted.
  ///
  /// In fr, this message translates to:
  /// **'Commencés récemment'**
  String get homeRecentlyStarted;

  /// No description provided for @browseTitle.
  ///
  /// In fr, this message translates to:
  /// **'Explorer les Lives'**
  String get browseTitle;

  /// No description provided for @browseSearch.
  ///
  /// In fr, this message translates to:
  /// **'Rechercher...'**
  String get browseSearch;

  /// No description provided for @browseCategories.
  ///
  /// In fr, this message translates to:
  /// **'Catégories'**
  String get browseCategories;

  /// No description provided for @browseAll.
  ///
  /// In fr, this message translates to:
  /// **'Tous'**
  String get browseAll;

  /// No description provided for @browseGaming.
  ///
  /// In fr, this message translates to:
  /// **'Jeux'**
  String get browseGaming;

  /// No description provided for @browseMusic.
  ///
  /// In fr, this message translates to:
  /// **'Musique'**
  String get browseMusic;

  /// No description provided for @browseTalk.
  ///
  /// In fr, this message translates to:
  /// **'Discussion'**
  String get browseTalk;

  /// No description provided for @browseCreative.
  ///
  /// In fr, this message translates to:
  /// **'Création'**
  String get browseCreative;

  /// No description provided for @browseSports.
  ///
  /// In fr, this message translates to:
  /// **'Sports'**
  String get browseSports;

  /// No description provided for @browseViewers.
  ///
  /// In fr, this message translates to:
  /// **'spectateurs'**
  String get browseViewers;

  /// No description provided for @browseLive.
  ///
  /// In fr, this message translates to:
  /// **'EN DIRECT'**
  String get browseLive;

  /// No description provided for @browseNoLives.
  ///
  /// In fr, this message translates to:
  /// **'Aucun live pour le moment'**
  String get browseNoLives;

  /// No description provided for @browseStartFirst.
  ///
  /// In fr, this message translates to:
  /// **'Soyez le premier à diffuser !'**
  String get browseStartFirst;

  /// No description provided for @goLiveTitle.
  ///
  /// In fr, this message translates to:
  /// **'Commencer un Live'**
  String get goLiveTitle;

  /// No description provided for @goLiveStreamTitle.
  ///
  /// In fr, this message translates to:
  /// **'Titre du stream'**
  String get goLiveStreamTitle;

  /// No description provided for @goLiveStreamTitleHint.
  ///
  /// In fr, this message translates to:
  /// **'Quel est le sujet de votre stream ?'**
  String get goLiveStreamTitleHint;

  /// No description provided for @goLiveCategory.
  ///
  /// In fr, this message translates to:
  /// **'Catégorie'**
  String get goLiveCategory;

  /// No description provided for @goLiveSelectCategory.
  ///
  /// In fr, this message translates to:
  /// **'Sélectionnez une catégorie'**
  String get goLiveSelectCategory;

  /// No description provided for @goLiveButton.
  ///
  /// In fr, this message translates to:
  /// **'COMMENCER LE LIVE'**
  String get goLiveButton;

  /// No description provided for @goLiveGoingLive.
  ///
  /// In fr, this message translates to:
  /// **'Vous êtes en direct !'**
  String get goLiveGoingLive;

  /// No description provided for @goLiveEndStream.
  ///
  /// In fr, this message translates to:
  /// **'Terminer le stream'**
  String get goLiveEndStream;

  /// No description provided for @goLiveShareLink.
  ///
  /// In fr, this message translates to:
  /// **'Partager le lien'**
  String get goLiveShareLink;

  /// No description provided for @goLiveCopyLink.
  ///
  /// In fr, this message translates to:
  /// **'Copier le lien'**
  String get goLiveCopyLink;

  /// No description provided for @viewerChat.
  ///
  /// In fr, this message translates to:
  /// **'Chat'**
  String get viewerChat;

  /// No description provided for @viewerSendMessage.
  ///
  /// In fr, this message translates to:
  /// **'Envoyer un message...'**
  String get viewerSendMessage;

  /// No description provided for @viewerSend.
  ///
  /// In fr, this message translates to:
  /// **'Envoyer'**
  String get viewerSend;

  /// No description provided for @viewerReactions.
  ///
  /// In fr, this message translates to:
  /// **'Réactions'**
  String get viewerReactions;

  /// No description provided for @viewerShare.
  ///
  /// In fr, this message translates to:
  /// **'Partager'**
  String get viewerShare;

  /// No description provided for @viewerReport.
  ///
  /// In fr, this message translates to:
  /// **'Signaler'**
  String get viewerReport;

  /// No description provided for @viewerMute.
  ///
  /// In fr, this message translates to:
  /// **'Muet'**
  String get viewerMute;

  /// No description provided for @viewerFullscreen.
  ///
  /// In fr, this message translates to:
  /// **'Plein écran'**
  String get viewerFullscreen;

  /// No description provided for @viewerLeave.
  ///
  /// In fr, this message translates to:
  /// **'Quitter'**
  String get viewerLeave;

  /// No description provided for @profileTitle.
  ///
  /// In fr, this message translates to:
  /// **'Mon Profil'**
  String get profileTitle;

  /// No description provided for @profileCreateProfile.
  ///
  /// In fr, this message translates to:
  /// **'Créez votre profil'**
  String get profileCreateProfile;

  /// No description provided for @profileLoginPrompt.
  ///
  /// In fr, this message translates to:
  /// **'Connectez-vous pour accéder à votre profil, vos photos et vos lives.'**
  String get profileLoginPrompt;

  /// No description provided for @profileEditProfile.
  ///
  /// In fr, this message translates to:
  /// **'Modifier le profil'**
  String get profileEditProfile;

  /// No description provided for @profileMyStreams.
  ///
  /// In fr, this message translates to:
  /// **'Mes Streams'**
  String get profileMyStreams;

  /// No description provided for @profileFollowers.
  ///
  /// In fr, this message translates to:
  /// **'Abonnés'**
  String get profileFollowers;

  /// No description provided for @profileFollowing.
  ///
  /// In fr, this message translates to:
  /// **'Abonnements'**
  String get profileFollowing;

  /// No description provided for @profileTotalViews.
  ///
  /// In fr, this message translates to:
  /// **'Vues totales'**
  String get profileTotalViews;

  /// No description provided for @profileLives.
  ///
  /// In fr, this message translates to:
  /// **'Lives'**
  String get profileLives;

  /// No description provided for @profileVerified.
  ///
  /// In fr, this message translates to:
  /// **'Vérifié'**
  String get profileVerified;

  /// No description provided for @profileBioHint.
  ///
  /// In fr, this message translates to:
  /// **'Appuyez pour ajouter une bio...'**
  String get profileBioHint;

  /// No description provided for @profileBioPlaceholder.
  ///
  /// In fr, this message translates to:
  /// **'Décrivez-vous...'**
  String get profileBioPlaceholder;

  /// No description provided for @photoCapture.
  ///
  /// In fr, this message translates to:
  /// **'Capturer'**
  String get photoCapture;

  /// No description provided for @photoEffects.
  ///
  /// In fr, this message translates to:
  /// **'Effets'**
  String get photoEffects;

  /// No description provided for @photoFilter.
  ///
  /// In fr, this message translates to:
  /// **'Filtre'**
  String get photoFilter;

  /// No description provided for @photoDownload.
  ///
  /// In fr, this message translates to:
  /// **'Télécharger'**
  String get photoDownload;

  /// No description provided for @photoSaved.
  ///
  /// In fr, this message translates to:
  /// **'Photo sauvegardée !'**
  String get photoSaved;

  /// No description provided for @photoSaveError.
  ///
  /// In fr, this message translates to:
  /// **'Erreur lors de la sauvegarde'**
  String get photoSaveError;

  /// No description provided for @photoPublished.
  ///
  /// In fr, this message translates to:
  /// **'Photo publiée avec succès !'**
  String get photoPublished;

  /// No description provided for @photoPublishError.
  ///
  /// In fr, this message translates to:
  /// **'Erreur lors de la publication : '**
  String get photoPublishError;

  /// No description provided for @avatarUpdated.
  ///
  /// In fr, this message translates to:
  /// **'Photo de profil mise à jour !'**
  String get avatarUpdated;

  /// No description provided for @noPhotos.
  ///
  /// In fr, this message translates to:
  /// **'Aucune photo'**
  String get noPhotos;

  /// No description provided for @publishFirst.
  ///
  /// In fr, this message translates to:
  /// **'Publiez votre première photo !'**
  String get publishFirst;

  /// No description provided for @publishPhoto.
  ///
  /// In fr, this message translates to:
  /// **'Publier une photo'**
  String get publishPhoto;

  /// No description provided for @publishing.
  ///
  /// In fr, this message translates to:
  /// **'Publication...'**
  String get publishing;

  /// No description provided for @publish.
  ///
  /// In fr, this message translates to:
  /// **'Publier'**
  String get publish;

  /// No description provided for @publishingInProgress.
  ///
  /// In fr, this message translates to:
  /// **'Publication en cours...'**
  String get publishingInProgress;

  /// No description provided for @deletePhoto.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer la photo ?'**
  String get deletePhoto;

  /// No description provided for @deleteIrreversible.
  ///
  /// In fr, this message translates to:
  /// **'Cette action est irréversible.'**
  String get deleteIrreversible;

  /// No description provided for @cameraFront.
  ///
  /// In fr, this message translates to:
  /// **'Avant'**
  String get cameraFront;

  /// No description provided for @cameraBack.
  ///
  /// In fr, this message translates to:
  /// **'Arrière'**
  String get cameraBack;

  /// No description provided for @cameraScenes.
  ///
  /// In fr, this message translates to:
  /// **'Scènes'**
  String get cameraScenes;

  /// No description provided for @cameraStandard.
  ///
  /// In fr, this message translates to:
  /// **'Standard'**
  String get cameraStandard;

  /// No description provided for @cameraPortrait.
  ///
  /// In fr, this message translates to:
  /// **'Portrait'**
  String get cameraPortrait;

  /// No description provided for @cameraWide.
  ///
  /// In fr, this message translates to:
  /// **'Large'**
  String get cameraWide;

  /// No description provided for @cameraScreen.
  ///
  /// In fr, this message translates to:
  /// **'Écran'**
  String get cameraScreen;

  /// No description provided for @statsTitle.
  ///
  /// In fr, this message translates to:
  /// **'Stats'**
  String get statsTitle;

  /// No description provided for @statsTotalLives.
  ///
  /// In fr, this message translates to:
  /// **'Total de lives'**
  String get statsTotalLives;

  /// No description provided for @statsTotalFollowers.
  ///
  /// In fr, this message translates to:
  /// **'Abonnés'**
  String get statsTotalFollowers;

  /// No description provided for @statsPhotosPublished.
  ///
  /// In fr, this message translates to:
  /// **'Photos publiées'**
  String get statsPhotosPublished;

  /// No description provided for @statsMemberSince.
  ///
  /// In fr, this message translates to:
  /// **'Membre depuis'**
  String get statsMemberSince;

  /// No description provided for @settingsTitle.
  ///
  /// In fr, this message translates to:
  /// **'Paramètres'**
  String get settingsTitle;

  /// No description provided for @settingsAppearance.
  ///
  /// In fr, this message translates to:
  /// **'Apparence'**
  String get settingsAppearance;

  /// No description provided for @settingsDarkMode.
  ///
  /// In fr, this message translates to:
  /// **'Mode Sombre'**
  String get settingsDarkMode;

  /// No description provided for @settingsLightMode.
  ///
  /// In fr, this message translates to:
  /// **'Mode Clair'**
  String get settingsLightMode;

  /// No description provided for @settingsLanguage.
  ///
  /// In fr, this message translates to:
  /// **'Langue'**
  String get settingsLanguage;

  /// No description provided for @settingsCamera.
  ///
  /// In fr, this message translates to:
  /// **'Caméra'**
  String get settingsCamera;

  /// No description provided for @settingsBackgrounds.
  ///
  /// In fr, this message translates to:
  /// **'Arrière-plans'**
  String get settingsBackgrounds;

  /// No description provided for @settingsBackgroundStyle.
  ///
  /// In fr, this message translates to:
  /// **'Style d\'arrière-plan'**
  String get settingsBackgroundStyle;

  /// No description provided for @settingsStreaming.
  ///
  /// In fr, this message translates to:
  /// **'Diffusion'**
  String get settingsStreaming;

  /// No description provided for @settingsPlatform.
  ///
  /// In fr, this message translates to:
  /// **'Plateforme'**
  String get settingsPlatform;

  /// No description provided for @settingsStreamKey.
  ///
  /// In fr, this message translates to:
  /// **'Clé de stream'**
  String get settingsStreamKey;

  /// No description provided for @settingsStreamQuality.
  ///
  /// In fr, this message translates to:
  /// **'Qualité'**
  String get settingsStreamQuality;

  /// No description provided for @settingsAbout.
  ///
  /// In fr, this message translates to:
  /// **'À propos'**
  String get settingsAbout;

  /// No description provided for @settingsVersion.
  ///
  /// In fr, this message translates to:
  /// **'Version'**
  String get settingsVersion;

  /// No description provided for @settingsNotifications.
  ///
  /// In fr, this message translates to:
  /// **'Notifications'**
  String get settingsNotifications;

  /// No description provided for @settingsPrivacy.
  ///
  /// In fr, this message translates to:
  /// **'Confidentialité'**
  String get settingsPrivacy;

  /// No description provided for @settingsHelp.
  ///
  /// In fr, this message translates to:
  /// **'Aide'**
  String get settingsHelp;

  /// No description provided for @coachingPhotoSaved.
  ///
  /// In fr, this message translates to:
  /// **'Photo sauvegardée !'**
  String get coachingPhotoSaved;

  /// No description provided for @coachingRecordingStarted.
  ///
  /// In fr, this message translates to:
  /// **'Enregistrement démarré'**
  String get coachingRecordingStarted;

  /// No description provided for @coachingRecordingSaved.
  ///
  /// In fr, this message translates to:
  /// **'Enregistrement sauvegardé'**
  String get coachingRecordingSaved;

  /// No description provided for @coachingSceneSwitched.
  ///
  /// In fr, this message translates to:
  /// **'Mode changé'**
  String get coachingSceneSwitched;

  /// No description provided for @coachingFailedToCapture.
  ///
  /// In fr, this message translates to:
  /// **'Échec de capture'**
  String get coachingFailedToCapture;

  /// No description provided for @coachingPositionWarning.
  ///
  /// In fr, this message translates to:
  /// **'Déplacez-vous vers le centre'**
  String get coachingPositionWarning;

  /// No description provided for @coachingGoodFraming.
  ///
  /// In fr, this message translates to:
  /// **'Bon cadrage !'**
  String get coachingGoodFraming;

  /// No description provided for @save.
  ///
  /// In fr, this message translates to:
  /// **'Enregistrer'**
  String get save;

  /// No description provided for @cancel.
  ///
  /// In fr, this message translates to:
  /// **'Annuler'**
  String get cancel;

  /// No description provided for @delete.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer'**
  String get delete;

  /// No description provided for @confirm.
  ///
  /// In fr, this message translates to:
  /// **'Confirmer'**
  String get confirm;

  /// No description provided for @edit.
  ///
  /// In fr, this message translates to:
  /// **'Modifier'**
  String get edit;

  /// No description provided for @share.
  ///
  /// In fr, this message translates to:
  /// **'Partager'**
  String get share;

  /// No description provided for @report.
  ///
  /// In fr, this message translates to:
  /// **'Signaler'**
  String get report;

  /// No description provided for @block.
  ///
  /// In fr, this message translates to:
  /// **'Bloquer'**
  String get block;

  /// No description provided for @follow.
  ///
  /// In fr, this message translates to:
  /// **'Suivre'**
  String get follow;

  /// No description provided for @unfollow.
  ///
  /// In fr, this message translates to:
  /// **'Ne plus suivre'**
  String get unfollow;

  /// No description provided for @done.
  ///
  /// In fr, this message translates to:
  /// **'Terminé'**
  String get done;

  /// No description provided for @loading.
  ///
  /// In fr, this message translates to:
  /// **'Chargement...'**
  String get loading;

  /// No description provided for @error.
  ///
  /// In fr, this message translates to:
  /// **'Erreur'**
  String get error;

  /// No description provided for @retry.
  ///
  /// In fr, this message translates to:
  /// **'Réessayer'**
  String get retry;

  /// No description provided for @close.
  ///
  /// In fr, this message translates to:
  /// **'Fermer'**
  String get close;

  /// No description provided for @success.
  ///
  /// In fr, this message translates to:
  /// **'Succès'**
  String get success;

  /// No description provided for @ok.
  ///
  /// In fr, this message translates to:
  /// **'OK'**
  String get ok;

  /// No description provided for @networkError.
  ///
  /// In fr, this message translates to:
  /// **'Erreur réseau. Vérifiez votre connexion.'**
  String get networkError;

  /// No description provided for @unknownError.
  ///
  /// In fr, this message translates to:
  /// **'Une erreur est survenue.'**
  String get unknownError;

  /// No description provided for @permissionDenied.
  ///
  /// In fr, this message translates to:
  /// **'Permission refusée.'**
  String get permissionDenied;

  /// No description provided for @loginPromptSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Connectez-vous à votre compte'**
  String get loginPromptSubtitle;

  /// No description provided for @forgotPasswordTitle.
  ///
  /// In fr, this message translates to:
  /// **'Réinitialiser le mot de passe'**
  String get forgotPasswordTitle;

  /// No description provided for @resetPasswordSent.
  ///
  /// In fr, this message translates to:
  /// **'Email de réinitialisation envoyé !'**
  String get resetPasswordSent;

  /// No description provided for @send.
  ///
  /// In fr, this message translates to:
  /// **'Envoyer'**
  String get send;

  /// No description provided for @registerSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Rejoignez la communauté StreamVision'**
  String get registerSubtitle;

  /// No description provided for @registerButton.
  ///
  /// In fr, this message translates to:
  /// **'Créer mon compte'**
  String get registerButton;

  /// No description provided for @confirmPassword.
  ///
  /// In fr, this message translates to:
  /// **'Confirmer le mot de passe'**
  String get confirmPassword;

  /// No description provided for @displayNameHint.
  ///
  /// In fr, this message translates to:
  /// **'Votre nom visible'**
  String get displayNameHint;

  /// No description provided for @usernameHint.
  ///
  /// In fr, this message translates to:
  /// **'votre_pseudo'**
  String get usernameHint;

  /// No description provided for @validationRequired.
  ///
  /// In fr, this message translates to:
  /// **'Requis'**
  String get validationRequired;

  /// No description provided for @validationInvalidEmail.
  ///
  /// In fr, this message translates to:
  /// **'Email invalide'**
  String get validationInvalidEmail;

  /// No description provided for @validationMinChars.
  ///
  /// In fr, this message translates to:
  /// **'Minimum {count} caractères'**
  String validationMinChars(int count);

  /// No description provided for @validationUsernameChars.
  ///
  /// In fr, this message translates to:
  /// **'Lettres, chiffres et _ uniquement'**
  String get validationUsernameChars;

  /// No description provided for @validationPasswordMismatch.
  ///
  /// In fr, this message translates to:
  /// **'Les mots de passe ne correspondent pas'**
  String get validationPasswordMismatch;

  /// No description provided for @homeGreeting.
  ///
  /// In fr, this message translates to:
  /// **'Bonjour, {name} 👋'**
  String homeGreeting(String name);

  /// No description provided for @seeAll.
  ///
  /// In fr, this message translates to:
  /// **'Voir tout'**
  String get seeAll;

  /// No description provided for @goLiveValidation.
  ///
  /// In fr, this message translates to:
  /// **'Remplissez le titre et la catégorie'**
  String get goLiveValidation;

  /// No description provided for @goLiveEndConfirmTitle.
  ///
  /// In fr, this message translates to:
  /// **'Terminer le live ?'**
  String get goLiveEndConfirmTitle;

  /// No description provided for @goLiveEndConfirmBody.
  ///
  /// In fr, this message translates to:
  /// **'Votre diffusion sera arrêtée et vos spectateurs seront déconnectés.'**
  String get goLiveEndConfirmBody;

  /// No description provided for @goLiveSetupSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Configurez votre diffusion'**
  String get goLiveSetupSubtitle;

  /// No description provided for @goLiveCameraPreview.
  ///
  /// In fr, this message translates to:
  /// **'Aperçu de la caméra'**
  String get goLiveCameraPreview;

  /// No description provided for @goLiveCameraHint.
  ///
  /// In fr, this message translates to:
  /// **'La caméra sera activée au démarrage'**
  String get goLiveCameraHint;

  /// No description provided for @goLiveStreamTitleLabel.
  ///
  /// In fr, this message translates to:
  /// **'Titre du live *'**
  String get goLiveStreamTitleLabel;

  /// No description provided for @goLiveLoginRequired.
  ///
  /// In fr, this message translates to:
  /// **'⚠️ Connexion requise pour diffuser'**
  String get goLiveLoginRequired;

  /// No description provided for @goLiveWaitingMessages.
  ///
  /// In fr, this message translates to:
  /// **'En attente de messages...'**
  String get goLiveWaitingMessages;

  /// No description provided for @goLiveChatHint.
  ///
  /// In fr, this message translates to:
  /// **'Parler à votre audience...'**
  String get goLiveChatHint;

  /// No description provided for @viewerChatEmpty.
  ///
  /// In fr, this message translates to:
  /// **'Soyez le premier à écrire !'**
  String get viewerChatEmpty;

  /// No description provided for @viewerChatLoginRequired.
  ///
  /// In fr, this message translates to:
  /// **'Connectez-vous pour chatter'**
  String get viewerChatLoginRequired;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en', 'fr'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
    case 'fr':
      return AppLocalizationsFr();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
