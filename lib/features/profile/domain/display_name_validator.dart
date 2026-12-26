/// Validation rules for the profile display name editor.
class DisplayNameValidator {
  DisplayNameValidator._();

  static String? validate(String? value, String currentUsername) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Display name cannot be empty';
    }
    if (trimmed == currentUsername.trim()) {
      return 'New display name must be different from the current one';
    }
    return null;
  }

  /// Firebase may expose a generic label before GitHub metadata is linked.
  static bool isPlaceholderDisplayName(String name) {
    return name.trim().toLowerCase() == 'guest';
  }
}
