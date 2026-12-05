import 'dart:convert';
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'models.dart';

final db = FirebaseFirestore.instance;
final auth = FirebaseAuth.instance;
String get uid => auth.currentUser!.uid;

Future<void> signUp(String name, String email, String pw, String dept) async {
  final c =
      await auth.createUserWithEmailAndPassword(email: email, password: pw);
  await c.user!.updateDisplayName(name);
  await db.collection('users').doc(c.user!.uid).set({
    'name': name,
    'email': email,
    'department': dept,
    'returnedCount': 0,
    'createdAt': FieldValue.serverTimestamp(),
  });
}

Future<void> login(String email, String pw) async {
  final c = await auth.signInWithEmailAndPassword(email: email, password: pw);
  final doc = db.collection('users').doc(c.user!.uid);
  if (!(await doc.get()).exists) {
    await doc.set({
      'name': (c.user!.displayName?.trim().isNotEmpty ?? false)
          ? c.user!.displayName!.trim()
          : email.split('@').first,
      'email': c.user!.email ?? email,
      'department': '',
      'returnedCount': 0,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }
}

Future<String> myName() async {
  final d = await db.collection('users').doc(uid).get();
  return (d.data()?['name'] ?? 'User').toString();
}

Future<void> notify(
  String userId,
  String type,
  String message,
  String itemId, {
  Map<String, dynamic>? extra,
}) =>
    db.collection('notifications').add({
      'userId': userId,
      'type': type,
      'message': message,
      'itemId': itemId,
      'isRead': false,
      'createdAt': FieldValue.serverTimestamp(),
      if (extra != null) ...extra,
    });

List<String> makeKeywords(String t) =>
    t.toLowerCase().split(RegExp(r'\W+')).where((w) => w.length > 1).toList();

Future<String> uploadImage(File f) async {
  final bytes = await f.readAsBytes();
  final ref = FirebaseStorage.instance
      .ref('items/${DateTime.now().millisecondsSinceEpoch}.jpg');
  try {
    final snap =
        await ref.putData(bytes, SettableMetadata(contentType: 'image/jpeg'));
    return await snap.ref.getDownloadURL();
  } on FirebaseException catch (e) {
    if (e.code != 'object-not-found' && e.code != 'bucket-not-found') rethrow;
    if (bytes.length > 650000) {
      throw Exception('Image is too large. Please choose a smaller photo.');
    }
    return 'data:image/jpeg;base64,${base64Encode(bytes)}';
  }
}

/// Posts an item, runs smart matching, returns number of matches found.
Future<int> postItem(Map<String, dynamic> data, File? img) async {
  final url = img == null ? '' : await uploadImage(img);
  final full = {
    ...data,
    'imageUrl': url,
    'status': 'open',
    'postedBy': uid,
    'posterName': await myName(),
    'keywords': makeKeywords(data['title']),
    'createdAt': FieldValue.serverTimestamp(),
  };
  final ref = await db.collection('items').add(full);
  final mine = Item(ref.id, full);
  final other = mine.type == 'lost' ? 'found' : 'lost';
  final snap =
      await db.collection('items').where('type', isEqualTo: other).get();
  var n = 0;
  for (final d in snap.docs) {
    final o = Item(d.id, d.data());
    if (o.status != 'open' || matchScore(mine, o) < 60) continue;
    n++;
    final lost = mine.type == 'lost' ? mine : o;
    await notify(lost.postedBy, 'match_found',
        'Possible match for your lost ${lost.title}', lost.id);
  }
  return n;
}

Future<void> submitClaim(Item i, String answer) async {
  await db.collection('claims').add({
    'itemId': i.id,
    'itemTitle': i.title,
    'claimerId': uid,
    'claimerName': await myName(),
    'finderId': i.postedBy,
    'answer': answer,
    'correct': answer.trim().toLowerCase() == i.answer.trim().toLowerCase(),
    'status': 'pending',
    'createdAt': FieldValue.serverTimestamp(),
  });
  await notify(i.postedBy, 'claim_request',
      'Someone claimed your found ${i.title}', i.id);
}

Future<void> decideClaim(DocumentSnapshot c, Item i, bool ok) async {
  await c.reference.update({'status': ok ? 'approved' : 'rejected'});
  if (ok) await db.collection('items').doc(i.id).update({'status': 'claimed'});
  await notify(
      c['claimerId'],
      ok ? 'claim_approved' : 'claim_rejected',
      ok
          ? 'Your claim on ${i.title} was approved. Chat with the finder to collect it.'
          : 'Your claim on ${i.title} was rejected',
      i.id);
}

Future<void> resolveItem(Item i) async {
  await db.collection('items').doc(i.id).update({'status': 'resolved'});
  if (i.type == 'found') {
    await db
        .collection('users')
        .doc(uid)
        .update({'returnedCount': FieldValue.increment(1)});
  }
}

String chatId(Item i, String other) {
  final p = [uid, other]..sort();
  return '${i.id}_${p.join('_')}';
}
