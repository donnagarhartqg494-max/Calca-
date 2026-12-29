import 'dart:math' as math;
import 'package:flutter/material.dart' hide Ink;
import 'package:digital_ink_recognition_mlkit/digital_ink_recognition_mlkit.dart';

const _cyan = Color(0xFF35D6E8);
const _bg = Color(0xFF080D13);
const _panel = Color(0xFF111A24);

class HandwritingPage extends StatefulWidget {
  const HandwritingPage({super.key});
  @override
  State<HandwritingPage> createState() => _HandwritingPageState();
}

class _HandwritingPageState extends State<HandwritingPage> {
  final List<List<Offset>> _strokes = [];
  List<Offset>? _active;
  final _expression = TextEditingController();
  DigitalInkRecognizer? _recognizer;
  Size _area = Size.zero;
  bool _ready = false;
  bool _busy = false;
  String _status = 'Загружаю модель распознавания…';
  String _answer = '';
  List<String> _alternatives = [];

  @override
  void initState() { super.initState(); _initRecognizer(); }

  Future<void> _initRecognizer() async {
    try {
      final recognizer = DigitalInkRecognizer(languageCode: 'en');
      _recognizer = recognizer;
      final ready = await recognizer.ensureModel();
      if (!mounted) return;
      setState(() {
        _ready = ready;
        _status = ready ? 'Пиши пример пальцем или стилусом' : 'Не удалось загрузить модель. Проверь интернет.';
      });
    } catch (_) {
      if (mounted) setState(() => _status = 'Ошибка загрузки модели. Проверь интернет и перезапусти экран.');
    }
  }

  @override
  void dispose() { _expression.dispose(); _recognizer?.close(); super.dispose(); }

  void _start(Offset p) { setState(() { _active = [p]; _strokes.add(_active!); }); }
  void _move(Offset p) { if (_active != null) setState(() => _active!.add(p)); }
  void _end() { _active = null; }

  void _clear() {
    setState(() { _strokes.clear(); _active = null; _expression.clear(); _answer = ''; _alternatives = []; _status = 'Поле очищено'; });
  }

  Future<void> _recognize() async {
    if (!_ready || _recognizer == null || _strokes.isEmpty || _busy) return;
    setState(() { _busy = true; _status = 'Распознаю…'; });
    try {
      final ink = Ink();
      var timestamp = DateTime.now().millisecondsSinceEpoch;
      ink.strokes = _strokes.map((points) {
        final stroke = Stroke();
        stroke.points = points.map((p) => StrokePoint(x: p.dx, y: p.dy, t: timestamp++)).toList();
        return stroke;
      }).toList();
      final context = DigitalInkRecognitionContext(
        writingArea: WritingArea(width: math.max(1, _area.width), height: math.max(1, _area.height)),
      );
      final candidates = await _recognizer!.recognize(ink, context: context);
      if (!mounted) return;
      if (candidates.isEmpty) {
        setState(() {
          _alternatives = [];
          _status = 'Не распознано. Попробуй написать крупнее и разборчивее.';
        });
      } else {
        final options = candidates
            .map((candidate) => _normalize(candidate.text))
            .where((text) => text.isNotEmpty)
            .toSet()
            .take(5)
            .toList();
        setState(() {
          _alternatives = options;
          _expression.text = options.first;
          _answer = '';
          _status = options.length > 1
              ? 'Выбери правильный вариант или исправь его вручную.'
              : 'Проверь выражение — его можно исправить вручную.';
        });
      }
    } catch (_) {
      if (mounted) setState(() => _status = 'Не удалось распознать запись. Попробуй ещё раз.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _normalize(String s) => s
      .replaceAll('×', '*').replaceAll('x', '*').replaceAll('X', '*')
      .replaceAll('÷', '/').replaceAll('−', '-').replaceAll('–', '-')
      .replaceAll(',', '.').replaceAll(' ', '').replaceAll('=', '');

  void _solve() {
    try {
      final value = _Parser(_normalize(_expression.text)).parse();
      final output = value == value.roundToDouble()
          ? value.toStringAsFixed(0)
          : value.toStringAsPrecision(10).replaceFirst(RegExp(r'\.?0+$'), '');
      setState(() { _answer = output; _status = 'Готово'; });
    } catch (_) {
      setState(() { _answer = ''; _status = 'Проверь числа и знаки действий.'; });
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: _bg,
    appBar: AppBar(backgroundColor: _bg, title: const Text('Решить от руки')),
    body: SafeArea(child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(_status, style: const TextStyle(color: Colors.white60)),
        const SizedBox(height: 12),
        Expanded(child: LayoutBuilder(builder: (context, c) {
          _area = Size(c.maxWidth, c.maxHeight);
          return Container(
            decoration: BoxDecoration(color: _panel, borderRadius: BorderRadius.circular(22), border: Border.all(color: const Color(0xFF263746))),
            clipBehavior: Clip.antiAlias,
            child: Stack(children: [
              Positioned.fill(child: CustomPaint(painter: _StrokePainter(_strokes))),
              Positioned.fill(child: Listener(
                behavior: HitTestBehavior.opaque,
                onPointerDown: (e) => _start(e.localPosition),
                onPointerMove: (e) => _move(e.localPosition),
                onPointerUp: (_) => _end(),
                onPointerCancel: (_) => _end(),
                child: const SizedBox.expand(),
              )),
              if (_strokes.isEmpty) const Center(child: IgnorePointer(child: Text('Напиши, например: 125 × 8 =', style: TextStyle(color: Colors.white24, fontSize: 20)))),
            ]),
          );
        })),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(child: OutlinedButton.icon(onPressed: _clear, icon: const Icon(Icons.delete_outline), label: const Text('Очистить'))),
          const SizedBox(width: 10),
          Expanded(child: FilledButton.icon(onPressed: _ready && !_busy ? _recognize : null, icon: const Icon(Icons.gesture), label: Text(_busy ? 'Распознаю…' : 'Распознать'), style: FilledButton.styleFrom(backgroundColor: _cyan, foregroundColor: _bg))),
        ]),
        const SizedBox(height: 12),
        TextField(
          controller: _expression,
          onChanged: (_) => setState(() => _answer = ''),
          style: const TextStyle(color: Colors.white, fontSize: 22),
          decoration: InputDecoration(labelText: 'Распознанное выражение', labelStyle: const TextStyle(color: Colors.white54), filled: true, fillColor: _panel, border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none)),
        ),
        if (_alternatives.length > 1) ...[
          const SizedBox(height: 8),
          const Align(
            alignment: Alignment.centerLeft,
            child: Text('Другие варианты распознавания', style: TextStyle(color: Colors.white54, fontSize: 12)),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: _alternatives.map((option) => ChoiceChip(
              label: Text(option, style: TextStyle(color: _expression.text == option ? _bg : Colors.white)),
              selected: _expression.text == option,
              selectedColor: _cyan,
              backgroundColor: _panel,
              onSelected: (_) => setState(() {
                _expression.text = option;
                _answer = '';
              }),
            )).toList(),
          ),
        ],
        const SizedBox(height: 10),
        SizedBox(height: 52, child: FilledButton(onPressed: _expression.text.trim().isEmpty ? null : _solve, style: FilledButton.styleFrom(backgroundColor: _cyan, foregroundColor: _bg), child: const Text('РЕШИТЬ'))),
        if (_answer.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 12), child: Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: _panel, borderRadius: BorderRadius.circular(16)), child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [const Text('Ответ', style: TextStyle(color: Colors.white60)), Text(_answer, style: const TextStyle(color: _cyan, fontSize: 28, fontWeight: FontWeight.bold))]))),
      ]),
    )),
  );
}

class _StrokePainter extends CustomPainter {
  final List<List<Offset>> strokes;
  _StrokePainter(this.strokes);
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = _cyan..strokeWidth = 5..strokeCap = StrokeCap.round..strokeJoin = StrokeJoin.round..style = PaintingStyle.stroke;
    for (final points in strokes) {
      if (points.length == 1) { canvas.drawCircle(points.first, 2.5, paint..style = PaintingStyle.fill); paint.style = PaintingStyle.stroke; }
      if (points.length > 1) {
        final path = Path()..moveTo(points.first.dx, points.first.dy);
        for (final p in points.skip(1)) { path.lineTo(p.dx, p.dy); }
        canvas.drawPath(path, paint);
      }
    }
  }
  @override
  bool shouldRepaint(covariant _StrokePainter oldDelegate) => true;
}

class _Parser {
  final String s; int i = 0; _Parser(this.s);
  double parse() { if (s.isEmpty) throw const FormatException(); final v = _expr(); if (i != s.length) throw const FormatException(); return v; }
  double _expr() { var v = _term(); while (i < s.length && (s[i] == '+' || s[i] == '-')) { final op = s[i++]; final r = _term(); v = op == '+' ? v + r : v - r; } return v; }
  double _term() { var v = _factor(); while (i < s.length && (s[i] == '*' || s[i] == '/')) { final op = s[i++]; final r = _factor(); if (op == '/' && r == 0) throw const FormatException(); v = op == '*' ? v * r : v / r; } return v; }
  double _factor() {
    if (i >= s.length) throw const FormatException();
    if (s[i] == '+' || s[i] == '-') { final op = s[i++]; final v = _factor(); return op == '-' ? -v : v; }
    if (s[i] == '(') { i++; final v = _expr(); if (i >= s.length || s[i++] != ')') throw const FormatException(); return v; }
    final start = i; var dots = 0;
    while (i < s.length) { final c = s[i]; if (c == '.') { if (++dots > 1) break; i++; } else if (c.codeUnitAt(0) >= 48 && c.codeUnitAt(0) <= 57) { i++; } else { break; } }
    if (start == i) throw const FormatException();
    final n = double.tryParse(s.substring(start, i)); if (n == null || !n.isFinite) throw const FormatException(); return n;
  }
}