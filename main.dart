import 'package:flutter/material.dart';
import 'dart:convert';
import 'dart:math';
import 'package:http/http.dart' as http;

void main() {
  runApp(const AIChatApp());
}

class AIChatApp extends StatelessWidget {
  const AIChatApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(),
      home: const ChatScreen(),
    );
  }
}

// ── Cinematic Color Palette ──────────────────────────────
class CineColors {
  static const bg          = Color(0xFF080A0F);
  static const surface     = Color(0xFF0E1117);
  static const glass       = Color(0x1AFFFFFF);
  static const glassBorder = Color(0x26FFFFFF);
  static const accent1     = Color(0xFF6C63FF);
  static const accent2     = Color(0xFF00D4FF);
  static const accent3     = Color(0xFFFF6B9D);
  static const userBubble1 = Color(0xFF6C63FF);
  static const userBubble2 = Color(0xFF9B59FF);
  static const aiBubble    = Color(0xFF141820);
  static const textPrimary = Color(0xFFF0F2FF);
  static const textMuted   = Color(0xFF6B7280);
}

// ── Data Models ──────────────────────────────────────────
enum MessageRole { user, ai }

class ChatMessage {
  final MessageRole role;
  final String text;
  final DateTime timestamp;
  ChatMessage({required this.role, required this.text, required this.timestamp});
}

// ── Chat Screen ──────────────────────────────────────────
class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});
  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> with TickerProviderStateMixin {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  bool _isLoading = false;
  bool _inputFocused = false;

  late final AnimationController _bgController;

  final List<ChatMessage> _messages = [
    ChatMessage(
      role: MessageRole.ai,
      text: "नमस्ते! मैं आपका AI सहायक हूँ।\nआप क्या जानना चाहते हैं?",
      timestamp: DateTime.now(),
    ),
  ];

  @override
  void initState() {
    super.initState();
    _bgController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _bgController.dispose();
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 400),
          curve: Curves.easeOutCubic,
        );
      }
    });
  }

  Future<void> _sendMessage() async {
    final text = _controller.text.trim();
    if (text.isEmpty || _isLoading) return;

    setState(() {
      _messages.add(ChatMessage(role: MessageRole.user, text: text, timestamp: DateTime.now()));
      _isLoading = true;
      _controller.clear();
    });
    _scrollToBottom();

    try {
      final apiMessages = _messages
          .map((m) => {
                "role": m.role == MessageRole.user ? "user" : "assistant",
                "content": m.text,
              })
          .toList();

      final response = await http.post(
        Uri.parse("https://api.anthropic.com/v1/messages"),
        headers: {
          "Content-Type": "application/json",
          "x-api-key": "YOUR_API_KEY_HERE",
          "anthropic-version": "2023-06-01",
        },
        body: jsonEncode({
          "model": "claude-sonnet-4-20250514",
          "max_tokens": 1024,
          "messages": apiMessages,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final aiText = data["content"][0]["text"] as String;
        setState(() {
          _messages.add(ChatMessage(role: MessageRole.ai, text: aiText, timestamp: DateTime.now()));
        });
      } else {
        final err = jsonDecode(response.body);
        setState(() {
          _messages.add(ChatMessage(
            role: MessageRole.ai,
            text: "⚠️ ${err["error"]["message"] ?? "Something went wrong"}",
            timestamp: DateTime.now(),
          ));
        });
      }
    } catch (e) {
      setState(() {
        _messages.add(ChatMessage(
          role: MessageRole.ai,
          text: "⚠️ Network error: ${e.toString()}",
          timestamp: DateTime.now(),
        ));
      });
    } finally {
      setState(() => _isLoading = false);
      _scrollToBottom();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: CineColors.bg,
      body: Stack(
        children: [
          _CinematicBackground(controller: _bgController),
          SafeArea(
            child: Column(
              children: [
                _buildAppBar(),
                Expanded(child: _buildMessageList()),
                _buildInputBar(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAppBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      decoration: BoxDecoration(
        color: CineColors.surface.withOpacity(0.6),
        border: Border(bottom: BorderSide(color: CineColors.glassBorder, width: 0.5)),
      ),
      child: Row(
        children: [
          Container(
            width: 38, height: 38,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                colors: [CineColors.accent1, CineColors.accent2],
                begin: Alignment.topLeft, end: Alignment.bottomRight,
              ),
              boxShadow: [BoxShadow(color: CineColors.accent1.withOpacity(0.5), blurRadius: 12)],
            ),
            child: const Icon(Icons.auto_awesome, color: Colors.white, size: 18),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text("NEXUS AI",
                  style: TextStyle(color: CineColors.textPrimary, fontSize: 14,
                      fontWeight: FontWeight.w700, letterSpacing: 2.5)),
              Row(children: [
                Container(width: 6, height: 6,
                    decoration: const BoxDecoration(color: Color(0xFF00FF88), shape: BoxShape.circle)),
                const SizedBox(width: 5),
                Text("Online", style: TextStyle(color: CineColors.textMuted, fontSize: 11, letterSpacing: 0.5)),
              ]),
            ],
          ),
          const Spacer(),
          _HeaderButton(icon: Icons.tune_rounded),
          const SizedBox(width: 8),
          _HeaderButton(icon: Icons.more_vert_rounded),
        ],
      ),
    );
  }

  Widget _buildMessageList() {
    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      itemCount: _messages.length + (_isLoading ? 1 : 0),
      itemBuilder: (context, index) {
        if (_isLoading && index == _messages.length) return _TypingBubble();
        final msg = _messages[index];
        return _AnimatedMessageBubble(key: ValueKey(msg.timestamp), message: msg);
      },
    );
  }

  Widget _buildInputBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
      decoration: BoxDecoration(
        color: CineColors.surface.withOpacity(0.7),
        border: Border(top: BorderSide(color: CineColors.glassBorder, width: 0.5)),
      ),
      child: Container(
        decoration: BoxDecoration(
          color: CineColors.glass,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(
            color: _inputFocused ? CineColors.accent1.withOpacity(0.6) : CineColors.glassBorder,
            width: 1,
          ),
          boxShadow: _inputFocused
              ? [BoxShadow(color: CineColors.accent1.withOpacity(0.15), blurRadius: 20, spreadRadius: 2)]
              : null,
        ),
        child: Row(
          children: [
            const SizedBox(width: 6),
            IconButton(
              icon: const Icon(Icons.add_circle_outline, size: 22),
              color: CineColors.textMuted,
              onPressed: () {},
            ),
            Expanded(
              child: Focus(
                onFocusChange: (f) => setState(() => _inputFocused = f),
                child: TextField(
                  controller: _controller,
                  enabled: !_isLoading,
                  onSubmitted: (_) => _sendMessage(),
                  style: const TextStyle(color: CineColors.textPrimary, fontSize: 15, height: 1.4),
                  maxLines: 4,
                  minLines: 1,
                  decoration: InputDecoration(
                    hintText: _isLoading ? "AI is thinking..." : "Message Nexus...",
                    hintStyle: const TextStyle(color: CineColors.textMuted, fontSize: 15),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 4),
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: const EdgeInsets.all(6),
              width: 40, height: 40,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: _isLoading
                    ? null
                    : const LinearGradient(
                        colors: [CineColors.accent1, CineColors.accent2],
                        begin: Alignment.topLeft, end: Alignment.bottomRight,
                      ),
                color: _isLoading ? CineColors.glass : null,
                boxShadow: _isLoading
                    ? null
                    : [BoxShadow(color: CineColors.accent1.withOpacity(0.4), blurRadius: 10)],
              ),
              child: IconButton(
                padding: EdgeInsets.zero,
                icon: Icon(
                  _isLoading ? Icons.hourglass_top_rounded : Icons.arrow_upward_rounded,
                  size: 18, color: Colors.white,
                ),
                onPressed: _isLoading ? null : _sendMessage,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Cinematic Background ─────────────────────────────────
class _CinematicBackground extends StatelessWidget {
  final AnimationController controller;
  const _CinematicBackground({required this.controller});

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    return AnimatedBuilder(
      animation: controller,
      builder: (_, __) {
        final t = controller.value;
        return Stack(children: [
          Container(color: CineColors.bg),
          Positioned(
            top: -80 + 40 * sin(t * pi),
            left: -60 + 30 * cos(t * pi),
            child: _Orb(size: 320, color: CineColors.accent1.withOpacity(0.08)),
          ),
          Positioned(
            bottom: 100 + 60 * cos(t * pi * 1.3),
            right: -80 + 40 * sin(t * pi * 0.7),
            child: _Orb(size: 280, color: CineColors.accent2.withOpacity(0.06)),
          ),
          Positioned(
            top: size.height * 0.4 + 30 * sin(t * pi * 0.5),
            left: size.width * 0.3,
            child: _Orb(size: 200, color: CineColors.accent3.withOpacity(0.04)),
          ),
          CustomPaint(size: size, painter: _GridPainter()),
        ]);
      },
    );
  }
}

class _Orb extends StatelessWidget {
  final double size;
  final Color color;
  const _Orb({required this.size, required this.color});
  @override
  Widget build(BuildContext context) {
    return Container(
      width: size, height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(colors: [color, Colors.transparent]),
      ),
    );
  }
}

class _GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.white.withOpacity(0.015)..strokeWidth = 0.5;
    const sp = 40.0;
    for (double x = 0; x < size.width; x += sp) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y < size.height; y += sp) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }
  @override
  bool shouldRepaint(_) => false;
}

// ── Message Bubble ───────────────────────────────────────
class _AnimatedMessageBubble extends StatefulWidget {
  final ChatMessage message;
  const _AnimatedMessageBubble({super.key, required this.message});
  @override
  State<_AnimatedMessageBubble> createState() => _AnimatedMessageBubbleState();
}

class _AnimatedMessageBubbleState extends State<_AnimatedMessageBubble>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim;
  late final Animation<double> _fade;
  late final Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(vsync: this, duration: const Duration(milliseconds: 500));
    _fade = CurvedAnimation(parent: _anim, curve: Curves.easeOut);
    final isUser = widget.message.role == MessageRole.user;
    _slide = Tween<Offset>(
      begin: Offset(isUser ? 0.08 : -0.08, 0.05),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _anim, curve: Curves.easeOutCubic));
    _anim.forward();
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isUser = widget.message.role == MessageRole.user;
    return FadeTransition(
      opacity: _fade,
      child: SlideTransition(
        position: _slide,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            mainAxisAlignment: isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (!isUser) ...[_AIAvatar(), const SizedBox(width: 8)],
              Flexible(
                child: Column(
                  crossAxisAlignment: isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                  children: [
                    Container(
                      constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.72),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      decoration: BoxDecoration(
                        gradient: isUser
                            ? const LinearGradient(
                                colors: [CineColors.userBubble1, CineColors.userBubble2],
                                begin: Alignment.topLeft, end: Alignment.bottomRight,
                              )
                            : null,
                        color: isUser ? null : CineColors.aiBubble,
                        borderRadius: BorderRadius.only(
                          topLeft: const Radius.circular(18),
                          topRight: const Radius.circular(18),
                          bottomLeft: Radius.circular(isUser ? 18 : 4),
                          bottomRight: Radius.circular(isUser ? 4 : 18),
                        ),
                        border: isUser ? null : Border.all(color: CineColors.glassBorder, width: 0.5),
                        boxShadow: isUser
                            ? [BoxShadow(color: CineColors.accent1.withOpacity(0.25), blurRadius: 16, offset: const Offset(0, 4))]
                            : [BoxShadow(color: Colors.black.withOpacity(0.3), blurRadius: 8, offset: const Offset(0, 2))],
                      ),
                      child: Text(
                        widget.message.text,
                        style: TextStyle(
                          color: isUser ? Colors.white : CineColors.textPrimary,
                          fontSize: 15, height: 1.5, letterSpacing: 0.1,
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(top: 4, left: 4, right: 4),
                      child: Text(
                        "${widget.message.timestamp.hour.toString().padLeft(2,'0')}:${widget.message.timestamp.minute.toString().padLeft(2,'0')}",
                        style: const TextStyle(color: CineColors.textMuted, fontSize: 10, letterSpacing: 0.3),
                      ),
                    ),
                  ],
                ),
              ),
              if (isUser) ...[const SizedBox(width: 8), _UserAvatar()],
            ],
          ),
        ),
      ),
    );
  }
}

// ── Typing Bubble ────────────────────────────────────────
class _TypingBubble extends StatefulWidget {
  @override
  State<_TypingBubble> createState() => _TypingBubbleState();
}

class _TypingBubbleState extends State<_TypingBubble> with TickerProviderStateMixin {
  late final List<AnimationController> _dots;

  @override
  void initState() {
    super.initState();
    _dots = List.generate(3, (i) {
      final c = AnimationController(vsync: this, duration: const Duration(milliseconds: 500));
      Future.delayed(Duration(milliseconds: i * 160), () {
        if (mounted) c.repeat(reverse: true);
      });
      return c;
    });
  }

  @override
  void dispose() {
    for (final d in _dots) d.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          _AIAvatar(),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
            decoration: BoxDecoration(
              color: CineColors.aiBubble,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(18), topRight: Radius.circular(18),
                bottomLeft: Radius.circular(4), bottomRight: Radius.circular(18),
              ),
              border: Border.all(color: CineColors.glassBorder, width: 0.5),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: List.generate(3, (i) => AnimatedBuilder(
                animation: _dots[i],
                builder: (_, __) => Transform.translate(
                  offset: Offset(0, -4 * _dots[i].value),
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: 7, height: 7,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Color.lerp(CineColors.textMuted, CineColors.accent2, _dots[i].value),
                    ),
                  ),
                ),
              )),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Small Widgets ────────────────────────────────────────
class _AIAvatar extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 28, height: 28,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(colors: [CineColors.accent1, CineColors.accent2]),
        boxShadow: [BoxShadow(color: CineColors.accent1.withOpacity(0.4), blurRadius: 8)],
      ),
      child: const Icon(Icons.auto_awesome, size: 14, color: Colors.white),
    );
  }
}

class _UserAvatar extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 28, height: 28,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: CineColors.glass,
        border: Border.all(color: CineColors.glassBorder),
      ),
      child: const Icon(Icons.person_rounded, size: 16, color: CineColors.textMuted),
    );
  }
}

class _HeaderButton extends StatelessWidget {
  final IconData icon;
  const _HeaderButton({required this.icon});
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 36, height: 36,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: CineColors.glass,
        border: Border.all(color: CineColors.glassBorder, width: 0.5),
      ),
      child: Icon(icon, size: 18, color: CineColors.textMuted),
    );
  }
}
