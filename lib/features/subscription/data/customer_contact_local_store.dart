import 'package:shared_preferences/shared_preferences.dart';

class CustomerContactLocalStore {
  static const _key = 'razorpay_customer_contact';

  Future<String?> read() async {
    final prefs = await SharedPreferences.getInstance();
    final value = prefs.getString(_key)?.trim();
    if (value == null || value.isEmpty) return null;
    return value;
  }

  Future<void> write(String contact) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, contact);
  }
}
