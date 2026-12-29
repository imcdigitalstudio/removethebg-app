import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import 'app_state.dart';
import 'theme.dart';

/// Gives the app state to every screen.
class Scope extends InheritedNotifier<AppState> {
  const Scope({super.key, required AppState app, required super.child}) : super(notifier: app);
  static AppState of(BuildContext c) => c.dependOnInheritedWidgetOfExactType<Scope>()!.notifier!;
  static AppState read(BuildContext c) => c.getInheritedWidgetOfExactType<Scope>()!.notifier!;
}

class Logo extends StatelessWidget {
  const Logo({super.key, this.size = 34});
  final double size;
  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(size * 0.23),
        child: SvgPicture.asset('assets/brand/icon.svg', width: size, height: size),
      );
}

class CreditPill extends StatelessWidget {
  const CreditPill({super.key, required this.onTap});
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final n = Scope.of(context).credits.left;
    return Material(
      color: Pal.tint,
      shape: const StadiumBorder(side: BorderSide(color: Pal.tintLine)),
      child: InkWell(
        key: const Key('credits'),
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.bolt_rounded, size: 18, color: Pal.green),
            const SizedBox(width: 4),
            Text('$n ${n == 1 ? 'credit' : 'credits'}', style: const TextStyle(fontWeight: FontWeight.w700, color: Pal.green, fontSize: 15)),
          ]),
        ),
      ),
    );
  }
}

class Chip2 extends StatelessWidget {
  const Chip2({super.key, required this.label, required this.on, required this.onTap, this.leading});
  final String label;
  final bool on;
  final VoidCallback onTap;
  final Widget? leading;
  @override
  Widget build(BuildContext context) => Material(
        color: on ? Pal.ink : Pal.bg,
        shape: StadiumBorder(side: BorderSide(color: on ? Pal.ink : Pal.line2, width: 1.3)),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              if (leading != null) ...[leading!, const SizedBox(width: 6)],
              Text(label, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5, color: on ? Colors.white : Pal.ink)),
            ]),
          ),
        ),
      );
}

class Card2 extends StatelessWidget {
  const Card2({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.color = Pal.bg});
  final Widget child;
  final EdgeInsets padding;
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
        padding: padding,
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(18), border: Border.all(color: Pal.line)),
        child: child,
      );
}

void toast(BuildContext context, String msg) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(msg), duration: const Duration(seconds: 4)));
}
