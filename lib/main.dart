import 'package:flutter/material.dart';
import 'handwriting_page.dart';
import 'ai_page.dart';

void main() => runApp(const CalcaApp());

const cyan = Color(0xFF35D6E8);
const bg = Color(0xFF080D13);
const panel = Color(0xFF111A24);

class CalcaApp extends StatelessWidget {
  const CalcaApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'calca',
    debugShowCheckedModeBanner: false,
    theme: ThemeData.dark().copyWith(
      scaffoldBackgroundColor: bg,
      colorScheme: const ColorScheme.dark(primary: cyan, surface: panel),
    ),
    home: const CalculatorPage(),
  );
}

class CalculatorPage extends StatefulWidget {
  const CalculatorPage({super.key});
  @override
  State<CalculatorPage> createState() => _CalculatorPageState();
}

class _CalculatorPageState extends State<CalculatorPage> {
  String display = '0';
  String expression = '';
  double? stored;
  String? op;
  bool fresh = true;
  final List<String> history = [];

  String fmt(double n) {
    if (!n.isFinite) return 'Ошибка';
    if (n == n.roundToDouble()) return n.toStringAsFixed(0);
    return n.toStringAsPrecision(10).replaceFirst(RegExp(r'\.?0+$'), '');
  }

  void input(String value) {
    setState(() {
      if (fresh) {
        display = value == '.' ? '0.' : value;
        fresh = false;
      } else if (value == '.' && display.contains('.')) {
        return;
      } else {
        display = display == '0' && value != '.' ? value : display + value;
      }
    });
  }

  void operation(String value) {
    setState(() {
      stored = double.tryParse(display);
      op = value;
      expression = '$display $value';
      fresh = true;
    });
  }

  void equals() {
    if (op == null || stored == null) return;
    final a = stored!;
    final b = double.tryParse(display) ?? 0;
    late double result;
    switch (op) {
      case '+': result = a + b; break;
      case '−': result = a - b; break;
      case '×': result = a * b; break;
      case '÷':
        if (b == 0) {
          setState(() { display = 'Ошибка'; op = null; fresh = true; });
          return;
        }
        result = a / b;
        break;
      default: return;
    }
    final out = fmt(result);
    setState(() {
      history.insert(0, '$expression $b = $out');
      if (history.length > 30) history.removeLast();
      display = out;
      expression = '';
      stored = null;
      op = null;
      fresh = true;
    });
  }

  void press(String key) {
    if (key == 'AC') {
      setState(() { display = '0'; expression = ''; stored = null; op = null; fresh = true; });
    } else if (key == '⌫') {
      setState(() {
        display = display.length > 1 ? display.substring(0, display.length - 1) : '0';
        fresh = false;
      });
    } else if (key == '±') {
      setState(() {
        final n = double.tryParse(display);
        if (n != null) display = fmt(-n);
      });
    } else if (key == '%') {
      setState(() {
        final n = double.tryParse(display);
        if (n != null) display = fmt(n / 100);
      });
    } else if (['+', '−', '×', '÷'].contains(key)) {
      operation(key);
    } else if (key == '=') {
      equals();
    } else {
      input(key);
    }
  }

  Widget keyButton(String label, {int flex = 1, Color? color, Color? textColor}) {
    return Expanded(
      flex: flex,
      child: Padding(
        padding: const EdgeInsets.all(5),
        child: SizedBox(
          height: 66,
          child: Material(
            color: color ?? panel,
            borderRadius: BorderRadius.circular(20),
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () => press(label),
              child: Center(
                child: Text(label, style: TextStyle(
                  fontSize: 24, fontWeight: FontWeight.w600,
                  color: textColor ?? Colors.white,
                )),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void showHistory() {
    showModalBottomSheet(
      context: context,
      backgroundColor: panel,
      builder: (sheetContext) => SafeArea(
        child: SizedBox(
          height: 360,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              const Text('История вычислений', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              if (history.isEmpty) const Text('Пока нет вычислений', style: TextStyle(color: Colors.white54)),
              ...history.map((h) => ListTile(
                title: Text(h, style: const TextStyle(color: Colors.white70)),
                onTap: () {
                  final answer = h.split(' = ').last;
                  setState(() { display = answer; fresh = true; });
                  Navigator.pop(sheetContext);
                },
              )),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final rows = [
      ['AC', '±', '%', '÷'],
      ['7', '8', '9', '×'],
      ['4', '5', '6', '−'],
      ['1', '2', '3', '+'],
    ];
    return Scaffold(
      appBar: AppBar(
        backgroundColor: bg,
        title: const Text('calca', style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: 1.2)),
        actions: [
          IconButton(
            tooltip: 'DIAMY AI',
            icon: const Icon(Icons.auto_awesome_rounded, color: cyan),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const DiamyPage()),
            ),
          ),
          IconButton(
            tooltip: 'Решить от руки',
            icon: const Icon(Icons.draw_rounded, color: cyan),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const HandwritingPage()),
            ),
          ),
          IconButton(tooltip: 'История', icon: const Icon(Icons.history, color: cyan), onPressed: showHistory),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 14),
          child: Column(
            children: [
              Expanded(
                flex: 2,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(color: panel, borderRadius: BorderRadius.circular(28)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Text(expression, style: const TextStyle(color: cyan, fontSize: 18)),
                      const SizedBox(height: 12),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(display, style: const TextStyle(fontSize: 54, fontWeight: FontWeight.w300)),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              ...rows.map((row) => Expanded(
                child: Row(children: row.map((k) {
                  final special = ['AC', '±', '%'].contains(k);
                  final opKey = ['÷', '×', '−', '+'].contains(k);
                  return keyButton(k,
                    color: opKey ? const Color(0xFF183541) : (special ? const Color(0xFF1B2732) : panel),
                    textColor: opKey ? cyan : (special ? const Color(0xFF9BAAB6) : Colors.white));
                }).toList()),
              )),
              Expanded(
                child: Row(children: [
                  keyButton('0', flex: 2),
                  keyButton('.'),
                  keyButton('⌫', color: const Color(0xFF1B2732), textColor: cyan),
                  keyButton('=', color: cyan, textColor: bg),
                ]),
              ),
              const SizedBox(height: 4),
              const Text('CALCA  •  OFFLINE CALCULATOR', style: TextStyle(color: Colors.white30, letterSpacing: 2, fontSize: 10)),
            ],
          ),
        ),
      ),
    );
  }
}
