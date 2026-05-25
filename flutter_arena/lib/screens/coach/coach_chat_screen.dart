import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../data/coach/coach_message.dart';
import '../../providers/coach_chat_providers.dart';
import '../../theme.dart';

/// Coach IA Chat — frame `RJf9G` del Pencil, ahora con datos reales del
/// backend GraphQL (mensajes persistidos + LLM de Qwen 2.5 7B).
///
/// Composición:
///   1. Top bar: back circular + "Coach IA / Ajustando tu sesión en vivo" + sparkles avatar.
///   2. Context card (dark): "LECTURA DE HOY" + "Coach activo" pill + título placeholder.
///   3. Chat body: mensajes reales del provider, scroll auto al final.
///   4. Composer: input + send (envía a Qwen, refresca historial).
class CoachChatScreen extends ConsumerStatefulWidget {
  const CoachChatScreen({super.key});

  @override
  ConsumerState<CoachChatScreen> createState() => _CoachChatScreenState();
}

class _CoachChatScreenState extends ConsumerState<CoachChatScreen> {
  final _scrollCtrl = ScrollController();

  void _scrollToBottom({bool jump = false}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollCtrl.hasClients) return;
      final pos = _scrollCtrl.position.maxScrollExtent;
      if (jump) {
        _scrollCtrl.jumpTo(pos);
      } else {
        _scrollCtrl.animateTo(
          pos,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOutCubic,
        );
      }
    });
  }

  @override
  void dispose() {
    _scrollCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Listener para hacer scroll al final cuando aparezca un mensaje nuevo.
    ref.listen<AsyncValue<List<CoachMessage>>>(
      coachMessagesProvider,
      (prev, next) {
        if (next.hasValue) {
          _scrollToBottom();
        }
      },
    );

    final sending =
        ref.watch(coachChatNotifierProvider).isLoading;

    return Scaffold(
      backgroundColor: const Color(0xFFF1ECE3),
      body: SafeArea(
        child: Column(
          children: [
            const _CoachHeader(),
            const _ContextCard(),
            Expanded(
              child: _ChatBody(
                scrollController: _scrollCtrl,
                isSending: sending,
              ),
            ),
            _Composer(
              sending: sending,
              onSubmit: (txt) async {
                try {
                  await ref
                      .read(coachChatNotifierProvider.notifier)
                      .send(txt);
                } catch (e) {
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Error del coach: ${_short(e)}'),
                    ),
                  );
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}

String _short(Object e) {
  final s = e.toString();
  return s.length > 120 ? '${s.substring(0, 120)}…' : s;
}

// ─── Top bar ──────────────────────────────────────────────────────

class _CoachHeader extends ConsumerWidget {
  const _CoachHeader();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          GestureDetector(
            onTap: () => context.canPop()
                ? context.pop()
                : context.go('/home'),
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: const Color(0xFFFBF9F5),
                shape: BoxShape.circle,
                border: Border.all(color: ArenaTokens.border, width: 1),
              ),
              alignment: Alignment.center,
              child: const Icon(
                LucideIcons.chevronLeft,
                size: 20,
                color: Color(0xFF221C16),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Coach IA',
                  style: ArenaText.h1().copyWith(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Ajustando tu sesión en vivo',
                  style: ArenaText.subtitle(color: ArenaTokens.textSec)
                      .copyWith(fontSize: 12, fontWeight: FontWeight.w500),
                ),
              ],
            ),
          ),
          // Tap → menú con opción "Borrar conversación".
          GestureDetector(
            onLongPress: () => _askClear(context, ref),
            child: Container(
              width: 38,
              height: 38,
              decoration: const BoxDecoration(
                color: Color(0xFF221C16),
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: const Icon(
                LucideIcons.sparkles,
                size: 18,
                color: ArenaTokens.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _askClear(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('¿Borrar conversación?'),
        content: const Text(
          'Se borrarán todos los mensajes con la Coach IA. No se puede deshacer.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Borrar'),
          ),
        ],
      ),
    );
    if (ok == true) {
      try {
        await ref.read(coachChatNotifierProvider.notifier).clear();
      } catch (_) {}
    }
  }
}

// ─── Context card (dark) ──────────────────────────────────────────

class _ContextCard extends StatelessWidget {
  const _ContextCard();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF221C16),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Text(
                  'LECTURA DE HOY',
                  style: ArenaText.eyebrow(
                    color: const Color(0xFFEFE3CC),
                  ).copyWith(
                    fontSize: 10,
                    letterSpacing: 1.2,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 5),
                  decoration: BoxDecoration(
                    color: ArenaTokens.primary,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        LucideIcons.activity,
                        size: 12,
                        color: ArenaTokens.surface,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        'Coach activo',
                        style: ArenaText.eyebrow(
                          color: ArenaTokens.surface,
                        ).copyWith(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              'Contame qué necesitás ajustar y lo armamos juntos.',
              style: ArenaText.h1(color: const Color(0xFFFBF9F5)).copyWith(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                height: 1.25,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Chat body ────────────────────────────────────────────────────

class _ChatBody extends ConsumerWidget {
  final ScrollController scrollController;
  final bool isSending;
  const _ChatBody({
    required this.scrollController,
    required this.isSending,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final messagesAsync = ref.watch(coachMessagesProvider);

    return messagesAsync.when(
      loading: () => const Center(
        child: CircularProgressIndicator(color: ArenaTokens.primary),
      ),
      error: (e, _) => Padding(
        padding: const EdgeInsets.all(16),
        child: Text(
          'No pude cargar el chat: $e',
          style: ArenaText.subtitle(color: ArenaTokens.danger),
        ),
      ),
      data: (messages) {
        if (messages.isEmpty && !isSending) {
          return const _EmptyChat();
        }
        return ListView.separated(
          controller: scrollController,
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          itemCount: messages.length + (isSending ? 1 : 0),
          separatorBuilder: (_, __) => const SizedBox(height: 12),
          itemBuilder: (context, i) {
            if (isSending && i == messages.length) {
              return const _TypingBubble();
            }
            final m = messages[i];
            return m.isUser ? _UserBubble(message: m) : _CoachBubble(message: m);
          },
        );
      },
    );
  }
}

class _EmptyChat extends StatelessWidget {
  const _EmptyChat();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: const BoxDecoration(
                  color: Color(0xFFF4E0D2),
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: const Icon(
                  LucideIcons.bot,
                  size: 16,
                  color: Color(0xFFC4481A),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'Coach IA',
                style: ArenaText.cardTitle(size: 14),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            'Contame: ¿cómo dormiste? ¿algo molesta? ¿tenés menos tiempo hoy? '
            'Si pedís un cambio de entreno te lo dejo listo con un botón de Aplicar.',
            style: ArenaText.subtitle().copyWith(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}

class _TypingBubble extends StatelessWidget {
  const _TypingBubble();

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: const BoxDecoration(
            color: Color(0xFFF4E0D2),
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: const Icon(
            LucideIcons.bot,
            size: 15,
            color: Color(0xFFC4481A),
          ),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: const Color(0xFFFBF9F5),
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(4),
              topRight: Radius.circular(16),
              bottomLeft: Radius.circular(16),
              bottomRight: Radius.circular(16),
            ),
            border: Border.all(color: ArenaTokens.border, width: 1),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: const [
              SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: ArenaTokens.primary,
                ),
              ),
              SizedBox(width: 8),
              Text(
                'Pensando…',
                style: TextStyle(
                  fontSize: 13,
                  color: Color(0xFF6F675B),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ─── Coach bubble (con acción opcional) ────────────────────────────

class _CoachBubble extends ConsumerWidget {
  final CoachMessage message;
  const _CoachBubble({required this.message});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hasAction = message.action != null;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: const BoxDecoration(
            color: Color(0xFFF4E0D2),
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: const Icon(
            LucideIcons.bot,
            size: 15,
            color: Color(0xFFC4481A),
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFFBF9F5),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(4),
                topRight: Radius.circular(16),
                bottomLeft: Radius.circular(16),
                bottomRight: Radius.circular(16),
              ),
              border: Border.all(color: ArenaTokens.border, width: 1),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  message.content,
                  style: ArenaText.subtitle().copyWith(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    height: 1.45,
                  ),
                ),
                if (hasAction) ...[
                  const SizedBox(height: 10),
                  _ActionCard(
                    messageId: message.id,
                    action: message.action!,
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _ActionCard extends ConsumerStatefulWidget {
  final String messageId;
  final CoachAction action;
  const _ActionCard({required this.messageId, required this.action});

  @override
  ConsumerState<_ActionCard> createState() => _ActionCardState();
}

class _ActionCardState extends ConsumerState<_ActionCard> {
  bool _applying = false;

  Future<void> _apply() async {
    if (_applying || widget.action.isApplied) return;
    setState(() => _applying = true);
    try {
      await ref
          .read(coachChatNotifierProvider.notifier)
          .applyAction(widget.messageId);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('✓ Cambios guardados para tu sesión de hoy'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('No pude aplicar: ${_short(e)}')),
      );
    } finally {
      if (mounted) setState(() => _applying = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final a = widget.action;
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFFF1ECE3),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            a.summary,
            style: ArenaText.cardTitle(size: 12).copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          if (a.details != null && a.details!.trim().isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              a.details!,
              style: ArenaText.subtitle(color: ArenaTokens.textSec).copyWith(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                height: 1.4,
              ),
            ),
          ],
          const SizedBox(height: 10),
          GestureDetector(
            onTap: a.isApplied || _applying ? null : _apply,
            child: Container(
              height: 36,
              decoration: BoxDecoration(
                color: a.isApplied
                    ? ArenaTokens.success
                    : (_applying
                        ? ArenaTokens.carbon.withValues(alpha: 0.6)
                        : ArenaTokens.carbon),
                borderRadius: BorderRadius.circular(10),
              ),
              alignment: Alignment.center,
              child: _applying
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation(Colors.white),
                      ),
                    )
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          a.isApplied ? Icons.check : LucideIcons.check,
                          size: 14,
                          color: ArenaTokens.surface,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          a.isApplied ? 'Aplicado' : 'Aplicar a hoy',
                          style: ArenaText.button().copyWith(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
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

// ─── User bubble ──────────────────────────────────────────────────

class _UserBubble extends StatelessWidget {
  final CoachMessage message;
  const _UserBubble({required this.message});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Flexible(
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: const BoxDecoration(
              color: ArenaTokens.primary,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(16),
                topRight: Radius.circular(4),
                bottomLeft: Radius.circular(16),
                bottomRight: Radius.circular(16),
              ),
            ),
            child: Text(
              message.content,
              style: ArenaText.button().copyWith(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                height: 1.4,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ─── Composer (input + send) ──────────────────────────────────────

class _Composer extends StatefulWidget {
  final bool sending;
  final Future<void> Function(String) onSubmit;
  const _Composer({required this.sending, required this.onSubmit});

  @override
  State<_Composer> createState() => _ComposerState();
}

class _ComposerState extends State<_Composer> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (widget.sending) return;
    final txt = _controller.text.trim();
    if (txt.isEmpty) return;
    _controller.clear();
    FocusScope.of(context).unfocus();
    await widget.onSubmit(txt);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        4,
        16,
        16 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Container(
              height: 48,
              decoration: BoxDecoration(
                color: ArenaTokens.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: ArenaTokens.border, width: 1),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 14),
              alignment: Alignment.center,
              child: TextField(
                controller: _controller,
                enabled: !widget.sending,
                onSubmitted: (_) => _send(),
                style: ArenaText.subtitle().copyWith(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
                decoration: InputDecoration(
                  hintText: widget.sending
                      ? 'Esperando respuesta…'
                      : 'Preguntá por tu sesión...',
                  hintStyle: ArenaText.subtitle(
                    color: const Color(0xFFA39B8B),
                  ).copyWith(fontSize: 13, fontWeight: FontWeight.w500),
                  border: InputBorder.none,
                  isCollapsed: true,
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          GestureDetector(
            onTap: _send,
            child: Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: widget.sending
                    ? ArenaTokens.primary.withValues(alpha: 0.6)
                    : ArenaTokens.primary,
                borderRadius: BorderRadius.circular(16),
              ),
              alignment: Alignment.center,
              child: widget.sending
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation(Colors.white),
                      ),
                    )
                  : const Icon(
                      LucideIcons.send,
                      size: 18,
                      color: ArenaTokens.surface,
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
