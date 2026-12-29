import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:shared_preferences/shared_preferences.dart';

/// Background sign-in (user direction 2026-12-29): every user is
/// signed in silently (anonymous) so their progress — which day is
/// finished, answers, flags, best score — is preserved under their
/// own ID in Firestore and presented back exactly as they left it.
/// No login screen, nothing for the user to do. Offline/failure is
/// silent: local progress keeps working and syncs when back online.
class FirebaseSync {
  FirebaseSync(this._prefs);

  final SharedPreferences _prefs;
  String? _uid;

  static const FirebaseOptions _options = FirebaseOptions(
    apiKey: 'AIzaSyCzvOB8qNdY3h0hpvMtj-riMWPCoZfRSto',
    appId: kIsWeb
        ? '1:417282966632:web:c85141e17d7cee9937e7dd'
        : '1:417282966632:android:d25673cd2bd27b9437e7dd',
    messagingSenderId: '417282966632',
    projectId: 'bwdb-mcq',
    storageBucket: 'bwdb-mcq.firebasestorage.app',
    authDomain: 'bwdb-mcq.firebaseapp.com',
  );

  CollectionReference<Map<String, dynamic>> get _progress =>
      FirebaseFirestore.instance
          .collection('users')
          .doc(_uid)
          .collection('progress');

  Future<void> init() async {
    try {
      await Firebase.initializeApp(options: _options);
      final UserCredential cred =
          await FirebaseAuth.instance.signInAnonymously();
      _uid = cred.user?.uid;
      if (_uid == null) return;
      await _pull();
      await _pushAllLocal();
    } on Exception {
      // Silent: local-only until next launch/online.
    }
  }

  /// Cloud progress fills local gaps / wins when it has more answers.
  Future<void> _pull() async {
    final QuerySnapshot<Map<String, dynamic>> snap =
        await _progress.get();
    for (final QueryDocumentSnapshot<Map<String, dynamic>> doc
        in snap.docs) {
      final String day = doc.id.replaceFirst('day_', '');
      final String key = 'progress_day_$day';
      final Map<String, dynamic> cloud = doc.data();
      final String? localRaw = _prefs.getString(key);
      if (localRaw == null) {
        await _prefs.setString(key, jsonEncode(cloud));
        continue;
      }
      final Map<String, dynamic> local =
          jsonDecode(localRaw) as Map<String, dynamic>;
      final int cloudAns =
          (cloud['ans'] as Map<dynamic, dynamic>?)?.length ?? 0;
      final int localAns =
          (local['ans'] as Map<dynamic, dynamic>?)?.length ?? 0;
      if (cloudAns > localAns) {
        await _prefs.setString(key, jsonEncode(cloud));
      }
    }
  }

  Future<void> _pushAllLocal() async {
    for (final String key in _prefs.getKeys()) {
      if (!key.startsWith('progress_day_')) continue;
      final String? raw = _prefs.getString(key);
      if (raw == null) continue;
      final String day = key.replaceFirst('progress_day_', '');
      await _progress
          .doc('day_$day')
          .set(jsonDecode(raw) as Map<String, dynamic>);
    }
  }

  /// Called on every local progress write.
  void pushDay(int day, Map<String, dynamic> data) {
    if (_uid == null) return;
    _progress.doc('day_$day').set(data).ignore();
  }
}
