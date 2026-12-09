// Cửa hàng Gret: đổi ngọc trai lấy đồ cho Dizzy và cảnh nền. Không bán ngọc trai bằng tiền thật.
import 'package:flutter/material.dart';

import '../../data/store.dart';
import '../../theme.dart';
import '../widgets/common.dart';

const accessoryEmoji = {'bow': '🎀', 'goggles': '🥽', 'crown': '👑', 'scarf': '🧣', 'shades': '🕶️', 'sailor': '⚓'};

/// Dizzy kèm món đang đeo.
class DizzyDressed extends StatelessWidget {
  const DizzyDressed({super.key, this.wear, this.size = 120, this.face = DizzyFace.happy});
  final String? wear;
  final double size;
  final DizzyFace face;

  @override
  Widget build(BuildContext context) {
    final e = accessoryEmoji[wear];
    final (dx, dy) = switch (wear) {
      'bow' || 'crown' || 'sailor' => (.5, .08),
      'scarf' => (.5, .78),
      _ => (.5, .38),
    };
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Dizzy(face: face, size: size),
          if (e != null)
            Positioned(
              left: size * dx - size * .16,
              top: size * dy - size * .12,
              child: Text(e, style: TextStyle(fontSize: size * .26)),
            ),
        ],
      ),
    );
  }
}

class ShopTab extends StatefulWidget {
  const ShopTab({super.key});
  @override
  State<ShopTab> createState() => _ShopTabState();
}

class _ShopTabState extends State<ShopTab> {
  int seg = 0;
  String? trying;

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final t = context.tok;
    final wear = trying ?? app.wearing;
    final items = shopItems.where((i) => i.scene == (seg == 1)).toList();
    final tryName = shopItems.where((i) => i.id == wear).map((i) => i.name).firstOrNull;
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 120),
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Lbl('Trang trí cho Dizzy'),
                    Text('Cửa hàng Gret', style: context.tx.headlineMedium),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: t.card,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: t.line),
                ),
                child: Row(
                  children: [
                    const Pearl(),
                    const SizedBox(width: 6),
                    Text('${app.pearls}', style: context.tx.titleSmall),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(R.card),
            child: Sea(
              height: 190,
              night: app.scene == 'night',
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.only(top: 30),
                  child: DizzyDressed(wear: wear, size: 120),
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          if (tryName != null)
            Center(child: Text(trying != null && trying != app.wearing ? 'Đang thử: $tryName' : 'Đang đeo: $tryName', style: context.tx.bodySmall)),
          const SizedBox(height: 12),
          Segmented(items: const ['Trang sức', 'Cảnh quan'], index: seg, onChanged: (v) => setState(() => seg = v)),
          const SizedBox(height: 12),
          if (seg == 0)
            GridView.count(
              crossAxisCount: 3,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: .86,
              children: [for (final it in items) _accessory(context, it)],
            )
          else
            for (final it in items) _scene(context, it),
          const SizedBox(height: 16),
          CardBox(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Kiếm ngọc trai', style: context.tx.titleMedium),
                const SizedBox(height: 4),
                Text('+5 mỗi phiên Focus xong · +1 mỗi việc đã tick · +10 cho ngày hoàn hảo', style: context.tx.bodyMedium),
                const SizedBox(height: 4),
                Text('Không bán ngọc trai bằng tiền thật.', style: context.tx.bodySmall),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _accessory(BuildContext context, ShopItem it) {
    final app = context.app;
    final t = context.tok;
    final owned = app.owned.contains(it.id);
    final wearing = app.wearing == it.id;
    return CardBox(
      padding: const EdgeInsets.all(8),
      color: wearing ? t.greenT : null,
      onTap: () => _tap(it),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(accessoryEmoji[it.id] ?? '✨', style: const TextStyle(fontSize: 34)),
          const SizedBox(height: 6),
          Text(
            it.name,
            textAlign: TextAlign.center,
            maxLines: 2,
            style: context.tx.bodySmall?.copyWith(color: t.ink, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          if (wearing)
            Text(
              'Đang đeo',
              style: context.tx.bodySmall?.copyWith(color: t.green, fontWeight: FontWeight.w700),
            )
          else if (owned)
            Text('Đã có', style: context.tx.bodySmall)
          else
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Pearl(size: 14),
                const SizedBox(width: 3),
                Text('${it.price}', style: context.tx.bodySmall),
              ],
            ),
        ],
      ),
    );
  }

  Widget _scene(BuildContext context, ShopItem it) {
    final app = context.app;
    final t = context.tok;
    final owned = app.owned.contains(it.id);
    final using = app.scene == it.id;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: CardBox(
        onTap: () => _tap(it),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(
                width: 64,
                height: 48,
                child: Sea(height: 48, night: it.id == 'night', calm: it.id == 'forest'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(it.name, style: context.tx.titleSmall),
                  Text(it.sub, style: context.tx.bodySmall),
                ],
              ),
            ),
            if (using)
              Text(
                'Đang dùng',
                style: context.tx.bodySmall?.copyWith(color: t.green, fontWeight: FontWeight.w700),
              )
            else if (owned)
              Text('Đã có', style: context.tx.bodySmall)
            else
              Row(
                children: [
                  const Pearl(size: 14),
                  const SizedBox(width: 3),
                  Text('${it.price}', style: context.tx.titleSmall),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _tap(ShopItem it) async {
    final app = context.appRead;
    if (!it.scene) setState(() => trying = it.id);
    if (app.owned.contains(it.id)) {
      app.use(it);
      setState(() => trying = null);
      return;
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('Đổi ${it.name}?'),
        content: Text(
          app.pearls >= it.price
              ? 'Dùng ${it.price} ngọc trai. Bạn còn ${app.pearls - it.price} sau khi đổi.'
              : 'Cần ${it.price} ngọc trai, bạn đang có ${app.pearls}. Xong thêm vài phiên Focus nhé!',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(app.pearls >= it.price ? 'Thôi' : 'Đóng')),
          if (app.pearls >= it.price) FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Đổi')),
        ],
      ),
    );
    if (ok == true && app.buy(it)) app.use(it);
    if (mounted) setState(() => trying = null);
  }
}
