import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../purchases.dart';
import '../theme.dart';
import '../widgets.dart';

class CreditsScreen extends StatefulWidget {
  const CreditsScreen({super.key, this.reason});
  final String? reason;
  @override
  State<CreditsScreen> createState() => _CreditsScreenState();
}

class _CreditsScreenState extends State<CreditsScreen> {
  final code = TextEditingController();
  bool adding = false;

  @override
  void initState() {
    super.initState();
    final app = Scope.read(context);
    app.purchases.onMessage = (m, {good = false}) {
      if (mounted) toast(context, m);
    };
    app.credits.refresh();
  }

  @override
  void dispose() {
    code.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = Scope.of(context);
    final c = app.credits, p = app.purchases;
    return Scaffold(
      appBar: AppBar(title: const Text('Credits')),
      body: ListView(padding: const EdgeInsets.fromLTRB(20, 4, 20, 40), children: [
        Card2(
          color: Pal.bg2,
          padding: const EdgeInsets.all(20),
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('You have', style: TextStyle(color: Pal.muted, fontWeight: FontWeight.w600, fontSize: 15)),
                Text('${c.left} ${c.left == 1 ? 'credit' : 'credits'}', key: const Key('left'), style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w800, color: Pal.ink, letterSpacing: -0.5)),
                const Text('1 credit = 1 photo', style: TextStyle(color: Pal.muted, fontWeight: FontWeight.w500, fontSize: 14.5)),
              ]),
            ),
            const Icon(Icons.bolt_rounded, size: 46, color: Pal.green),
          ]),
        ),
        if (widget.reason != null) Padding(padding: const EdgeInsets.only(top: 14), child: Text(widget.reason!, style: const TextStyle(fontSize: 15.5, color: Pal.body, fontWeight: FontWeight.w600))),
        const SizedBox(height: 20),
        const Text('Credit packs', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Pal.ink)),
        const SizedBox(height: 4),
        const Text('Pay once. No subscription. Credits never expire.', style: TextStyle(color: Pal.muted, fontWeight: FontWeight.w500, fontSize: 14.5)),
        const SizedBox(height: 12),
        for (final pk in packs) _PackRow(pack: pk, price: p.price(pk), enabled: p.canBuy(pk) && !p.busy, onBuy: () => p.buy(pk)),
        if (!p.ready && !c.demo)
          const Padding(padding: EdgeInsets.only(top: 4), child: Text('The App Store is not reachable right now. Prices show when it is.', style: TextStyle(color: Pal.dim, fontSize: 13.5))),
        const SizedBox(height: 8),
        const Text('Payment is charged to your Apple Account. Credits are added to this iPhone right after the purchase.', style: TextStyle(color: Pal.dim, fontSize: 13, height: 1.35)),
        const SizedBox(height: 28),
        const Text('Have a credit code?', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Pal.ink)),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(
            child: TextField(
              key: const Key('code-field'),
              controller: code,
              textCapitalization: TextCapitalization.characters,
              autocorrect: false,
              decoration: InputDecoration(
                hintText: 'RTBG-XXXX-XXXX',
                filled: true,
                fillColor: Pal.bg2,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
              ),
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            height: 54,
            child: OutlinedButton(
              key: const Key('add-code'),
              onPressed: adding
                  ? null
                  : () async {
                      setState(() => adding = true);
                      try {
                        final got = await c.addCode(code.text);
                        if (!context.mounted) return;
                        toast(context, got == null ? 'That code was not found. Please check it.' : '${got.code} has ${got.left} ${got.left == 1 ? 'credit' : 'credits'}.');
                        if (got != null) code.clear();
                      } catch (e) {
                        if (context.mounted) toast(context, e.toString());
                      }
                      if (mounted) setState(() => adding = false);
                    },
              child: const Text('Add'),
            ),
          ),
        ]),
        if (c.info.isNotEmpty) ...[
          const SizedBox(height: 28),
          const Text('Your credit codes', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Pal.ink)),
          const SizedBox(height: 4),
          const Text('Save a code to use your credits again after a new iPhone. They also work on removethebg.com.', style: TextStyle(color: Pal.muted, fontWeight: FontWeight.w500, fontSize: 14)),
          const SizedBox(height: 10),
          for (final i in c.info)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Card2(
                padding: const EdgeInsets.fromLTRB(16, 10, 6, 10),
                child: Row(children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(i.code, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: Pal.ink, letterSpacing: .5)),
                      Text(
                          '${i.left} of ${i.total} left · ${i.expired ? 'expired' : i.neverExpires ? 'never expires' : 'until ${i.expires.day}/${i.expires.month}/${i.expires.year}'}',
                          style: const TextStyle(color: Pal.muted, fontSize: 13.5, fontWeight: FontWeight.w500)),
                    ]),
                  ),
                  IconButton(
                    tooltip: 'Copy',
                    icon: const Icon(Icons.copy_rounded, size: 20),
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: i.code));
                      toast(context, 'Code copied');
                    },
                  ),
                ]),
              ),
            ),
        ],
      ]),
    );
  }
}

class _PackRow extends StatelessWidget {
  const _PackRow({required this.pack, required this.price, required this.enabled, required this.onBuy});
  final Pack pack;
  final String price;
  final bool enabled;
  final VoidCallback onBuy;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(18), border: Border.all(color: pack.best ? Pal.ink : Pal.line, width: pack.best ? 2 : 1)),
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Text('${_n(pack.credits)} photos', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Pal.ink)),
                  if (pack.best) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(color: Pal.green, borderRadius: BorderRadius.circular(99)),
                      child: const Text('Most popular', style: TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w800)),
                    ),
                  ],
                ]),
                const SizedBox(height: 2),
                Text('${_n(pack.credits)} credits · never expire', style: const TextStyle(color: Pal.muted, fontSize: 13.5, fontWeight: FontWeight.w500)),
              ]),
            ),
            SizedBox(
              height: 46,
              child: FilledButton(
                key: Key('buy-${pack.credits}'),
                style: FilledButton.styleFrom(minimumSize: const Size(96, 46), padding: const EdgeInsets.symmetric(horizontal: 16)),
                onPressed: enabled ? onBuy : null,
                child: Text(price),
              ),
            ),
          ]),
        ),
      );
  static String _n(int n) => n >= 1000 ? '${n ~/ 1000},${(n % 1000).toString().padLeft(3, '0')}' : '$n';
}
