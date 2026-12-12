import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../widgets/bookish_background.dart';

class _ChatMessage {
  const _ChatMessage({required this.text, required this.isUser});
  final String text;
  final bool isUser;
}

/// Free AI Study Tutor powered by Pollinations AI (no API key required)
/// with an intelligent offline study-tips fallback.
class AiChatScreen extends StatefulWidget {
  const AiChatScreen({super.key});

  @override
  State<AiChatScreen> createState() => _AiChatScreenState();
}

class _AiChatScreenState extends State<AiChatScreen> {
  final _ctrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  final List<_ChatMessage> _messages = [
    const _ChatMessage(
      text:
          'Hi! I am PulseAI, your free study tutor. Ask me to explain concepts, quiz you, or help plan your Pomodoro sessions!',
      isUser: false,
    ),
  ];
  bool _loading = false;

  @override
  void dispose() {
    _ctrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  Future<void> _send([String? preset]) async {
    final query = (preset ?? _ctrl.text).trim();
    if (query.isEmpty || _loading) return;
    if (preset == null) _ctrl.clear();

    setState(() {
      _messages.add(_ChatMessage(text: query, isUser: true));
      _loading = true;
    });
    _scrollToBottom();

    String reply;
    try {
      reply = await _fetchFreeAiAnswer(query);
    } catch (_) {
      reply = _offlineFallback(query);
    }

    if (!mounted) return;
    setState(() {
      _messages.add(_ChatMessage(text: reply, isUser: false));
      _loading = false;
    });
    _scrollToBottom();
  }

  Future<String> _fetchFreeAiAnswer(String query) async {
    final cleaned = query
        .replaceAll(
          RegExp(r'^(what is|who is|explain|define|tell me about)\s+',
              caseSensitive: false),
          '',
        )
        .replaceAll('?', '')
        .trim();

    if (cleaned.isNotEmpty) {
      final wikiTitle = Uri.encodeComponent(
        cleaned.split(' ').map((w) {
          if (w.isEmpty) return w;
          return '${w[0].toUpperCase()}${w.substring(1)}';
        }).join('_'),
      );
      final wikiRes = await http
          .get(
            Uri.parse(
              'https://en.wikipedia.org/api/rest_v1/page/summary/$wikiTitle',
            ),
          )
          .timeout(const Duration(seconds: 8));
      if (wikiRes.statusCode == 200) {
        final data = jsonDecode(wikiRes.body) as Map<String, dynamic>;
        final extract = (data['extract'] as String?)?.trim();
        if (extract != null && extract.isNotEmpty) {
          return extract;
        }
      }
    }

    final ddgRes = await http
        .get(
          Uri.parse(
            'https://api.duckduckgo.com/?q=${Uri.encodeComponent(query)}&format=json&no_html=1&skip_disambig=1',
          ),
        )
        .timeout(const Duration(seconds: 8));
    if (ddgRes.statusCode == 200) {
      final data = jsonDecode(ddgRes.body) as Map<String, dynamic>;
      final abstractText = (data['AbstractText'] as String?)?.trim();
      if (abstractText != null && abstractText.isNotEmpty) {
        return abstractText;
      }
    }

    return _offlineFallback(query);
  }

  String _offlineFallback(String query) {
    final lower = query.toLowerCase();
    if (lower.contains('pomodoro') || lower.contains('focus')) {
      return 'Try 25 minutes of deep focus followed by a 5-minute break. Keep your phone face down and use FocusPulse Shield!';
    }
    if (lower.contains('procrastinat')) {
      return 'Use the 5-Minute Rule: tell yourself you only need to study for 5 minutes. Starting is the hardest part—once you begin, momentum takes over!';
    }
    if (lower.contains('exam') || lower.contains('memorize') || lower.contains('revise')) {
      return 'Use Active Recall + Spaced Repetition: close your notes, write down everything you remember, then review only the gaps.';
    }
    return 'Break "$query" into 3 small sub-questions and tackle the hardest one first in a 25-minute FocusPulse sprint!';
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final suggestions = [
      'How do I beat procrastination?',
      'Explain Pomodoro technique',
      'Best way to revise for exams',
    ];

    return BookishBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
        title: const Row(
          children: [
            Icon(Icons.auto_awesome_rounded, size: 20),
            SizedBox(width: 8),
            Text('PulseAI Study Tutor'),
          ],
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            SizedBox(
              height: 44,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                scrollDirection: Axis.horizontal,
                itemCount: suggestions.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (_, i) => ActionChip(
                  label: Text(suggestions[i]),
                  onPressed: () => _send(suggestions[i]),
                ),
              ),
            ),
            const SizedBox(height: 6),
            Expanded(
              child: ListView.builder(
                controller: _scrollCtrl,
                padding: const EdgeInsets.all(14),
                itemCount: _messages.length + (_loading ? 1 : 0),
                itemBuilder: (context, index) {
                  if (index == _messages.length) {
                    return const Align(
                      alignment: Alignment.centerLeft,
                      child: Padding(
                        padding: EdgeInsets.all(10),
                        child: Text('PulseAI is thinking...'),
                      ),
                    );
                  }
                  final msg = _messages[index];
                  return Align(
                    alignment: msg.isUser
                        ? Alignment.centerRight
                        : Alignment.centerLeft,
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      constraints: BoxConstraints(
                        maxWidth: MediaQuery.of(context).size.width * 0.78,
                      ),
                      decoration: BoxDecoration(
                        color: msg.isUser
                            ? theme.colorScheme.primary
                            : theme.cardTheme.color,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Text(
                        msg.text,
                        style: TextStyle(
                          color: msg.isUser ? Colors.white : null,
                          height: 1.35,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 6, 12, 12),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _ctrl,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _send(),
                      decoration: const InputDecoration(
                        hintText: 'Ask any study question...',
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: _loading ? null : () => _send(),
                    child: const Icon(Icons.send_rounded),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
    );
  }
}
