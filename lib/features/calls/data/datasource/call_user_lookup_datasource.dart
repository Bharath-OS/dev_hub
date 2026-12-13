import 'package:cloud_firestore/cloud_firestore.dart';

abstract interface class CallUserLookupDatasource {
  Future<String?> firebaseUidForGithubUsername(String githubUsername);
}

class CallUserLookupDatasourceImpl implements CallUserLookupDatasource {
  final FirebaseFirestore _firestore;

  CallUserLookupDatasourceImpl({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  @override
  Future<String?> firebaseUidForGithubUsername(String githubUsername) async {
    final login = githubUsername.trim();
    if (login.isEmpty) return null;
    final snap = await _firestore
        .collection('Users')
        .where('githubUsername', isEqualTo: login)
        .limit(1)
        .get();
    if (snap.docs.isEmpty) return null;
    return snap.docs.first.id;
  }
}