import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';
import 'models.dart';
import 'services.dart';

class ChatScreen extends StatefulWidget {
  final Item item;
  final String otherId, otherName;
  const ChatScreen({super.key, required this.item, required this.otherId, required this.otherName});
  @override
  State<ChatScreen> createState() => _ChatState();
}

class _ChatState extends State<ChatScreen> {
  final box = TextEditingController();
  late final String id = chatId(widget.item, widget.otherId);

  Future<void> send() async {
    final t = box.text.trim();
    if (t.isEmpty) {
      return;
    }
    box.clear();
    final senderName = await myName();
    final chat = db.collection('chats').doc(id);
    await chat.set({
      'itemId': widget.item.id,
      'users': [uid, widget.otherId],
      'names': {uid: senderName, widget.otherId: widget.otherName},
      'lastMessage': t,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    await chat.collection('messages').add({'text': t, 'sender': uid, 'createdAt': FieldValue.serverTimestamp()});
    await notify(
      widget.otherId,
      'message',
      '$senderName (${widget.item.title}): $t',
      widget.item.id,
      extra: {'senderId': uid, 'senderName': senderName},
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(widget.otherName)),
        body: Column(children: [
          Padding(padding: const EdgeInsets.all(8), child: Text('About: ${widget.item.title}')),
          Expanded(
            child: StreamBuilder(
              stream: db.collection('chats').doc(id).collection('messages').orderBy('createdAt').snapshots(),
              builder: (c, s) {
                if (!s.hasData) return const Center(child: CircularProgressIndicator());
                final docs = s.data!.docs;
                if (docs.isEmpty) return Center(child: Text('Say hi to ${widget.otherName}. Phone numbers stay private.'));
                return ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: docs.length,
                  itemBuilder: (_, k) {
                    final me = docs[k]['sender'] == uid;
                    return Align(
                      alignment: me ? Alignment.centerRight : Alignment.centerLeft,
                      child: Container(
                        margin: const EdgeInsets.symmetric(vertical: 3),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * .75),
                        decoration: BoxDecoration(
                          color: me ? Theme.of(context).colorScheme.primary : Theme.of(context).colorScheme.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(docs[k]['text'], style: TextStyle(color: me ? Theme.of(context).colorScheme.onPrimary : null)),
                      ),
                    );
                  },
                );
              },
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Row(children: [
                Expanded(child: TextField(controller: box, onSubmitted: (_) => send(), decoration: const InputDecoration(hintText: 'Type a message', border: OutlineInputBorder()))),
                IconButton.filled(onPressed: send, icon: const Icon(Icons.send)),
              ]),
            ),
          ),
        ]),
      );
}
