// Gợn sóng khi chạm vào nút (như InkWell bên mobile), và rung nhẹ trên điện thoại khi tick hay chọn.
const SEL = '.btn,.chip,.opt,.nv,.ib';
const reduce = matchMedia('(prefers-reduced-motion: reduce)');

export function startRipples() {
  addEventListener(
    'pointerdown',
    (e) => {
      if (e.button !== 0) return;
      const t = e.target as Element;
      if (e.pointerType === 'touch' && t.closest('.ck,.chip,.cell.now,.opt,.tg')) navigator.vibrate?.(8);
      const el = t.closest<HTMLElement>(SEL);
      // Nút giữ 3 giây đã có vòng tiến độ riêng.
      if (!el || reduce.matches || (el as HTMLButtonElement).disabled || el.closest('.go,.hold')) return;
      const r = el.getBoundingClientRect();
      const size = Math.hypot(r.width, r.height) * 2;
      const s = document.createElement('span');
      s.className = 'rip';
      s.setAttribute('aria-hidden', 'true');
      s.style.cssText = `width:${size}px;height:${size}px;left:${e.clientX - r.left - size / 2}px;top:${e.clientY - r.top - size / 2}px`;
      el.append(s);
      const t0 = performance.now();
      const end = () => {
        removeEventListener('pointerup', end);
        removeEventListener('pointercancel', end);
        // Bấm thật nhanh vẫn để gợn kịp loang ra một chút rồi mới tan.
        setTimeout(() => s.classList.add('out'), Math.max(0, 140 - (performance.now() - t0)));
        setTimeout(() => s.remove(), 700);
      };
      addEventListener('pointerup', end);
      addEventListener('pointercancel', end);
    },
    { passive: true, capture: true },
  );
}

/** Thẻ trong trang mới trồi lên lần lượt, cách nhau 40ms, tối đa 10 thẻ đầu. */
export function staggerCards(root: ParentNode | null) {
  if (!root) return;
  [...root.querySelectorAll<HTMLElement>('.card')]
    .filter((c) => !c.closest('dialog,.nudge,.tourcard') && c.getBoundingClientRect().top < innerHeight)
    .slice(0, 10)
    .forEach((c, i) => {
      c.style.setProperty('--d', `${i * 40}ms`);
      c.classList.add('cardin');
      const done = (e: AnimationEvent) => {
        if (e.target !== c) return;
        c.classList.remove('cardin');
        c.removeEventListener('animationend', done);
      };
      c.addEventListener('animationend', done);
    });
}
