import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

const categories = ['Phone', 'Wallet', 'Keys', 'ID card', 'Bag', 'Other'];
const locations = ['Library', 'Canteen', 'Ground', 'Hostel', 'Main block']; // edit to your campus
const catIcons = {'Phone': '📱', 'Wallet': '👛', 'Keys': '🔑', 'ID card': '🪪', 'Bag': '🎒', 'Other': '📦'};

String fmt(DateTime d) => '${d.day}/${d.month}/${d.year}';

/// Thin wrapper around an `items` document.
class Item {
  final String id;
  final Map<String, dynamic> m;
  Item(this.id, this.m);
  String _s(String k) => (m[k] ?? '').toString();
  String get type => _s('type');
  String get title => _s('title');
  String get description => _s('description');
  String get category => _s('category');
  String get location => _s('location');
  String get status => _s('status');
  String get postedBy => _s('postedBy');
  String get posterName => _s('posterName');
  String get keptAt => _s('keptAt');
  String get question => _s('question');
  String get answer => _s('answer');
  String get imageUrl => _s('imageUrl');
  DateTime get date => (m['date'] as Timestamp).toDate();
  List<String> get keywords => List<String>.from(m['keywords'] ?? []);
  bool get mine => postedBy == FirebaseAuth.instance.currentUser?.uid;
}

/// Smart matching: category 40 + location 30 + keyword overlap 20 + date within 3 days 10.
int matchScore(Item a, Item b) {
  var s = 0;
  if (a.category == b.category) s += 40;
  if (a.location == b.location) s += 30;
  if (a.keywords.any(b.keywords.contains)) s += 20;
  if (a.date.difference(b.date).inDays.abs() <= 3) s += 10;
  return s;
}
