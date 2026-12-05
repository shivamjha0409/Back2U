import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import 'alerts_profile.dart';
import 'detail_screen.dart';
import 'models.dart';
import 'post_screen.dart';
import 'services.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int tab = 0;
  @override
  Widget build(BuildContext context) {
    final pages = [
      const FeedScreen(),
      PostScreen(onDone: () => setState(() => tab = 0)),
      const AlertsScreen(),
      const ProfileScreen(),
    ];
    return Scaffold(
      body: pages[tab],
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (i) => setState(() => tab = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), label: 'Home'),
          NavigationDestination(
              icon: Icon(Icons.add_circle_outline), label: 'Report'),
          NavigationDestination(
              icon: Icon(Icons.notifications_outlined), label: 'Alerts'),
          NavigationDestination(
              icon: Icon(Icons.person_outline), label: 'Profile'),
        ],
      ),
    );
  }
}

class FeedScreen extends StatefulWidget {
  const FeedScreen({super.key});
  @override
  State<FeedScreen> createState() => _FeedState();
}

class _FeedState extends State<FeedScreen> {
  String type = 'lost', cat = 'All';
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
            title: const Text('Back2U',
                style: TextStyle(fontWeight: FontWeight.w800))),
        body: Column(children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'lost', label: Text('Lost items')),
                ButtonSegment(value: 'found', label: Text('Found items')),
              ],
              selected: {type},
              onSelectionChanged: (s) => setState(() => type = s.first),
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                children: [
                  for (final c in ['All', ...categories])
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ChoiceChip(
                          label: Text(c),
                          selected: cat == c,
                          onSelected: (_) => setState(() => cat = c)),
                    ),
                ]),
          ),
          Expanded(
            child: StreamBuilder(
              stream: db
                  .collection('items')
                  .where('type', isEqualTo: type)
                  .snapshots(),
              builder: (c, s) {
                if (!s.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final list = s.data!.docs
                    .map((d) => Item(d.id, d.data()))
                    .where((i) =>
                        i.status != 'resolved' &&
                        (cat == 'All' || i.category == cat))
                    .toList()
                  ..sort((a, b) => b.date.compareTo(a.date));
                if (list.isEmpty) {
                  return const Center(child: Text('Nothing here yet'));
                }
                return ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    itemCount: list.length,
                    itemBuilder: (_, k) => ItemTile(list[k]));
              },
            ),
          ),
        ]),
      );
}

class ItemImage extends StatelessWidget {
  final String url;
  final double? width, height;
  const ItemImage(this.url, {super.key, this.width, this.height});

  @override
  Widget build(BuildContext context) {
    Widget fallback(BuildContext _, Object __, StackTrace? ___) => SizedBox(
        width: width,
        height: height,
        child: const Icon(Icons.broken_image_outlined));
    if (url.startsWith('data:')) {
      final comma = url.indexOf(',');
      if (comma != -1) {
        return Image.memory(
          base64Decode(url.substring(comma + 1)),
          width: width,
          height: height,
          fit: BoxFit.cover,
          errorBuilder: fallback,
        );
      }
    }
    return Image.network(url,
        width: width,
        height: height,
        fit: BoxFit.cover,
        errorBuilder: fallback);
  }
}

class ItemTile extends StatelessWidget {
  final Item item;
  const ItemTile(this.item, {super.key});
  @override
  Widget build(BuildContext context) => Card(
        child: ListTile(
          leading: item.imageUrl.isNotEmpty
              ? ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: ItemImage(item.imageUrl, width: 52, height: 52))
              : CircleAvatar(
                  radius: 26,
                  child: Text(catIcons[item.category] ?? '📦',
                      style: const TextStyle(fontSize: 22))),
          title: Text(item.title,
              style: const TextStyle(fontWeight: FontWeight.w600)),
          subtitle:
              Text('${item.status} · 📍 ${item.location} · ${fmt(item.date)}'),
          onTap: () => Navigator.push(
              context, MaterialPageRoute(builder: (_) => DetailScreen(item))),
        ),
      );
}
