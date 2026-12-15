// Cửa hàng Gret: chạm một món để Dizzy đeo thử, chạm một cảnh để xem trước, kể cả khi chưa đủ ngọc trai.
// Chỉ trừ ngọc trai khi bấm Đổi. Không bán ngọc trai bằng tiền thật.
import 'package:flutter/material.dart';

import '../../data/options.dart';
import '../../data/store.dart';
import '../../theme.dart';
import '../widgets/common.dart';

class ShopTab extends StatefulWidget {
  const ShopTab({super.key});
  @override
  State<ShopTab> createState() => _ShopTabState();
}

class _ShopTabState extends State<ShopTab> {
  int tab = 0; // 0 Phụ kiện, 1 Cảnh quan
  String cat = 'all';
  ShopItem? trying;

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final t = context.tok;
    final tr = trying;
    final look = {...app.wear};
    if (tr != null && !tr.scene) look[tr.slot] = tr.id;
    final heroScene = tr != null && tr.scene ? tr.id : app.scene;
    final items = shopItems.where((i) => tab == 1 ? i.scene : !i.scene && (cat == 'all' || i.slot == cat)).toList();
    return SafeArea(
      bottom: false,
      child: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 16, 10),
          child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Lbl('Trang trí cho Dizzy'),
                Text('Cửa hàng Gret', style: context.tx.headlineMedium),
              ]),
            ),
            Semantics(
              label: '${pearlText(app.pearls)} ngọc trai',
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(color: t.card, borderRadius: BorderRadius.circular(999), border: Border.all(color: t.line)),
                child: Row(children: [const Pearl(), const SizedBox(width: 6), Text(pearlText(app.pearls), style: context.tx.titleSmall)]),
              ),
            ),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(R.card),
            child: Sea(
              height: 200,
              scene: heroScene,
              child: Stack(children: [
                Align(
                  alignment: const Alignment(0, .62),
                  child: Dizzy(size: 132, wear: look),
                ),
                if (tr != null)
                  Positioned(
                    top: 12,
                    left: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(color: const Color(0xEBF8F7F4), borderRadius: BorderRadius.circular(999)),
                      child: Text('Đang thử: ${tr.name}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF1C2326))),
                    ),
                  ),
              ]),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Segmented(
            items: const ['Phụ kiện', 'Cảnh quan'],
            index: tab,
            onChanged: (v) => setState(() {
              tab = v;
              trying = null;
            }),
          ),
        ),
        Expanded(
          child: ListView(padding: const EdgeInsets.fromLTRB(16, 12, 16, 16), children: [
            if (tab == 0) ...[
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final c in const [('all', 'Tất cả'), ('hat', 'Mũ'), ('eyes', 'Kính'), ('neck', 'Cổ'), ('lure', 'Đèn')])
                  ChoiceChipX(c.$2, selected: cat == c.$1, onTap: () => setState(() => cat = c.$1)),
              ]),
              const SizedBox(height: 12),
              GridView.count(
                crossAxisCount: 3,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: .78,
                children: [for (final it in items) _accCard(context, it)],
              ),
            ] else
              for (final it in items) _sceneRow(context, it),
            const SizedBox(height: 12),
            Text(
              '+${pearlText(pearlFocusDay)} mỗi ngày đủ $pearlFocusGoal phút Focus (cộng mọi phiên) · +${pearlText(pearlTick)} mỗi việc đã xong · +${pearlText(pearlPerfect)} cho ngày xong hết việc. Không bán ngọc trai bằng tiền thật.',
              style: context.tx.bodySmall,
            ),
            const SizedBox(height: 80),
          ]),
        ),
        if (tr != null) _bar(context, tr),
        const SizedBox(height: 84), // chừa chỗ thanh điều hướng
      ]),
    );
  }

  (String, Color?) _status(BuildContext context, ShopItem it) {
    final app = context.app;
    if (app.owned.contains(it.id)) {
      return app.isWorn(it) ? (it.scene ? 'Đang dùng' : 'Đang đeo', context.tok.green) : ('Đã có', null);
    }
    return (it.price == 0 ? 'Miễn phí' : '${it.price} ngọc', null);
  }

  void _pick(ShopItem it) => setState(() => trying = trying?.id == it.id ? null : it);

  Widget _accCard(BuildContext context, ShopItem it) {
    final t = context.tok;
    final (status, color) = _status(context, it);
    final sel = trying?.id == it.id;
    return Semantics(
      button: true,
      selected: sel,
      label: '${it.name}, $status. Chạm để thử',
      child: GestureDetector(
        onTap: () => _pick(it),
        child: Container(
          padding: const EdgeInsets.fromLTRB(6, 10, 6, 8),
          decoration: BoxDecoration(color: t.card, borderRadius: BorderRadius.circular(18), border: Border.all(color: sel ? t.ring : t.line, width: 2)),
          child: Column(children: [
            Container(
              width: 72,
              height: 72,
              decoration: const BoxDecoration(color: Color(0xFFDCE8EE), shape: BoxShape.circle),
              alignment: Alignment.center,
              child: Dizzy(size: 66, bob: false, wear: {it.slot: it.id}),
            ),
            const SizedBox(height: 6),
            Expanded(
              child: Text(it.name, textAlign: TextAlign.center, maxLines: 2, style: context.tx.bodySmall?.copyWith(color: t.ink, fontWeight: FontWeight.w700, fontSize: 12.5)),
            ),
            Text(status, style: context.tx.bodySmall?.copyWith(fontSize: 12, fontWeight: FontWeight.w700, color: color)),
          ]),
        ),
      ),
    );
  }

  Widget _sceneRow(BuildContext context, ShopItem it) {
    final t = context.tok;
    final (status, color) = _status(context, it);
    final sel = trying?.id == it.id;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Semantics(
        button: true,
        selected: sel,
        label: '${it.name}, $status. Chạm để xem trước',
        child: GestureDetector(
          onTap: () => _pick(it),
          child: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: t.card, borderRadius: BorderRadius.circular(18), border: Border.all(color: sel ? t.ring : t.line, width: 2)),
            child: Row(children: [
              ClipRRect(borderRadius: BorderRadius.circular(12), child: SizedBox(width: 92, height: 60, child: Sea(height: 60, scene: it.id, calm: true))),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(it.name, style: context.tx.titleSmall),
                  Text(it.sub, style: context.tx.bodySmall),
                ]),
              ),
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: Text(status, style: context.tx.bodySmall?.copyWith(fontWeight: FontWeight.w700, color: color)),
              ),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _bar(BuildContext context, ShopItem it) {
    final app = context.app;
    final own = app.owned.contains(it.id);
    final worn = app.isWorn(it);
    final enough = app.pearls >= it.price;
    final fixed = worn && (it.scene || it.slot == 'lure'); // cảnh, đèn đang dùng: không tháo
    final String sub;
    final String label;
    final bool ok;
    if (own) {
      sub = worn ? (it.scene ? 'Đang dùng' : 'Đang đeo') : 'Đã có';
      label = fixed ? (it.scene ? 'Đang dùng' : 'Đang đeo') : (worn ? 'Tháo' : (it.scene ? 'Dùng' : 'Đeo'));
      ok = !fixed;
    } else {
      sub = enough ? '${it.price} ngọc trai · còn ${pearlText(app.pearls - it.price)} sau khi đổi' : 'Cần ${it.price}, bạn có ${pearlText(app.pearls)}. Học đủ $pearlFocusGoal phút mỗi ngày để kiếm thêm nhé!';
      label = enough ? 'Đổi' : 'Chưa đủ';
      ok = enough;
    }
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 8),
      padding: const EdgeInsets.fromLTRB(16, 10, 10, 10),
      decoration: BoxDecoration(color: const Color(0xFF1F3238), borderRadius: BorderRadius.circular(18)),
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            Text(it.name, style: const TextStyle(color: Color(0xFFF3F5F4), fontWeight: FontWeight.w800, fontSize: 14.5)),
            Text(sub, style: const TextStyle(color: Color(0xCCF3F5F4), fontSize: 12.5)),
          ]),
        ),
        TextButton(
          onPressed: () => setState(() => trying = null),
          child: const Text('Thôi', style: TextStyle(color: Color(0xFFF3F5F4), fontWeight: FontWeight.w700)),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: const Color(0xFFF2C14E),
            foregroundColor: const Color(0xFF1C2326),
            disabledBackgroundColor: const Color(0xFF8E9A9D),
            disabledForegroundColor: const Color(0xFF1C2326),
            minimumSize: const Size(72, 44),
          ),
          onPressed: ok
              ? () {
                  if (!own && !app.buy(it)) return;
                  app.use(it);
                  setState(() => trying = null);
                  if (!own) {
                    ScaffoldMessenger.of(context)
                      ..clearSnackBars()
                      ..showSnackBar(SnackBar(content: Text('Đã đổi ${it.name}. Còn ${pearlText(app.pearls)} ngọc trai.')));
                  }
                }
              : null,
          child: Text(label, style: const TextStyle(fontWeight: FontWeight.w800)),
        ),
      ]),
    );
  }
}
