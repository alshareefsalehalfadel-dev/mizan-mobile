import 'package:flutter/material.dart';
import 'package:mizan_mobile/core/config.dart';
import 'package:mizan_mobile/core/state/app_state.dart';
import 'package:mizan_mobile/core/theme/mizan_theme.dart';

class CoachScreen extends StatefulWidget {
  const CoachScreen({super.key, required this.appState});

  final AppState appState;

  @override
  State<CoachScreen> createState() => _CoachScreenState();
}

class _CoachScreenState extends State<CoachScreen> {
  final _msgCtrl = TextEditingController();
  final List<Map<String, String>> _messages = [];
  bool _sending = false;

  @override
  void dispose() {
    _msgCtrl.dispose();
    super.dispose();
  }

  Future<void> _send(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    _msgCtrl.clear();
    setState(() {
      _messages.add({'role': 'user', 'content': trimmed});
      _sending = true;
    });
    try {
      final res = await widget.appState.api.sendCoachMessage(
        trimmed,
        widget.appState.isArabic ? 'ar' : 'en',
      );
      final reply = (res['assistantMessage']?['content'] ?? '').toString();
      setState(() => _messages.add({'role': 'assistant', 'content': reply}));
    } catch (e) {
      setState(() => _messages.add({'role': 'assistant', 'content': e.toString()}));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAr = widget.appState.isArabic;
    final used = widget.appState.quota?['coachMessagesUsed'] ?? 0;
    final prompts = isAr
        ? [
            'أكلت سندويشة شاورما، احسبلي سعراتها',
            'باقيلي 50 غرام بروتين، شو بتنصحني؟',
            'كيف أضبط وجبة الغداء على المقلوبة؟',
          ]
        : [
            'I ate a chicken shawarma sandwich, estimate macros',
            'I have 50g protein left, what should I eat?',
            'How do I fit maqluba into my deficit?',
          ];

    return Scaffold(
      appBar: AppBar(
        title: Text(isAr ? 'المدرب الذكي' : 'AI Nutrition Coach'),
        actions: [
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 16),
            child: Center(
              child: LtrNumber(
                '$used / ${MizanConfig.maxCoachMessagesPerMonth}',
                style: const TextStyle(color: MizanColors.mizanGreen, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          SizedBox(
            height: 44,
            child: ListView.separated(
              padding: const EdgeInsetsDirectional.symmetric(horizontal: 16),
              scrollDirection: Axis.horizontal,
              itemCount: prompts.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, i) => PressableScale(
                onTap: () => _send(prompts[i]),
                child: Chip(
                  backgroundColor: MizanColors.softMint.withValues(alpha: 0.35),
                  label: Text(prompts[i], style: const TextStyle(fontSize: 12, color: MizanColors.forest)),
                ),
              ),
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 16, 16),
              itemCount: _messages.length,
              itemBuilder: (_, i) {
                final m = _messages[i];
                final isUser = m['role'] == 'user';
                return Align(
                  alignment: isUser ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
                  child: Container(
                    margin: const EdgeInsetsDirectional.only(bottom: 10),
                    constraints: const BoxConstraints(maxWidth: 300),
                    child: GlassCard(
                      dark: isUser,
                      borderRadius: 18,
                      padding: const EdgeInsetsDirectional.all(14),
                      child: Text(
                        m['content'] ?? '',
                        style: TextStyle(color: isUser ? Colors.white : MizanColors.text),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 4, 16, 86),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _msgCtrl,
                      decoration: InputDecoration(
                        hintText: isAr ? 'اسأل المدرب الذكي...' : 'Ask your AI coach...',
                      ),
                      onSubmitted: _send,
                    ),
                  ),
                  const SizedBox(width: 8),
                  PressableScale(
                    onTap: _sending ? null : () => _send(_msgCtrl.text),
                    child: Container(
                      width: 50,
                      height: 50,
                      decoration: const BoxDecoration(
                        color: MizanColors.mizanGreen,
                        shape: BoxShape.circle,
                      ),
                      child: _sending
                          ? const Padding(
                              padding: EdgeInsetsDirectional.all(14),
                              child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                            )
                          : const Icon(Icons.send_rounded, color: Colors.white),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
