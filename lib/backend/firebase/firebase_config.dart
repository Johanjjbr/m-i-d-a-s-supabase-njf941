import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

Future initFirebase() async {
  if (kIsWeb) {
    await Firebase.initializeApp(
        options: FirebaseOptions(
            apiKey: "AIzaSyCSsMEE2yTSk8auowMoAs_l0kLR98xKZOQ",
            authDomain: "eats-r60qfx.firebaseapp.com",
            projectId: "eats-r60qfx",
            storageBucket: "eats-r60qfx.firebasestorage.app",
            messagingSenderId: "833616143447",
            appId: "1:833616143447:web:b581203622b24cbe802f12"));
  } else {
    await Firebase.initializeApp();
  }
}
