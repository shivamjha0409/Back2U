import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';
import 'models.dart';
import 'services.dart';

class PostScreen extends StatefulWidget {
  final VoidCallback onDone;
  const PostScreen({super.key, required this.onDone});
  @override
  State<PostScreen> createState() => _PostState();
}

class _PostState extends State<PostScreen> {
  String type = 'lost',
      cat = categories[0],
      loc = locations[0],
      kept = 'With me';
  DateTime date = DateTime.now();
  File? img;
  bool busy = false;
  final title = TextEditingController(), desc = TextEditingController();
  final q = TextEditingController(), a = TextEditingController();

  void snack(String m) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  Future<void> pick() async {
    final x = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 800,
      maxHeight: 800,
      imageQuality: 55,
    );
    if (x != null) setState(() => img = File(x.path));
  }

  Future<void> submit() async {
    if (title.text.trim().isEmpty) return snack('Add a title first');
    if (type == 'found' && (q.text.trim().isEmpty || a.text.trim().isEmpty)) {
      return snack('Add a verification question and answer');
    }
    setState(() => busy = true);
    try {
      final n = await postItem({
        'type': type,
        'title': title.text.trim(),
        'description': desc.text.trim(),
        'category': cat,
        'location': loc,
        'date': Timestamp.fromDate(date),
        'keptAt': type == 'found' ? kept : '',
        'question': type == 'found' ? q.text.trim() : '',
        'answer': type == 'found' ? a.text.trim().toLowerCase() : '',
      }, img);
      for (final c in [title, desc, q, a]) {
        c.clear();
      }
      img = null;
      snack(n > 0 ? 'Posted! Found $n possible match(es) ✨' : 'Report posted');
      widget.onDone();
    } catch (e) {
      snack('$e');
    }
    if (mounted) setState(() => busy = false);
  }

  Widget _dd(
          String label, String v, List<String> opts, ValueChanged<String> f) =>
      DropdownButtonFormField<String>(
        initialValue: v,
        decoration: InputDecoration(
            labelText: label, border: const OutlineInputBorder()),
        items: [
          for (final o in opts) DropdownMenuItem(value: o, child: Text(o))
        ],
        onChanged: (x) => setState(() => f(x!)),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('New report')),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'lost', label: Text('I lost')),
              ButtonSegment(value: 'found', label: Text('I found'))
            ],
            selected: {type},
            onSelectionChanged: (s) => setState(() => type = s.first),
          ),
          const SizedBox(height: 14),
          TextField(
              controller: title,
              decoration: const InputDecoration(
                  labelText: 'Title (e.g. Black wallet)',
                  border: OutlineInputBorder())),
          const SizedBox(height: 12),
          _dd('Category', cat, categories, (x) => cat = x),
          const SizedBox(height: 12),
          _dd('Location', loc, locations, (x) => loc = x),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            icon: const Icon(Icons.event),
            label: Text('Date: ${fmt(date)}'),
            onPressed: () async {
              final d = await showDatePicker(
                  context: context,
                  initialDate: date,
                  firstDate: DateTime(2020),
                  lastDate: DateTime.now());
              if (d != null) setState(() => date = d);
            },
          ),
          const SizedBox(height: 12),
          TextField(
              controller: desc,
              maxLines: 2,
              decoration: const InputDecoration(
                  labelText: 'Description', border: OutlineInputBorder())),
          const SizedBox(height: 12),
          OutlinedButton.icon(
              icon: const Icon(Icons.photo_camera),
              label: Text(img == null ? 'Add photo' : 'Photo added ✓'),
              onPressed: pick),
          if (type == 'found') ...[
            const SizedBox(height: 12),
            _dd('Kept at', kept, ['With me', 'Security desk'], (x) => kept = x),
            const SizedBox(height: 12),
            TextField(
                controller: q,
                decoration: const InputDecoration(
                    labelText: 'Verification question',
                    border: OutlineInputBorder())),
            const SizedBox(height: 12),
            TextField(
                controller: a,
                decoration: const InputDecoration(
                    labelText: 'Answer (hidden)',
                    border: OutlineInputBorder())),
          ],
          const SizedBox(height: 18),
          FilledButton(
              onPressed: busy ? null : submit,
              child: busy
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('Submit report')),
        ]),
      );
}
