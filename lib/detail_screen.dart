import 'package:material_ui/material_ui.dart';
import 'chat_screen.dart';
import 'home_shell.dart';
import 'models.dart';
import 'services.dart';

class DetailScreen extends StatelessWidget {
  final Item item;
  const DetailScreen(this.item, {super.key});

  Widget _row(IconData i, String t) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(children: [
        Icon(i, size: 20),
        const SizedBox(width: 10),
        Expanded(child: Text(t))
      ]));

  Future<void> _claim(BuildContext context) async {
    final t = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Prove it is yours'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(item.question),
          const SizedBox(height: 10),
          TextField(
              controller: t,
              decoration: const InputDecoration(
                  hintText: 'Your answer', border: OutlineInputBorder())),
        ]),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Send claim')),
        ],
      ),
    );
    if (ok == true && t.text.trim().isNotEmpty) {
      await submitClaim(item, t.text);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Claim sent. The finder will review it.')));
      }
    }
  }

  void _chat(BuildContext context, String otherId, String otherName) =>
      Navigator.push(
          context,
          MaterialPageRoute(
              builder: (_) => ChatScreen(
                  item: item, otherId: otherId, otherName: otherName)));

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Item details')),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          if (item.imageUrl.isNotEmpty)
            ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: ItemImage(item.imageUrl, height: 200, width: double.infinity)),
          const SizedBox(height: 12),
          Wrap(spacing: 6, children: [
            Chip(label: Text(item.type.toUpperCase())),
            Chip(label: Text(item.status))
          ]),
          Text(item.title, style: Theme.of(context).textTheme.headlineSmall),
          Text('Posted by ${item.posterName}'),
          const SizedBox(height: 8),
          _row(Icons.category_outlined, item.category),
          _row(Icons.place_outlined, item.location),
          _row(Icons.event_outlined, fmt(item.date)),
          if (item.keptAt.isNotEmpty)
            _row(Icons.push_pin_outlined, 'Kept at: ${item.keptAt}'),
          _row(Icons.notes,
              item.description.isEmpty ? 'No description' : item.description),
          const SizedBox(height: 12),
          if (!item.mine && item.type == 'found' && item.status == 'open')
            FilledButton(
                onPressed: () => _claim(context),
                child: const Text('This is mine – Claim')),
          if (!item.mine)
            OutlinedButton(
                onPressed: () => _chat(context, item.postedBy, item.posterName),
                child: Text('💬 Chat with ${item.posterName}')),
          if (item.mine && item.status != 'resolved')
            OutlinedButton(
                onPressed: () async {
                  await resolveItem(item);
                  if (context.mounted) Navigator.pop(context);
                },
                child: const Text('Mark as resolved')),
          if (item.mine) _chats(context),
          if (item.mine && item.type == 'found') _claims(context),
          if (item.mine && item.type == 'lost') _matches(),
        ]),
      );

  Widget _chats(BuildContext context) => StreamBuilder(
        stream: db.collection('chats').where('itemId', isEqualTo: item.id).snapshots(),
        builder: (c, s) {
          if (!s.hasData) {
            return const SizedBox();
          }
          final docs = s.data!.docs
              .where((d) => ((d.data()['users'] as List?) ?? []).contains(uid))
              .toList();
          if (docs.isEmpty) {
            return const SizedBox();
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.only(top: 16, bottom: 6),
                child: Text('Messages', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
              for (final d in docs) _chatTile(context, d.data()),
            ],
          );
        },
      );

  Widget _chatTile(BuildContext context, Map<String, dynamic> data) {
    final users = ((data['users'] as List?) ?? []).map((e) => e.toString()).toList();
    final otherId = users.firstWhere((u) => u != uid, orElse: () => '');
    if (otherId.isEmpty) {
      return const SizedBox();
    }
    final names = (data['names'] as Map?) ?? {};
    final knownName = (names[otherId] ?? '').toString().trim();
    final lastMsg = (data['lastMessage'] ?? 'Tap to view chat').toString();

    Widget buildCard(String otherName) => Card(
          child: ListTile(
            leading: const Icon(Icons.chat_bubble_outline),
            title: Text(otherName, style: const TextStyle(fontWeight: FontWeight.w600)),
            subtitle: Text(lastMsg, maxLines: 1, overflow: TextOverflow.ellipsis),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _chat(context, otherId, otherName),
          ),
        );

    if (knownName.isNotEmpty) {
      return buildCard(knownName);
    }
    return FutureBuilder(
      future: db.collection('users').doc(otherId).get(),
      builder: (c, snap) {
        final fetched = (snap.data?.data()?['name'] ?? 'User').toString().trim();
        return buildCard(fetched.isEmpty ? 'User' : fetched);
      },
    );
  }

  Widget _claims(BuildContext context) => StreamBuilder(
        stream: db
            .collection('claims')
            .where('itemId', isEqualTo: item.id)
            .snapshots(),
        builder: (c, s) {
          if (!s.hasData) return const SizedBox();
          final docs = s.data!.docs;
          return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                    padding: EdgeInsets.only(top: 16, bottom: 6),
                    child: Text('Claim requests',
                        style: TextStyle(fontWeight: FontWeight.bold))),
                if (docs.isEmpty) const Text('No claims yet'),
                for (final d in docs)
                  Card(
                    child: ListTile(
                      title: Text(d['claimerName']),
                      subtitle: Text(
                          'Answer: ${d['answer']} ${d['correct'] ? '✅ matches' : '❌ differs'}\nStatus: ${d['status']}'),
                      isThreeLine: true,
                      trailing: d['status'] == 'pending'
                          ? Row(mainAxisSize: MainAxisSize.min, children: [
                              IconButton(
                                  icon: const Icon(Icons.check_circle,
                                      color: Colors.green),
                                  onPressed: () => decideClaim(d, item, true)),
                              IconButton(
                                  icon: const Icon(Icons.cancel,
                                      color: Colors.red),
                                  onPressed: () => decideClaim(d, item, false)),
                            ])
                          : d['status'] == 'approved'
                              ? IconButton(
                                  icon: const Icon(Icons.chat),
                                  onPressed: () => _chat(context,
                                      d['claimerId'], d['claimerName']))
                              : null,
                    ),
                  ),
              ]);
        },
      );

  Widget _matches() => FutureBuilder(
        future: db.collection('items').where('type', isEqualTo: 'found').get(),
        builder: (c, s) {
          if (!s.hasData) return const SizedBox();
          final m = s.data!.docs
              .map((d) => Item(d.id, d.data()))
              .where((o) => o.status == 'open')
              .map((o) => MapEntry(o, matchScore(item, o)))
              .where((e) => e.value >= 40)
              .toList()
            ..sort((a, b) => b.value.compareTo(a.value));
          return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                    padding: EdgeInsets.only(top: 16, bottom: 6),
                    child: Text('✨ Smart matches',
                        style: TextStyle(fontWeight: FontWeight.bold))),
                if (m.isEmpty)
                  const Text('No matches yet. We will notify you.'),
                for (final e in m)
                  Stack(alignment: Alignment.centerRight, children: [
                    ItemTile(e.key),
                    Padding(
                        padding: const EdgeInsets.only(right: 16),
                        child: Text('${e.value}%',
                            style:
                                const TextStyle(fontWeight: FontWeight.bold))),
                  ]),
              ]);
        },
      );
}
