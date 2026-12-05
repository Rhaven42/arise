/// Version de test avec le mode admin (`--dart-define=ARISE_ADMIN=true`) :
/// page de réglages du jeu accessible depuis les Paramètres. Jamais activé
/// dans la version publiée.
const bool adminMode = bool.fromEnvironment('ARISE_ADMIN');
