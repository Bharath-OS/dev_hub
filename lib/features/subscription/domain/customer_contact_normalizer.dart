abstract final class CustomerContactNormalizer {
  static String? normalize(String raw) {
    final trimmed = raw.trim().replaceAll(RegExp(r'[\s\-()]'), '');
    if (trimmed.isEmpty) return null;

    if (trimmed.startsWith('+')) {
      final digits = trimmed.substring(1);
      if (!RegExp(r'^\d{10,15}$').hasMatch(digits)) return null;
      return '+$digits';
    }

    if (RegExp(r'^\d{10}$').hasMatch(trimmed)) {
      return '+91$trimmed';
    }

    if (RegExp(r'^91\d{10}$').hasMatch(trimmed)) {
      return '+$trimmed';
    }

    return null;
  }

  static bool isValid(String? contact) {
    if (contact == null || contact.isEmpty) return false;
    return RegExp(r'^\+\d{10,15}$').hasMatch(contact);
  }
}
