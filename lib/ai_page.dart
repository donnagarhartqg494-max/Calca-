import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

const _cyan = Color(0xFF35D6E8);
const _bg = Color(0xFF080D13);
const _panel = Color(0xFF111A24);

class _ChatMessage {
  final String role;
  final String content;
  _ChatMessage(this.role, this.content);
}

class DiamyPage extends StatefulWidget {
  const DiamyPage({super.key});
  @override
  State<DiamyPage> createState() => _DiamyPageState();
}

class _DiamyPageState extends State<DiamyPage> {
  final _endpoint = TextEditingController();
  final _input = TextEditingController();
  final _scroll = ScrollController();
  final List<_ChatMessage> _messages = [];
  bool _busy = false;

  @override
  void dispose() {
    _endpoint.dispose();
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _input.text.trim();
    final url = _endpoint.text.trim();
    if (text.isEmpty || _busy) return;
    if (url.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Сначала вставь адрес Cloudflare Worker.')),
      );
      return;
    }
    Uri uri;
    try {
      uri = Uri.parse(url);
      if (uri.scheme != 'https' || uri.host.isEmpty) throw const FormatException();
    } catch (_) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Нужен корректный HTTPS-адрес Worker.')),
      );
      return;
    }

    setState(() {
      _messages.add(_ChatMessage('user', text));
      _input.clear();
      _busy = true;
    });

    try {
      final response = await http
          .post(
            uri,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'messages': _messages
                  .map((m) => {'role': m.role, 'content': m.content})
                  .toList(),
            }),
          )
          .timeout(const Duration(seconds: 90));

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw Exception(data['error']?.toString() ?? 'HTTP ${response.statusCode}');
      }
      final answer = data['reply']?.toString() ?? 'DIAMY не вернула ответ.';
      if (!mounted) return;
      setState(() => _messages.add(_ChatMessage('assistant', answer)));
    } catch (e) {
      if (!mounted) return;
      setState(() => _messages.add(_ChatMessage('assistant', 'Не получилось подключиться: $e')));
    } finally {
      if (mounted) setState(() => _busy = false);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scroll.hasClients) _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        title: const Row(children: [
          Icon(Icons.auto_awesome_rounded, color: _cyan),
          SizedBox(width: 9),
          Text('DIAMY', style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: 1.2)),
        ]),
      ),
      body: SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
            child: TextField(
              controller: _endpoint,
              keyboardType: TextInputType.url,
              style: const TextStyle(fontSize: 13),
              decoration: InputDecoration(
                hintText: 'https://calca-diamy.…workers.dev',
                labelText: 'Адрес Cloudflare Worker',
                prefixIcon: const Icon(Icons.cloud_outlined, color: _cyan),
                filled: true,
                fillColor: _panel,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
              ),
            ),
          ),
          Expanded(
            child: _messages.isEmpty
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(28),
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        Icon(Icons.auto_awesome_rounded, color: _cyan, size: 48),
                        SizedBox(height: 14),
                        Text('Привет! Я DIAMY', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                        SizedBox(height: 8),
                        Text('Помогу решить пример и объясню решение по шагам.', textAlign: TextAlign.center, style: TextStyle(color: Colors.white60)),
                      ]),
                    ),
                  )
                : ListView.builder(
                    controller: _scroll,
                    padding: const EdgeInsets.all(14),
                    itemCount: _messages.length + (_busy ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (index == _messages.length) {
                        return const Padding(
                          padding: EdgeInsets.all(12),
                          child: Align(alignment: Alignment.centerLeft, child: CircularProgressIndicator(color: _cyan)),
                        );
                      }
                      final message = _messages[index];
                      final user = message.role == 'user';
                      return Align(
                        alignment: user ? Alignment.centerRight : Alignment.centerLeft,
                        child: Container(
                          constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * .84),
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: user ? const Color(0xFF183541) : _panel,
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: SelectableText(message.content, style: const TextStyle(fontSize: 15, height: 1.4)),
                        ),
                      );
                    },
                  ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
            child: Row(children: [
              Expanded(
                child: TextField(
                  controller: _input,
                  minLines: 1,
                  maxLines: 4,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => _send(),
                  decoration: InputDecoration(
                    hintText: 'Напиши DIAMY…',
                    filled: true,
                    fillColor: _panel,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filled(
                onPressed: _busy ? null : _send,
                style: IconButton.styleFrom(backgroundColor: _cyan, foregroundColor: _bg, minimumSize: const Size(52, 52)),
                icon: const Icon(Icons.send_rounded),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}
