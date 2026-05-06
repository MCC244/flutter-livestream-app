// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get appName => 'StreamVision AI';

  @override
  String get appTagline => 'Diffusion Intelligente';

  @override
  String get appAiReady => 'IA Prête';

  @override
  String get navHome => 'Accueil';

  @override
  String get navBrowse => 'Explorer';

  @override
  String get navGoLive => 'Go Live';

  @override
  String get navProfile => 'Profil';

  @override
  String get navNotifications => 'Notifications';

  @override
  String get login => 'Se connecter';

  @override
  String get logout => 'Déconnexion';

  @override
  String get register => 'Créer un compte';

  @override
  String get email => 'Email';

  @override
  String get password => 'Mot de passe';

  @override
  String get username => 'Nom d\'utilisateur';

  @override
  String get displayName => 'Nom affiché';

  @override
  String get forgotPassword => 'Mot de passe oublié ?';

  @override
  String get noAccount => 'Pas encore de compte ?';

  @override
  String get alreadyAccount => 'Déjà un compte ?';

  @override
  String get authErrorUserNotFound => 'Aucun compte avec cet email.';

  @override
  String get authErrorWrongPassword => 'Mot de passe incorrect.';

  @override
  String get authErrorEmailUsed => 'Cet email est déjà utilisé.';

  @override
  String get authErrorUsernameUsed => 'Ce nom d\'utilisateur est pris.';

  @override
  String get authErrorWeakPassword =>
      'Mot de passe trop faible (min. 6 caractères).';

  @override
  String get authErrorInvalidEmail => 'Adresse email invalide.';

  @override
  String get authErrorNetwork => 'Erreur réseau. Vérifiez votre connexion.';

  @override
  String get authErrorGeneric => 'Une erreur s\'est produite. Réessayez.';

  @override
  String get onboardingWelcome => 'Bienvenue sur StreamVision AI';

  @override
  String get onboardingWelcomeSubtitle =>
      'L\'application de streaming propulsée par l\'IA pour les créateurs de contenu.';

  @override
  String get onboardingGestureTutorial => 'Contrôles Gestuels';

  @override
  String get onboardingGestureTutorialSubtitle =>
      'Contrôlez votre stream avec des gestes naturels.';

  @override
  String get onboardingPermissions => 'Permissions';

  @override
  String get onboardingPermissionsSubtitle =>
      'Accordez les permissions nécessaires pour commencer.';

  @override
  String get onboardingSkip => 'Passer';

  @override
  String get onboardingNext => 'Suivant';

  @override
  String get onboardingGetStarted => 'Commencer';

  @override
  String get gesturesPeaceSign => 'V de la Paix';

  @override
  String get gesturesPeaceSignDesc => 'Démarrer/Arrêter';

  @override
  String get gesturesThumbsUp => 'Pouce levé';

  @override
  String get gesturesThumbsUpDesc => 'Prendre une photo';

  @override
  String get gesturesOpenPalm => 'Paume ouverte';

  @override
  String get gesturesOpenPalmDesc => 'Pause stream';

  @override
  String get gesturesArmsCrossed => 'Bras croisés';

  @override
  String get gesturesArmsCrossedDesc => 'Couper au noir';

  @override
  String get gesturesPointingIndex => 'Index pointé';

  @override
  String get gesturesPointingIndexDesc => 'Zoom highlight';

  @override
  String get gesturesDoubleThumbsUp => 'Double pouce';

  @override
  String get gesturesDoubleThumbsUpDesc => 'Réaction overlay';

  @override
  String get permissionsCamera => 'Caméra';

  @override
  String get permissionsCameraDesc =>
      'Nécessaire pour la détection de gestes et le streaming.';

  @override
  String get permissionsMicrophone => 'Microphone';

  @override
  String get permissionsMicrophoneDesc =>
      'Nécessaire pour l\'audio pendant le streaming.';

  @override
  String get permissionsStorage => 'Stockage';

  @override
  String get permissionsStorageDesc =>
      'Nécessaire pour sauvegarder vos enregistrements.';

  @override
  String get homeReadyToStream => 'Prêt à diffuser ?';

  @override
  String get homeHeroSubtitle =>
      'Démarrez votre live avec contrôles gestuels, cadrage intelligent et coaching en temps réel.';

  @override
  String get homeStartCamera => 'Démarrer la Caméra';

  @override
  String get homeSettings => 'Paramètres';

  @override
  String get homeFeatured => 'En vedette';

  @override
  String get homeTrending => 'Tendances';

  @override
  String get homeRecentlyStarted => 'Commencés récemment';

  @override
  String get browseTitle => 'Explorer les Lives';

  @override
  String get browseSearch => 'Rechercher...';

  @override
  String get browseCategories => 'Catégories';

  @override
  String get browseAll => 'Tous';

  @override
  String get browseGaming => 'Jeux';

  @override
  String get browseMusic => 'Musique';

  @override
  String get browseTalk => 'Discussion';

  @override
  String get browseCreative => 'Création';

  @override
  String get browseSports => 'Sports';

  @override
  String get browseViewers => 'spectateurs';

  @override
  String get browseLive => 'EN DIRECT';

  @override
  String get browseNoLives => 'Aucun live pour le moment';

  @override
  String get browseStartFirst => 'Soyez le premier à diffuser !';

  @override
  String get goLiveTitle => 'Commencer un Live';

  @override
  String get goLiveStreamTitle => 'Titre du stream';

  @override
  String get goLiveStreamTitleHint => 'Quel est le sujet de votre stream ?';

  @override
  String get goLiveCategory => 'Catégorie';

  @override
  String get goLiveSelectCategory => 'Sélectionnez une catégorie';

  @override
  String get goLiveButton => 'COMMENCER LE LIVE';

  @override
  String get goLiveGoingLive => 'Vous êtes en direct !';

  @override
  String get goLiveEndStream => 'Terminer le stream';

  @override
  String get goLiveShareLink => 'Partager le lien';

  @override
  String get goLiveCopyLink => 'Copier le lien';

  @override
  String get viewerChat => 'Chat';

  @override
  String get viewerSendMessage => 'Envoyer un message...';

  @override
  String get viewerSend => 'Envoyer';

  @override
  String get viewerReactions => 'Réactions';

  @override
  String get viewerShare => 'Partager';

  @override
  String get viewerReport => 'Signaler';

  @override
  String get viewerMute => 'Muet';

  @override
  String get viewerFullscreen => 'Plein écran';

  @override
  String get viewerLeave => 'Quitter';

  @override
  String get profileTitle => 'Mon Profil';

  @override
  String get profileCreateProfile => 'Créez votre profil';

  @override
  String get profileLoginPrompt =>
      'Connectez-vous pour accéder à votre profil, vos photos et vos lives.';

  @override
  String get profileEditProfile => 'Modifier le profil';

  @override
  String get profileMyStreams => 'Mes Streams';

  @override
  String get profileFollowers => 'Abonnés';

  @override
  String get profileFollowing => 'Abonnements';

  @override
  String get profileTotalViews => 'Vues totales';

  @override
  String get profileLives => 'Lives';

  @override
  String get profileVerified => 'Vérifié';

  @override
  String get profileBioHint => 'Appuyez pour ajouter une bio...';

  @override
  String get profileBioPlaceholder => 'Décrivez-vous...';

  @override
  String get photoCapture => 'Capturer';

  @override
  String get photoEffects => 'Effets';

  @override
  String get photoFilter => 'Filtre';

  @override
  String get photoDownload => 'Télécharger';

  @override
  String get photoSaved => 'Photo sauvegardée !';

  @override
  String get photoSaveError => 'Erreur lors de la sauvegarde';

  @override
  String get photoPublished => 'Photo publiée avec succès !';

  @override
  String get photoPublishError => 'Erreur lors de la publication : ';

  @override
  String get avatarUpdated => 'Photo de profil mise à jour !';

  @override
  String get noPhotos => 'Aucune photo';

  @override
  String get publishFirst => 'Publiez votre première photo !';

  @override
  String get publishPhoto => 'Publier une photo';

  @override
  String get publishing => 'Publication...';

  @override
  String get publish => 'Publier';

  @override
  String get publishingInProgress => 'Publication en cours...';

  @override
  String get deletePhoto => 'Supprimer la photo ?';

  @override
  String get deleteIrreversible => 'Cette action est irréversible.';

  @override
  String get cameraFront => 'Avant';

  @override
  String get cameraBack => 'Arrière';

  @override
  String get cameraScenes => 'Scènes';

  @override
  String get cameraStandard => 'Standard';

  @override
  String get cameraPortrait => 'Portrait';

  @override
  String get cameraWide => 'Large';

  @override
  String get cameraScreen => 'Écran';

  @override
  String get statsTitle => 'Stats';

  @override
  String get statsTotalLives => 'Total de lives';

  @override
  String get statsTotalFollowers => 'Abonnés';

  @override
  String get statsPhotosPublished => 'Photos publiées';

  @override
  String get statsMemberSince => 'Membre depuis';

  @override
  String get settingsTitle => 'Paramètres';

  @override
  String get settingsAppearance => 'Apparence';

  @override
  String get settingsDarkMode => 'Mode Sombre';

  @override
  String get settingsLightMode => 'Mode Clair';

  @override
  String get settingsLanguage => 'Langue';

  @override
  String get settingsCamera => 'Caméra';

  @override
  String get settingsBackgrounds => 'Arrière-plans';

  @override
  String get settingsBackgroundStyle => 'Style d\'arrière-plan';

  @override
  String get settingsStreaming => 'Diffusion';

  @override
  String get settingsPlatform => 'Plateforme';

  @override
  String get settingsStreamKey => 'Clé de stream';

  @override
  String get settingsStreamQuality => 'Qualité';

  @override
  String get settingsAbout => 'À propos';

  @override
  String get settingsVersion => 'Version';

  @override
  String get settingsNotifications => 'Notifications';

  @override
  String get settingsPrivacy => 'Confidentialité';

  @override
  String get settingsHelp => 'Aide';

  @override
  String get coachingPhotoSaved => 'Photo sauvegardée !';

  @override
  String get coachingRecordingStarted => 'Enregistrement démarré';

  @override
  String get coachingRecordingSaved => 'Enregistrement sauvegardé';

  @override
  String get coachingSceneSwitched => 'Mode changé';

  @override
  String get coachingFailedToCapture => 'Échec de capture';

  @override
  String get coachingPositionWarning => 'Déplacez-vous vers le centre';

  @override
  String get coachingGoodFraming => 'Bon cadrage !';

  @override
  String get save => 'Enregistrer';

  @override
  String get cancel => 'Annuler';

  @override
  String get delete => 'Supprimer';

  @override
  String get confirm => 'Confirmer';

  @override
  String get edit => 'Modifier';

  @override
  String get share => 'Partager';

  @override
  String get report => 'Signaler';

  @override
  String get block => 'Bloquer';

  @override
  String get follow => 'Suivre';

  @override
  String get unfollow => 'Ne plus suivre';

  @override
  String get done => 'Terminé';

  @override
  String get loading => 'Chargement...';

  @override
  String get error => 'Erreur';

  @override
  String get retry => 'Réessayer';

  @override
  String get close => 'Fermer';

  @override
  String get success => 'Succès';

  @override
  String get ok => 'OK';

  @override
  String get networkError => 'Erreur réseau. Vérifiez votre connexion.';

  @override
  String get unknownError => 'Une erreur est survenue.';

  @override
  String get permissionDenied => 'Permission refusée.';

  @override
  String get loginPromptSubtitle => 'Connectez-vous à votre compte';

  @override
  String get forgotPasswordTitle => 'Réinitialiser le mot de passe';

  @override
  String get resetPasswordSent => 'Email de réinitialisation envoyé !';

  @override
  String get send => 'Envoyer';

  @override
  String get registerSubtitle => 'Rejoignez la communauté StreamVision';

  @override
  String get registerButton => 'Créer mon compte';

  @override
  String get confirmPassword => 'Confirmer le mot de passe';

  @override
  String get displayNameHint => 'Votre nom visible';

  @override
  String get usernameHint => 'votre_pseudo';

  @override
  String get validationRequired => 'Requis';

  @override
  String get validationInvalidEmail => 'Email invalide';

  @override
  String validationMinChars(int count) {
    return 'Minimum $count caractères';
  }

  @override
  String get validationUsernameChars => 'Lettres, chiffres et _ uniquement';

  @override
  String get validationPasswordMismatch =>
      'Les mots de passe ne correspondent pas';

  @override
  String homeGreeting(String name) {
    return 'Bonjour, $name 👋';
  }

  @override
  String get seeAll => 'Voir tout';

  @override
  String get goLiveValidation => 'Remplissez le titre et la catégorie';

  @override
  String get goLiveEndConfirmTitle => 'Terminer le live ?';

  @override
  String get goLiveEndConfirmBody =>
      'Votre diffusion sera arrêtée et vos spectateurs seront déconnectés.';

  @override
  String get goLiveSetupSubtitle => 'Configurez votre diffusion';

  @override
  String get goLiveCameraPreview => 'Aperçu de la caméra';

  @override
  String get goLiveCameraHint => 'La caméra sera activée au démarrage';

  @override
  String get goLiveStreamTitleLabel => 'Titre du live *';

  @override
  String get goLiveLoginRequired => '⚠️ Connexion requise pour diffuser';

  @override
  String get goLiveWaitingMessages => 'En attente de messages...';

  @override
  String get goLiveChatHint => 'Parler à votre audience...';

  @override
  String get viewerChatEmpty => 'Soyez le premier à écrire !';

  @override
  String get viewerChatLoginRequired => 'Connectez-vous pour chatter';
}
