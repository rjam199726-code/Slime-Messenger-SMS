import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'sms_service.dart';

const _bg = Color(0xFF1C1D4D);
const _panel = Color(0xFF24265F);
const _panel2 = Color(0xFF2C2F72);
const _purple = Color(0xFF8A7BFF);
const _lav = Color(0xFFA9A2FF);
const _lavText = Color(0xFFB9B5F7);
const _cyan = Color(0xFF79BFFF);
const _pink = Color(0xFFFF72CE);
const _activePurple = Color(0xFF6A35C8);

void main() => runApp(const SlimeMessengerApp());

class SlimeMessengerApp extends StatelessWidget {
  const SlimeMessengerApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Slime Messenger',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: _bg,
      colorScheme: const ColorScheme.dark(primary: _purple, secondary: _cyan, surface: _panel),
      useMaterial3: true,
      fontFamily: 'Roboto',
    ),
    home: const InboxPage(),
  );
}

class _Frame extends StatelessWidget {
  const _Frame({required this.child, this.color = _panel2, this.border = _purple, this.padding = const EdgeInsets.all(12)});
  final Widget child;
  final Color color;
  final Color border;
  final EdgeInsets padding;
  @override
  Widget build(BuildContext context) => ClipPath(
    clipper: _AngularClipper(),
    child: CustomPaint(
      foregroundPainter: _AngularBorderPainter(border),
      child: Container(color: color, padding: padding, child: child),
    ),
  );
}

class _AngularClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size s) => Path()
    ..moveTo(13, 0)..lineTo(s.width - 13, 0)..lineTo(s.width, 13)
    ..lineTo(s.width, s.height - 13)..lineTo(s.width - 13, s.height)
    ..lineTo(13, s.height)..lineTo(0, s.height - 13)..lineTo(0, 13)..close();
  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

class _AngularBorderPainter extends CustomPainter {
  _AngularBorderPainter(this.color);
  final Color color;
  @override
  void paint(Canvas canvas, Size s) {
    final p = Path()..moveTo(13, 1)..lineTo(s.width - 13, 1)..lineTo(s.width - 1, 13)
      ..lineTo(s.width - 1, s.height - 13)..lineTo(s.width - 13, s.height - 1)
      ..lineTo(13, s.height - 1)..lineTo(1, s.height - 13)..lineTo(1, 13)..close();
    canvas.drawPath(p, Paint()..color = color..style = PaintingStyle.stroke..strokeWidth = 2.2);
  }
  @override
  bool shouldRepaint(covariant _AngularBorderPainter oldDelegate) => oldDelegate.color != color;
}

class _Portrait extends StatelessWidget {
  const _Portrait({required this.label, this.color = _cyan, this.size = 66});
  final String label;
  final Color color;
  final double size;
  String get _id => label == 'You' ? 'sender' : 'receiver_$label';

  @override
  Widget build(BuildContext context) => FutureBuilder<SharedPreferences>(
    future: SharedPreferences.getInstance(),
    builder: (context, snapshot) {
      final prefs = snapshot.data;
      final imagePath = prefs?.getString('avatar_${_id}_path');
      final imageUrl = prefs?.getString('avatar_${_id}_url');
      final frameValue = prefs?.getInt('avatar_${_id}_frame') ?? color.toARGB32();
      final frame = Color(frameValue);
      Widget picture = Center(child: Text(label.isEmpty ? '?' : label.characters.first.toUpperCase(),
        style: TextStyle(fontSize: size * .42, fontWeight: FontWeight.w900, color: frame)));
      if (imagePath != null && imagePath.isNotEmpty) {
        picture = Image.file(File(imagePath), fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => picture);
      } else if (imageUrl != null && imageUrl.isNotEmpty) {
        picture = Image.network(imageUrl, fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => picture);
      }
      return GestureDetector(
        onTap: () => Navigator.push(context, MaterialPageRoute(
          builder: (_) => _AvatarEditor(id: _id, label: label, fallbackColor: color))),
        child: Container(
          width: size, height: size,
          decoration: BoxDecoration(color: _panel2,
            boxShadow: [BoxShadow(color: frame.withValues(alpha: .38), blurRadius: 10)]),
          child: CustomPaint(
            foregroundPainter: _OrnatePortraitFrame(frame),
            child: ClipPath(
              clipper: _PortraitInnerClipper(),
              child: Stack(children: [
                Positioned.fill(child: picture),
              ]),
            ),
          ),
        ),
      );
    },
  );
}


class _PortraitInnerClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size s) => Path()
    ..moveTo(s.width * .20, 0)..lineTo(s.width * .80, 0)
    ..lineTo(s.width, s.height * .20)..lineTo(s.width, s.height * .80)
    ..lineTo(s.width * .80, s.height)..lineTo(s.width * .20, s.height)
    ..lineTo(0, s.height * .80)..lineTo(0, s.height * .20)..close();
  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}
class _OrnatePortraitFrame extends CustomPainter {
  _OrnatePortraitFrame(this.color);
  final Color color;
  @override
  void paint(Canvas canvas, Size s) {
    final unit = s.width / 24;
    final base = Paint()..color = color;
    final light = Paint()..color = Color.lerp(color, Colors.white, .48)!;
    final shade = Paint()..color = Color.lerp(color, Colors.black, .42)!;
    void b(double x,double y,double w,double h,Paint p) =>
      canvas.drawRect(Rect.fromLTWH(x*unit,y*unit,w*unit,h*unit),p);
    b(3,0,18,2,shade); b(5,1,14,1,light);
    b(1,3,2,18,shade); b(0,5,1,14,light);
    b(21,3,2,18,shade); b(23,5,1,14,light);
    b(3,22,18,2,shade); b(5,23,14,1,light);
    b(0,1,4,4,base); b(1,0,3,4,light); b(3,3,3,3,shade);
    b(20,1,4,4,base); b(20,0,3,4,light); b(18,3,3,3,shade);
    b(0,19,4,4,base); b(1,20,3,4,light); b(3,18,3,3,shade);
    b(20,19,4,4,base); b(20,20,3,4,light); b(18,18,3,3,shade);
    b(10,0,4,2,light); b(10,22,4,2,light);
    b(0,10,2,4,light); b(22,10,2,4,light);
  }
  @override
  bool shouldRepaint(covariant _OrnatePortraitFrame oldDelegate) => oldDelegate.color != color;
}

class _AvatarEditor extends StatefulWidget {
  const _AvatarEditor({required this.id, required this.label, required this.fallbackColor});
  final String id;
  final String label;
  final Color fallbackColor;
  @override
  State<_AvatarEditor> createState() => _AvatarEditorState();
}

class _AvatarEditorState extends State<_AvatarEditor> {
  static const _frames = <String, Color>{
    'Mage · violet': Color(0xFFB28BFF),
    'Warrior · crimson': Color(0xFFFF777E),
    'Rogue · cyan': Color(0xFF79BFFF),
    'Cleric · rose': Color(0xFFFF72CE),
    'Ranger · green': Color(0xFF62D9A5),
    'Classic · silver': Color(0xFFD1D8F5),
    'No class · default': Color(0xFF79BFFF),
    'No frame': Color(0x00000000),
  };
  final _url = TextEditingController();
  bool _busy = true;
  String? _path;
  String? _savedUrl;
  int? _frame;
  String get _key => 'avatar_${widget.id}';

  @override
  void initState() {
    super.initState();
    _load();
  }
  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _path = p.getString('${_key}_path');
      _savedUrl = p.getString('${_key}_url');
      _url.text = _savedUrl ?? '';
      _frame = p.getInt('${_key}_frame') ?? widget.fallbackColor.toARGB32();
      _busy = false;
    });
  }
  @override
  void dispose() {
    _url.dispose();
    super.dispose();
  }
  Future<void> _pickGallery() async {
    final image = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 88);
    if (image == null) return;
    final directory = await getApplicationDocumentsDirectory();
    final extension = image.name.contains('.') ? image.name.split('.').last : 'jpg';
    final saved = await File(image.path).copy('${directory.path}/${_key}_profile.$extension');
    final p = await SharedPreferences.getInstance();
    await p.setString('${_key}_path', saved.path);
    await p.remove('${_key}_url');
    if (mounted) setState(() { _path = saved.path; _savedUrl = null; _url.clear(); });
  }
  Future<void> _saveUrl() async {
    final value = _url.text.trim();
    final uri = Uri.tryParse(value);
    if (uri == null || !uri.hasAuthority || !['http', 'https'].contains(uri.scheme)) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Enter a valid http or https image URL.')));
      return;
    }
    final p = await SharedPreferences.getInstance();
    await p.setString('${_key}_url', value);
    await p.remove('${_key}_path');
    if (mounted) setState(() { _savedUrl = value; _path = null; });
  }
  Future<void> _saveFrame(Color color) async {
    final p = await SharedPreferences.getInstance();
    await p.setInt('${_key}_frame', color.toARGB32());
    if (mounted) setState(() => _frame = color.toARGB32());
  }
  Future<void> _clearImage() async {
    final p = await SharedPreferences.getInstance();
    await p.remove('${_key}_path');
    await p.remove('${_key}_url');
    if (mounted) setState(() { _path = null; _savedUrl = null; _url.clear(); });
  }
  @override
  Widget build(BuildContext context) {
    if (_busy) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    final selected = Color(_frame ?? widget.fallbackColor.toARGB32());
    return Scaffold(
      appBar: AppBar(title: Text('Customize ${widget.label}')),
      body: ListView(padding: const EdgeInsets.all(18), children: [
        Center(child: Container(width: 126, height: 126,
          decoration: BoxDecoration(color: _panel2, border: Border.all(color: selected, width: 5),
            boxShadow: [BoxShadow(color: selected.withValues(alpha: .3), blurRadius: 16)]),
          child: ClipRect(child: _path != null
            ? Image.file(File(_path!), fit: BoxFit.cover, errorBuilder: (_, __, ___) => const Icon(Icons.person, size: 60))
            : (_savedUrl?.isNotEmpty == true
              ? Image.network(_savedUrl!, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const Icon(Icons.person, size: 60))
              : const Icon(Icons.person, size: 60))))),
        const SizedBox(height: 22),
        const Text('Profile picture', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
        const SizedBox(height: 8),
        FilledButton.icon(onPressed: _pickGallery, icon: const Icon(Icons.photo_library), label: const Text('Choose from gallery')),
        const SizedBox(height: 12),
        TextField(controller: _url, keyboardType: TextInputType.url,
          decoration: const InputDecoration(labelText: 'Image URL', hintText: 'https://example.com/photo.jpg', border: OutlineInputBorder())),
        const SizedBox(height: 8),
        OutlinedButton.icon(onPressed: _saveUrl, icon: const Icon(Icons.link), label: const Text('Use image URL')),
        TextButton(onPressed: _clearImage, child: const Text('Remove picture')),
        const Divider(height: 32),
        const Text('Class frame', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
        const SizedBox(height: 10),
        Wrap(spacing: 9, runSpacing: 9, children: _frames.entries.map((entry) =>
          ChoiceChip(label: Text(entry.key), selected: selected.toARGB32() == entry.value.toARGB32(),
            onSelected: (_) => _saveFrame(entry.value))).toList()),
        const SizedBox(height: 18),
        const Text('You can change this at any time. Sender and receiver profiles are saved separately.',
          style: TextStyle(color: Colors.white60)),
      ]),
    );
  }
}

class InboxPage extends StatefulWidget {
  const InboxPage({super.key});
  @override
  State<InboxPage> createState() => _InboxPageState();
}
class _InboxPageState extends State<InboxPage> with WidgetsBindingObserver {
  final _sms = SmsService();
  List<SmsThread> _threads = [];
  bool _loading = true;
  bool _needsDefault = false;
  String? _error;
  int _tab = 0;
  @override
  void initState() { super.initState(); WidgetsBinding.instance.addObserver(this); _load(); }
  @override
  void dispose() { WidgetsBinding.instance.removeObserver(this); super.dispose(); }
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) { if (state == AppLifecycleState.resumed) _load(showLoading: false); }
  Future<void> _load({bool showLoading = true}) async {
    if (showLoading && mounted) setState(() { _loading = true; _error = null; });
    try {
      final isDefault = await _sms.isDefaultSmsApp();
      if (!isDefault) {
        if (mounted) setState(() {
          _needsDefault = true;
          _threads = [];
          _loading = false;
          _error = null;
        });
        return;
      }
      if (mounted) setState(() => _needsDefault = false);
      final value = await _sms.getThreads();
      if (mounted) setState(() { _threads = value; _loading = false; _error = null; });
    } catch (e) {
      if (mounted) setState(() { _error = e.toString(); _loading = false; });
    }
  }
  Future<void> _makeDefault() async {
    try {
      final accepted = await _sms.requestDefaultSmsRole();
      if (!accepted) {
        if (mounted) setState(() {
          _needsDefault = true;
          _loading = false;
          _error = null;
        });
        return;
      }
      await _sms.requestContactsPermission();
      await _load();
    } catch (e) {
      if (mounted) setState(() { _error = e.toString(); _loading = false; });
    }
  }
  Future<void> _openThread(SmsThread thread) async {
    try {
      final messages = await _sms.getMessages(thread.threadId);
      if (!mounted) return;
      await Navigator.push(context, MaterialPageRoute(builder: (_) =>
        ConversationPage(thread: thread, initialMessages: messages, sms: _sms)));
      _load();
    } catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e'))); }
  }
  @override
  Widget build(BuildContext context) => Scaffold(
    body: _Backdrop(child: SafeArea(child: Column(children: [
      Padding(padding: const EdgeInsets.fromLTRB(9, 8, 9, 10), child: _Frame(
        color: const Color(0xFF1B1C4F), border: _lav,
        padding: const EdgeInsets.fromLTRB(10, 8, 4, 8),
        child: Row(children: [
          const _SlimeMark(), const SizedBox(width: 8),
          Expanded(child: Text(const ['Chats', 'Contacts', 'Groups', 'Settings'][_tab],
            style: const TextStyle(fontSize: 40, height: .94, fontWeight: FontWeight.w900, color: Colors.white))),
          IconButton(tooltip: 'Refresh', onPressed: _load, icon: const Icon(Icons.search, size: 36, color: _lav)),
          PopupMenuButton<String>(
            tooltip: 'More',
            color: _panel2,
            icon: const Icon(Icons.more_vert, size: 32, color: _lav),
            onSelected: (v) {
              if (v == 'new') {
                showDialog(context: context, builder: (_) => _NewMessageDialog(sms: _sms, onSent: _load));
              } else if (v == 'default') {
                _makeDefault();
              } else {
                _load();
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'new', child: Text('New message')),
              PopupMenuItem(value: 'default', child: Text('Set as default SMS app')),
              PopupMenuItem(value: 'refresh', child: Text('Refresh')),
            ],
          ),
        ]),
      )),
      if (_tab != 3) Padding(padding: const EdgeInsets.fromLTRB(12, 0, 12, 6), child: Row(children: [
        _TabChip(label: 'Chats', icon: Icons.chat_bubble, selected: _tab == 0, onTap: () => setState(() => _tab = 0)),
        const SizedBox(width: 8),
        _TabChip(label: 'Contacts', icon: Icons.people, selected: _tab == 1, onTap: () => setState(() => _tab = 1)),
        const SizedBox(width: 8),
        _TabChip(label: 'Groups', icon: Icons.people, selected: _tab == 2, onTap: () => setState(() => _tab = 2)),
      ])),
      if (_error != null) Padding(padding: const EdgeInsets.all(8), child: Text(_error!, style: const TextStyle(color: Colors.redAccent))),
      Expanded(child: _body()),
      _BottomNav(index: _tab, onTap: (i) => setState(() => _tab = i)),
    ]))),
  );
  Widget _body() {
    if (_tab == 0) return _inbox();
    if (_tab == 3) return _settings();
    return Center(child: Text(_tab == 1 ? 'Contacts will appear here' : 'Group messaging is not available yet',
      style: const TextStyle(color: Colors.white70)));
  }
  Widget _settings() => ListView(padding: const EdgeInsets.all(14), children: [
    _Frame(color: _panel, border: _lav, padding: const EdgeInsets.all(14), child: Column(
      crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Default SMS app', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
        const SizedBox(height: 6),
        Text(_needsDefault ? 'Slime Messenger is not your default SMS app yet.' : 'Slime Messenger is your default SMS app.',
          style: const TextStyle(color: _lavText)),
        const SizedBox(height: 10),
        FilledButton(onPressed: _makeDefault, style: FilledButton.styleFrom(backgroundColor: _activePurple),
          child: const Text('Set as default SMS app')),
      ])),
    const SizedBox(height: 12),
    InkWell(
      onTap: () => Navigator.push(context, MaterialPageRoute(
        builder: (_) => const _AvatarEditor(id: 'sender', label: 'You', fallbackColor: _pink))),
      child: _Frame(color: _panel, border: _lav, padding: const EdgeInsets.all(14), child: const Row(children: [
        Icon(Icons.face, color: _lav), SizedBox(width: 12),
        Expanded(child: Text('Customize your profile picture and frame', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700))),
        Icon(Icons.chevron_right, color: _lav),
      ])),
    ),
  ]);
  Widget _inbox() {
    if (_loading) return const Center(child: CircularProgressIndicator(color: _purple));
    if (_needsDefault) return Center(child: Padding(
      padding: const EdgeInsets.all(26),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.sms_outlined, size: 52, color: _lav),
        const SizedBox(height: 16),
        const Text('One quick setup step', textAlign: TextAlign.center,
          style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800, color: Colors.white)),
        const SizedBox(height: 9),
        const Text('Android requires Slime Messenger to be your default SMS app before it can show or send your text messages.',
          textAlign: TextAlign.center, style: TextStyle(color: Colors.white60, height: 1.4)),
        const SizedBox(height: 20),
        FilledButton.icon(onPressed: _makeDefault, style: FilledButton.styleFrom(backgroundColor: _activePurple),
          icon: const Icon(Icons.check_circle_outline), label: const Text('Set as default SMS app')),
      ]),
    ));
    if (_threads.isEmpty) return RefreshIndicator(onRefresh: _load, child: ListView(children: const [
      SizedBox(height: 100), Center(child: Text('No SMS conversations yet', style: TextStyle(color: Colors.white60))),
    ]));
    return RefreshIndicator(onRefresh: _load, child: ListView.builder(
      padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
      itemCount: _threads.length,
      itemBuilder: (context, i) {
        final t = _threads[i];
        final colors = [_cyan, const Color(0xFFB28BFF), const Color(0xFFFF777E), const Color(0xFFFFD078), const Color(0xFF62D9A5), _pink];
        final accent = colors[i % colors.length];
        final selected = i == 0;
        final row = Row(children: [
          _Portrait(label: t.displayName, color: accent, size: 72),
          const SizedBox(width: 14),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(t.displayName, maxLines: 1, overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800, color: Colors.white)),
            const SizedBox(height: 4),
            Text(t.snippet, maxLines: 1, overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: _lavText, fontSize: 16.5)),
          ])),
          const SizedBox(width: 8),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text(t.date > 0 ? _smsTimeLabel(t.date) : '', style: const TextStyle(color: _lavText, fontSize: 14.5)),
            const SizedBox(height: 8),
            t.unread > 0
              ? Container(
                  constraints: const BoxConstraints(minWidth: 30),
                  height: 30,
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  decoration: BoxDecoration(color: const Color(0xFFE5242B),
                    borderRadius: BorderRadius.circular(15), border: Border.all(color: Colors.white54, width: 1.5)),
                  child: Text(t.unread > 99 ? '99+' : '${t.unread}',
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16)),
                )
              : const SizedBox(height: 30),
          ]),
        ]);
        return InkWell(
          onTap: () => _openThread(t),
          child: selected
            ? Padding(padding: const EdgeInsets.symmetric(vertical: 2),
                child: _Frame(color: const Color(0xFF4A2AA8), border: _lav,
                  padding: const EdgeInsets.fromLTRB(8, 8, 12, 8), child: row))
            : Container(
                padding: const EdgeInsets.fromLTRB(8, 8, 12, 8),
                decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Color(0x33A9A2FF), width: 1))),
                child: row),
        );
      },
    ));
  }

}

class _SlimeMark extends StatelessWidget {
  const _SlimeMark();
  @override
  Widget build(BuildContext context) => SizedBox(
    width: 78, height: 78,
    child: CustomPaint(painter: _PixelMessengerSlime()),
  );
}

class _PixelMessengerSlime extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 64;
    canvas.save();
    canvas.scale(scale);
    void pixels(Color color, List<Rect> blocks) {
      final paint = Paint()..color = color;
      for (final block in blocks) {
        canvas.drawRect(block, paint);
      }
    }

    // Compact pixel-art messenger slime, wizard cap, and sealed letter.
    pixels(const Color(0xFF5CCCF0), [
      const Rect.fromLTWH(16, 27, 32, 5),
      const Rect.fromLTWH(11, 32, 42, 7),
      const Rect.fromLTWH(8, 39, 48, 7),
      const Rect.fromLTWH(12, 46, 40, 6),
      const Rect.fromLTWH(20, 52, 24, 4),
    ]);
    pixels(const Color(0xFFB99AFF), [
      const Rect.fromLTWH(26, 7, 12, 5),
      const Rect.fromLTWH(21, 12, 22, 5),
      const Rect.fromLTWH(17, 17, 30, 5),
      const Rect.fromLTWH(13, 22, 38, 5),
      const Rect.fromLTWH(9, 26, 9, 4),
    ]);
    pixels(const Color(0xFFEEE9FF), [
      const Rect.fromLTWH(41, 35, 15, 12),
      const Rect.fromLTWH(45, 31, 7, 4),
    ]);
    pixels(const Color(0xFF7A4BCB), [
      const Rect.fromLTWH(46, 39, 5, 5),
    ]);
    pixels(const Color(0xFF17214B), [
      const Rect.fromLTWH(21, 37, 4, 5),
      const Rect.fromLTWH(39, 37, 4, 5),
    ]);
    pixels(const Color(0xFFFFFFFF), [
      const Rect.fromLTWH(22, 37, 2, 2),
      const Rect.fromLTWH(40, 37, 2, 2),
    ]);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _PixelMessengerSlime oldDelegate) => false;
}
class _TabChip extends StatelessWidget {
  const _TabChip({required this.label, required this.icon, required this.selected, required this.onTap});
  final String label; final IconData icon; final bool selected; final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Expanded(child: GestureDetector(onTap: onTap,
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
      decoration: BoxDecoration(
        color: selected ? _activePurple : const Color(0xFF25276A),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: selected ? _lav : const Color(0xFF4B4D9A), width: 2.4),
      ),
      child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        Icon(icon, size: 24, color: selected ? Colors.white : _lav), const SizedBox(width: 6),
        Flexible(child: Text(label, overflow: TextOverflow.ellipsis,
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17, color: selected ? Colors.white : _lav))),
      ]))));
}
class _BottomNav extends StatelessWidget {
  const _BottomNav({required this.index, required this.onTap});
  final int index; final ValueChanged<int> onTap;
  static const _items = [
    (Icons.chat_bubble, 'Chats'), (Icons.people, 'Contacts'),
    (Icons.diamond_outlined, 'Groups'), (Icons.settings, 'Settings'),
  ];
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
    child: _Frame(color: const Color(0xFF1B1C4F), border: _lav,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
      child: Row(children: [
        for (var i = 0; i < _items.length; i++) Expanded(child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => onTap(i),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 6),
            decoration: i == index ? BoxDecoration(color: _activePurple,
              borderRadius: BorderRadius.circular(12), border: Border.all(color: _lav, width: 2.4)) : null,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Icon(_items[i].$1, size: 34, color: i == index ? Colors.white : _lav),
              const SizedBox(height: 2),
              Text(_items[i].$2, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600,
                color: i == index ? Colors.white : _lav)),
            ]),
          ),
        )),
      ])),
  );
}
class _Backdrop extends StatelessWidget {
  const _Backdrop({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(gradient: LinearGradient(
      begin: Alignment.topCenter, end: Alignment.bottomCenter,
      colors: [Color(0xFF282A6C), Color(0xFF1B1C4B)])),
    child: CustomPaint(painter: _PixelNoisePainter(), child: child),
  );
}
class _PixelNoisePainter extends CustomPainter {
  const _PixelNoisePainter();
  @override
  void paint(Canvas canvas, Size size) {
    // Deterministic scatter of faint pixel squares for the textured backdrop.
    var seed = 7;
    int next() { seed = (seed * 1103515245 + 12345) & 0x7fffffff; return seed; }
    const cell = 14.0;
    final cols = (size.width / cell).ceil();
    final rows = (size.height / cell).ceil();
    final count = (cols * rows * .06).round();
    for (var n = 0; n < count; n++) {
      final x = (next() % cols) * cell;
      final y = (next() % rows) * cell;
      final w = cell * (1 + next() % 2);
      final a = 0.025 + (next() % 5) * 0.012;
      canvas.drawRect(Rect.fromLTWH(x, y, w, cell), Paint()..color = Colors.white.withValues(alpha: a));
    }
  }
  @override
  bool shouldRepaint(covariant _PixelNoisePainter old) => false;
}
class _NewMessageDialog extends StatefulWidget {
  const _NewMessageDialog({required this.sms, required this.onSent});
  final SmsService sms; final VoidCallback onSent;
  @override
  State<_NewMessageDialog> createState() => _NewMessageDialogState();
}
class _NewMessageDialogState extends State<_NewMessageDialog> {
  final _to = TextEditingController(); final _body = TextEditingController(); bool _busy = false;
  @override
  void dispose() { _to.dispose(); _body.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => AlertDialog(
    backgroundColor: _panel,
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
  final SmsThread thread; final List<SmsMessage> initialMessages; final SmsService sms;
  @override
  State<ConversationPage> createState() => _ConversationPageState();
}
class _ConversationPageState extends State<ConversationPage> with WidgetsBindingObserver {
  late List<SmsMessage> _messages = widget.initialMessages;
  final _text = TextEditingController(); bool _sending = false; bool _attachments = false;
  @override
  void initState() { super.initState(); WidgetsBinding.instance.addObserver(this); }
  @override
  void dispose() { WidgetsBinding.instance.removeObserver(this); _text.dispose(); super.dispose(); }
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) { if (state == AppLifecycleState.resumed) _refreshMessages(); }
  Future<void> _refreshMessages() async { try { final updated = await widget.sms.getMessages(widget.thread.threadId); if (mounted) setState(() => _messages = updated); } catch (_) { /* Keep the last visible messages if refresh is temporarily unavailable. */ } }
  void _notReady(String feature) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$feature is not implemented yet.')));
  Future<void> _send() async {
    final body = _text.text.trim(); if (body.isEmpty || _sending) return;
    setState(() => _sending = true);
    try {
      await widget.sms.sendSms(widget.thread.address, body);
      _text.clear();
      final updated = await widget.sms.getMessages(widget.thread.threadId);
      if (mounted) setState(() => _messages = updated);
    } catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e'))); }
    finally { if (mounted) setState(() => _sending = false); }
  }
  @override
  Widget build(BuildContext context) => Scaffold(
    body: _Backdrop(child: SafeArea(child: Column(children: [
      _chatHeader(),
      Expanded(child: _messages.isEmpty
        ? const Center(child: Text('Say hello to start the conversation'))
        : ListView.builder(
          padding: const EdgeInsets.fromLTRB(9, 12, 9, 8),
          itemCount: _messages.isEmpty ? 0 : _messages.length * 2 - 1,
          itemBuilder: (_, index) {
            if (index.isOdd) {
              final next = _messages[index ~/ 2 + 1];
              return Center(
                child: CustomPaint(
                  painter: _MessageSpine(color: next.sentByMe ? const Color(0xFF9A4FE0) : const Color(0xFF5E6CF0)),
                  child: const SizedBox(height: 34, width: 112),
                ),
              );
            }
            final m = _messages[index ~/ 2];
            final mine = m.sentByMe;
            final accent = mine ? const Color(0xFFFF6FE8) : const Color(0xFF7B9BFF);
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
                if (!mine) Padding(padding: const EdgeInsets.only(right: 4),
                  child: _Portrait(label: widget.thread.displayName, color: _cyan, size: 66)),
                Expanded(child: Align(
                  alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * .66),
                    child: IntrinsicWidth(
                      child: _MessageBubble(
                        color: mine ? const Color(0xFF7A2CA8) : const Color(0xFF263A8E),
                        border: accent, outgoing: mine,
                        child: Padding(
                          padding: EdgeInsets.fromLTRB(mine ? 24 : 28, 11, mine ? 30 : 24, 11),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(m.body, softWrap: true,
                                style: const TextStyle(fontSize: 19, height: 1.25, color: Colors.white, fontWeight: FontWeight.w500)),
                              const SizedBox(height: 4),
                              Text(_smsTimeLabel(m.date),
                                style: const TextStyle(fontSize: 13.5, color: Color(0xFFD4D4F6))),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                )),
                if (mine) Padding(padding: const EdgeInsets.only(left: 4),
                  child: _Portrait(label: 'You', color: _pink, size: 66)),
              ]),
            );
          },
        )),
      _composer(),
    ]))),
  );
  Widget _chatHeader() => Padding(padding: const EdgeInsets.fromLTRB(9, 8, 9, 8), child: _Frame(
    color: const Color(0xFF1B1C4F), border: _lav,
    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 7),
    child: Row(children: [
      IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.arrow_back_ios_new, size: 30, color: _purple)),
      _Portrait(label: widget.thread.displayName, size: 70),
      const SizedBox(width: 12),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(widget.thread.displayName, maxLines: 1, overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 30, color: Colors.white)),
        Row(children: [
          Container(width: 16, height: 16, decoration: const BoxDecoration(color: Color(0xFF2EE05A), shape: BoxShape.circle,
            boxShadow: [BoxShadow(color: Color(0x662EE05A), blurRadius: 6)])),
          const SizedBox(width: 8),
          const Text('SMS conversation', style: TextStyle(color: Color(0xFF2EE05A), fontSize: 17, fontWeight: FontWeight.w600)),
        ]),
      ])),
      IconButton(onPressed: () => _notReady('Call'), icon: const Icon(Icons.call, size: 32, color: _lav)),
      IconButton(onPressed: () => _notReady('Conversation options'), icon: const Icon(Icons.more_vert, size: 30, color: _lav)),
    ])));
  Widget _composer() => Column(mainAxisSize: MainAxisSize.min, children: [
    Padding(padding: const EdgeInsets.fromLTRB(9, 6, 9, 8), child: _Frame(
      color: const Color(0xFF1B1C4F), border: _lav,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      child: Row(children: [
        IconButton(onPressed: () => setState(() => _attachments = !_attachments), icon: const Icon(Icons.attach_file, color: _lav, size: 34)),
        Expanded(child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
          decoration: BoxDecoration(color: const Color(0xFF202258), borderRadius: BorderRadius.circular(26),
            border: Border.all(color: _purple, width: 2.2)),
          child: Row(children: [
            Expanded(child: TextField(controller: _text, minLines: 1, maxLines: 4, style: const TextStyle(fontSize: 18),
              decoration: const InputDecoration(hintText: 'Type a message...', hintStyle: TextStyle(color: _lavText),
                border: InputBorder.none, isDense: true, contentPadding: EdgeInsets.symmetric(vertical: 12)))),
            GestureDetector(onTap: () => _notReady('Emoji picker'),
              child: const Icon(Icons.sentiment_satisfied_alt_outlined, color: Colors.white, size: 38)),
          ]),
        )),
        const SizedBox(width: 8),
        GestureDetector(
          onTap: _sending ? null : _send,
          child: Container(width: 58, height: 58,
            decoration: BoxDecoration(color: const Color(0xFF7B3FE4), borderRadius: BorderRadius.circular(10),
              border: Border.all(color: _lav, width: 2.4)),
            child: const Icon(Icons.send, color: Colors.white, size: 30)),
        ),
      ]))),
    if (_attachments) _Frame(color: const Color(0xFF0D1228), border: _purple,
      padding: const EdgeInsets.all(8), child: GridView.count(
        crossAxisCount: 4, shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
        childAspectRatio: 1.12, mainAxisSpacing: 6, crossAxisSpacing: 6,
        children: [
          _Attachment(icon: Icons.photo, label: 'Gallery', onTap: () => _notReady('Gallery')),
          _Attachment(icon: Icons.camera_alt, label: 'Camera', onTap: () => _notReady('Camera')),
          _Attachment(icon: Icons.gif_box, label: 'GIF', onTap: () => _notReady('GIF')),
          _Attachment(icon: Icons.play_arrow, label: 'Video', onTap: () => _notReady('Video')),
          _Attachment(icon: Icons.mic, label: 'Voice', onTap: () => _notReady('Voice')),
          _Attachment(icon: Icons.description, label: 'File', onTap: () => _notReady('File')),
          _Attachment(icon: Icons.location_on, label: 'Location', onTap: () => _notReady('Location')),
          _Attachment(icon: Icons.more_horiz, label: 'More', onTap: () => _notReady('More attachments')),
        ],
      )),
  ]);
}


class _MessageBubble extends StatelessWidget {
  const _MessageBubble({required this.color, required this.border, required this.outgoing, required this.child});
  final Color color;
  final Color border;
  final bool outgoing;
  final Widget child;
  @override
  Widget build(BuildContext context) => CustomPaint(
    foregroundPainter: _MessageBubbleBorder(border, outgoing),
    child: ClipPath(
      clipper: _MessageBubbleClipper(outgoing),
      child: DecoratedBox(
        decoration: BoxDecoration(gradient: LinearGradient(
          begin: Alignment.topLeft, end: Alignment.bottomRight,
          colors: [Color.lerp(color, Colors.white, .08)!, color])),
        child: child,
      ),
    ),
  );
}
class _MessageBubbleClipper extends CustomClipper<Path> {
  _MessageBubbleClipper(this.outgoing);
  final bool outgoing;
  @override
  Path getClip(Size s) {
    // Slanted parallelogram body with a small pointer toward the avatar.
    const k = 14.0; // slant
    const t = 9.0;  // pointer depth
    final w = s.width, h = s.height;
    final p = Path();
    if (outgoing) {
      p.moveTo(k, 0); p.lineTo(w - t, 0); p.lineTo(w - t, h * .34);
      p.lineTo(w, h * .5); p.lineTo(w - t, h * .66); p.lineTo(w - t, h);
      p.lineTo(0, h); p.close();
    } else {
      p.moveTo(t + k, 0); p.lineTo(w, 0); p.lineTo(w - k, h); p.lineTo(t, h);
      p.lineTo(t, h * .66); p.lineTo(0, h * .5); p.lineTo(t, h * .34); p.close();
    }
    return p;
  }
  @override
  bool shouldReclip(covariant _MessageBubbleClipper old) => old.outgoing != outgoing;
}
class _MessageBubbleBorder extends CustomPainter {
  _MessageBubbleBorder(this.color, this.outgoing);
  final Color color;
  final bool outgoing;
  @override
  void paint(Canvas canvas, Size s) {
    final path = _MessageBubbleClipper(outgoing).getClip(s);
    canvas.drawPath(path, Paint()..color=color..style=PaintingStyle.stroke..strokeWidth=3);
    final shine = Paint()..color=Color.lerp(color,Colors.white,.42)!..strokeWidth=1.1..style=PaintingStyle.stroke;
    canvas.drawPath(path,shine);
  }
  @override
  bool shouldRepaint(covariant _MessageBubbleBorder old) => old.color != color || old.outgoing != outgoing;
}

class _Attachment extends StatelessWidget {
  const _Attachment({required this.icon, required this.label, required this.onTap});
  final IconData icon; final String label; final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => InkWell(onTap: onTap, child: _Frame(color: const Color(0xFF151A3A), border: _purple,
    padding: const EdgeInsets.all(4), child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      Icon(icon, color: _cyan, size: 25), const SizedBox(height: 3),
      Text(label, style: const TextStyle(fontSize: 10, color: Colors.white)),
    ])));
}
class _MessageSpine extends CustomPainter {
  _MessageSpine({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    // Blocky lightning-bolt connector linking alternating message groups.
    final w = size.width, h = size.height;
    final path = Path()
      ..moveTo(w * .12, 0)
      ..lineTo(w * .72, h * .42)
      ..lineTo(w * .30, h * .58)
      ..lineTo(w * .88, h);
    final glow = Paint()
      ..color = color.withValues(alpha: .25)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 16
      ..strokeJoin = StrokeJoin.miter
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5);
    final body = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 9
      ..strokeJoin = StrokeJoin.miter
      ..strokeCap = StrokeCap.square;
    final highlight = Paint()
      ..color = Color.lerp(color, Colors.white, .4)!
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeJoin = StrokeJoin.miter
      ..strokeCap = StrokeCap.square;
    canvas.drawPath(path, glow);
    canvas.drawPath(path, body);
    canvas.drawPath(path, highlight);
  }

  @override
  bool shouldRepaint(covariant _MessageSpine oldDelegate) => oldDelegate.color != color;
}
String _smsTimeLabel(int timestamp) {
  if (timestamp <= 0) return '';
  final millis = timestamp < 1000000000000 ? timestamp * 1000 : timestamp;
  final date = DateTime.fromMillisecondsSinceEpoch(millis).toLocal();
  final hour = date.hour % 12 == 0 ? 12 : date.hour % 12;
  return '$hour:${date.minute.toString().padLeft(2, '0')} ${date.hour >= 12 ? 'PM' : 'AM'}';
}
