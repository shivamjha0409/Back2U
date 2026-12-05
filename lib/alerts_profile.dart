import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';
import 'chat_screen.dart';
import 'detail_screen.dart';
import 'home_shell.dart';
import 'models.dart';
import 'services.dart';

class AlertsScreen extends StatelessWidget {
  const AlertsScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Notifications')),
        body: StreamBuilder(
          stream: db.collection('notifications').where('userId', isEqualTo: uid).snapshots(),
          builder: (c, s) {
            if (!s.hasData) return const Center(child: CircularProgressIndicator());
            int t(QueryDocumentSnapshot<Map<String, dynamic>> d) => (d['createdAt'] as Timestamp?)?.millisecondsSinceEpoch ?? 0;
            final docs = s.data!.docs.toList()..sort((a, b) => t(b).compareTo(t(a)));
            if (docs.isEmpty) return const Center(child: Text('No notifications yet'));
            return ListView(padding: const EdgeInsets.all(12), children: [
              for (final d in docs)
                Card(
                  color: d['isRead'] ? null : Theme.of(context).colorScheme.primaryContainer,
                  child: ListTile(
                    leading: const Icon(Icons.notifications),
                    title: Text(d['message']),
                    onTap: () async {
                      await d.reference.update({'isRead': true});
                      final data = d.data();
                      final it = await db.collection('items').doc(data['itemId']).get();
                      if (!it.exists || !context.mounted) {
                        return;
                      }
                      final item = Item(it.id, it.data()!);
                      if (data['type'] == 'message') {
                        var otherId = (data['senderId'] ?? '').toString();
                        var otherName = (data['senderName'] ?? '').toString();
                        if (otherId.isEmpty) {
                          final chats = await db.collection('chats').where('itemId', isEqualTo: item.id).get();
                          final match = chats.docs.where((c) => ((c.data()['users'] as List?) ?? []).contains(uid)).toList();
                          if (match.length == 1) {
                            final chatData = match.first.data();
                            final users = ((chatData['users'] as List?) ?? []).map((e) => e.toString()).toList();
                            otherId = users.firstWhere((u) => u != uid, orElse: () => '');
                            otherName = ((chatData['names'] as Map?)?[otherId] ?? '').toString();
                          }
                        }
                        if (otherId.isNotEmpty) {
                          if (otherName.isEmpty) {
                            final uDoc = await db.collection('users').doc(otherId).get();
                            otherName = (uDoc.data()?['name'] ?? 'User').toString();
                          }
                          if (context.mounted) {
                            Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => ChatScreen(item: item, otherId: otherId, otherName: otherName)),
                            );
                          }
                          return;
                        }
                      }
                      if (!context.mounted) {
                        return;
                      }
                      Navigator.push(context, MaterialPageRoute(builder: (_) => DetailScreen(item)));
                    },
                  ),
                ),
            ]);
          },
        ),
      );
}

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Profile')),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          StreamBuilder(
            stream: db.collection('users').doc(uid).snapshots(),
            builder: (c, s) {
              if (s.connectionState == ConnectionState.waiting && !s.hasData) {
                return const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator()));
              }
              if (s.hasError) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text('Could not load profile: ${s.error}', style: TextStyle(color: Theme.of(context).colorScheme.error)),
                );
              }
              final user = auth.currentUser;
              final u = s.data?.data() ?? {};
              final rawName = (u['name'] ?? user?.displayName ?? '').toString().trim();
              final email = (u['email'] ?? user?.email ?? '').toString().trim();
              final name = rawName.isNotEmpty ? rawName : (email.isNotEmpty ? email.split('@').first : 'User');
              final dept = (u['department'] ?? '').toString().trim();
              final subtitle = [dept, email].where((x) => x.isNotEmpty).join(' · ');
              return Column(children: [
                CircleAvatar(radius: 36, child: Text(name[0].toUpperCase(), style: const TextStyle(fontSize: 28))),
                const SizedBox(height: 8),
                Text(name, style: Theme.of(context).textTheme.titleLarge),
                if (subtitle.isNotEmpty) Text(subtitle),
                const SizedBox(height: 6),
                Text('🏅 Items returned: ${u['returnedCount'] ?? 0}'),
              ]);
            },
          ),
          const Padding(padding: EdgeInsets.only(top: 20, bottom: 6), child: Text('My posts', style: TextStyle(fontWeight: FontWeight.bold))),
          StreamBuilder(
            stream: db.collection('items').where('postedBy', isEqualTo: uid).snapshots(),
            builder: (c, s) {
              if (s.hasError) {
                return Text('Could not load posts: ${s.error}', style: TextStyle(color: Theme.of(context).colorScheme.error));
              }
              if (!s.hasData) return const Center(child: Padding(padding: EdgeInsets.all(12), child: CircularProgressIndicator()));
              final l = s.data!.docs.map((d) => Item(d.id, d.data())).toList();
              if (l.isEmpty) return const Text('No posts yet');
              return Column(children: [for (final i in l) ItemTile(i)]);
            },
          ),
          const SizedBox(height: 12),
          OutlinedButton(onPressed: () => auth.signOut(), child: const Text('Log out')),
        ]),
      );
}
