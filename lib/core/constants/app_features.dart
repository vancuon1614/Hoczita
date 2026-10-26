/// Centralized feature flags for toggling app features and mini-games.
class AppFeatures {
  AppFeatures._();

  /// Toggles visibility of the Word Bubbles (English Bubbles) game on the UI.
  /// Set to [false] to completely hide it from the UI.
  /// Set to [true] to activate and display it again.
  static const bool enableEnglishBubbles = false;
}
