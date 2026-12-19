import 'package:flutter/material.dart';
import 'sms_service.dart';

void main() => runApp(const SlimeMessengerApp());

class SlimeMessengerApp extends StatelessWidget {
  const SlimeMessengerApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Slime Messenger',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          brightness: Brightness.dark,
          scaffoldBackgroundColor: const Color(0xFF101116),
          colorScheme: const ColorScheme.dark(
            primary: Color(0xFFB8F36B),
            secondary: Color(0xFF9B8CFF),
            surface: Color(0xFF1A1C24),
          ),
          useMaterial3: true,
          fontFamily: 'Roboto',
        ),
        home: const InboxPage(),
      );
}

class InboxPage extends StatefulWidget {
  const InboxPage({super.key});
  @override
  State<InboxPage> createState() => _InboxPageState();
}

class _InboxPageState extends State<InboxPage> {
  final _sms = SmsService();
  List<SmsThread> _threads = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final threads = await _sms.getThreads();
      if (!mounted) return;
      setState(() { _threads = threads; _loading = false; });
    } catch (e) {
      if (!mounted) return;
      setState(() { _error = e.toString(); _loading = false; });
    }
  }

  Future<void> _makeDefault() async {
    try {
      await _sms.requestDefaultSmsRole();
      await _load();
    } catch (e) {
      setState(() => _error = e.toString());
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: Row(children: [
            Container(width: 27, height: 27, decoration: BoxDecoration(
              color: const Color(0xFFB8F36B), borderRadius: BorderRadius.circular(9)),
              child: const Icon(Icons.bubble_chart, color: Color(0xFF171A14), size: 19)),
            const SizedBox(width: 10),
            const Text('Messages', style: TextStyle(fontWeight: FontWeight.w700)),
          ]),
          actions: [IconButton(onPressed: _load, icon: const Icon(Icons.refresh))],
        ),
        body: Column(children: [
          Container(
            margin: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: const Color(0xFF1A1C24), borderRadius: BorderRadius.circular(16)),
            child: Row(children: [
              const Icon(Icons.sms_outlined, color: Color(0xFFB8F36B)),
              const SizedBox(width: 12),
              const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Android SMS', style: TextStyle(fontWeight: FontWeight.w600)),
                SizedBox(height: 3),
                Text('Native messages on this device', style: TextStyle(color: Colors.white60, fontSize: 12)),
              ])),
              TextButton(onPressed: _makeDefault, child: const Text('Set up')),
            ]),
          ),
          if (_error != null)
            Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Text(_error!, style: const TextStyle(color: Colors.redAccent))),
          Expanded(child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _threads.isEmpty
                  ? const Center(child: Text('No SMS conversations yet', style: TextStyle(color: Colors.white54)))
                  : RefreshIndicator(onRefresh: _load, child: ListView.separated(
                      itemCount: _threads.length,
                      separatorBuilder: (_, __) => const Divider(height: 1, indent: 76, color: Color(0xFF292B34)),
                      itemBuilder: (context, i) {
                        final t = _threads[i];
                        return ListTile(
                          leading: CircleAvatar(backgroundColor: const Color(0xFF292B38),
                            child: Text(t.address.isEmpty ? '?' : t.address.substring(0, 1).toUpperCase())),
                          title: Text(t.address, maxLines: 1, overflow: TextOverflow.ellipsis),
                          subtitle: Text(t.snippet, maxLines: 1, overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: Colors.white60)),
                          trailing: const Icon(Icons.chevron_right, color: Colors.white38),
                          onTap: () async {
                            final messages = await _sms.getMessages(t.threadId);
                            if (!context.mounted) return;
                            Navigator.push(context, MaterialPageRoute(builder: (_) =>
                              ConversationPage(thread: t, initialMessages: messages, sms: _sms)));
                          },
                        );
                      },
                    ))),
        ]),
        floatingActionButton: FloatingActionButton(
          onPressed: () => showDialog(context: context, builder: (_) => _NewMessageDialog(sms: _sms, onSent: _load)),
          child: const Icon(Icons.edit),
        ),
      );
}

class _NewMessageDialog extends StatefulWidget {
  const _NewMessageDialog({required this.sms, required this.onSent});
  final SmsService sms;
  final VoidCallback onSent;
  @override
  State<_NewMessageDialog> createState() => _NewMessageDialogState();
}
class _NewMessageDialogState extends State<_NewMessageDialog> {
  final _to = TextEditingController();
  final _body = TextEditingController();
  bool _busy = false;
  @override
  void dispose() { _to.dispose(); _body.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('New message'),
    content: Column(mainAxisSize: MainAxisSize.min, children: [
      TextField(controller: _to, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Phone number')),
      TextField(controller: _body, decoration: const InputDecoration(labelText: 'Message'), minLines: 2, maxLines: 4),
    ]),
    actions: [
      TextButton(onPressed: _busy ? null : () => Navigator.pop(context), child: const Text('Cancel')),
      FilledButton(onPressed: _busy ? null : () async {
        if (_to.text.trim().isEmpty || _body.text.trim().isEmpty) return;
        setState(() => _busy = true);
        try { await widget.sms.sendSms(_to.text.trim(), _body.text.trim()); widget.onSent(); if (context.mounted) Navigator.pop(context); }
        catch (e) { if (mounted) setState(() => _busy = false); if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e'))); }
      }, child: const Text('Send')),
    ],
  );
}

class ConversationPage extends StatefulWidget {
  const ConversationPage({super.key, required this.thread, required this.initialMessages, required this.sms});
  final SmsThread thread;
  final List<SmsMessage> initialMessages;
  final SmsService sms;
  @override
  State<ConversationPage> createState() => _ConversationPageState();
}
class _ConversationPageState extends State<ConversationPage> {
  late List<SmsMessage> _messages = widget.initialMessages;
  final _text = TextEditingController();
  bool _sending = false;
  @override
  void dispose() { _text.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(widget.thread.address, style: const TextStyle(fontSize: 16)),
      const Text('SMS', style: TextStyle(fontSize: 11, color: Color(0xFFB8F36B))),
    ])),
    body: Column(children: [
      Expanded(child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _messages.length,
        itemBuilder: (_, i) {
          final m = _messages[i];
          return Align(alignment: m.sentByMe ? Alignment.centerRight : Alignment.centerLeft,
            child: Container(
              constraints: const BoxConstraints(maxWidth: 300),
              margin: const EdgeInsets.symmetric(vertical: 5),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(color: m.sentByMe ? const Color(0xFF526B36) : const Color(0xFF252833),
                borderRadius: BorderRadius.circular(17)),
              child: Text(m.body),
            ));
        },
      )),
      SafeArea(top: false, child: Padding(padding: const EdgeInsets.fromLTRB(12, 6, 12, 12),
        child: Row(children: [
          Expanded(child: TextField(controller: _text, minLines: 1, maxLines: 4,
            decoration: InputDecoration(hintText: 'Message…', filled: true, fillColor: const Color(0xFF1A1C24),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(22), borderSide: BorderSide.none)))),
          IconButton(
            onPressed: _sending ? null : () async {
              final body = _text.text.trim();
              if (body.isEmpty) return;
              setState(() => _sending = true);
              try {
                await widget.sms.sendSms(widget.thread.address, body);
                _text.clear();
                final updated = await widget.sms.getMessages(widget.thread.threadId);
                if (mounted) setState(() => _messages = updated);
              } catch (e) {
                if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
              } finally { if (mounted) setState(() => _sending = false); }
            },
            icon: const Icon(Icons.send_rounded, color: Color(0xFFB8F36B))),
        ]))),
    ]),
  );
}
