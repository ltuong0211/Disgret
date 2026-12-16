// Cửa hàng Gret: thử đồ cho Dizzy và đổi bằng ngọc trai. Không bán bằng tiền thật.
import { useState } from 'react';
import { app, scenes, type ShopItem, shopItems, slotNames, useApp } from '../data/store';
import { pearlRule, pearlText } from '../data/options';
import { Chip, Dizzy, lureColors, Pearl, resolveScene, Sea, toast } from './common';

export function Shop() {
  useApp();
  const [slot, setSlot] = useState('all');
  const [pick, setPick] = useState<ShopItem | null>(null);
  const acc = shopItems.filter((i) => i.slot && (slot === 'all' || i.slot === slot));
  const status = (it: ShopItem) => (app.owned.includes(it.id) ? (app.isWorn(it) ? (it.slot ? 'Đang đeo' : 'Đang dùng') : 'Đã có') : it.price ? `${it.price}` : 'Miễn phí');
  const wear = pick?.slot ? { ...app.wear, [pick.slot]: pick.id } : app.wear;
  const scene = pick && !pick.slot ? pick.id : app.scene;
  const price = (it: ShopItem) => {
    const s = status(it);
    return (
      <span className={`flex g4 sm ${s.startsWith('Đang') ? 'grn' : 'mut'}`} style={{ fontWeight: 700 }}>
        {/^\d/.test(s) && <Pearl size={14} />}
        {s}
      </span>
    );
  };

  return (
    <div className="page">
      <div className="head">
        <div>
          <p className="lbl">Trang trí cho Dizzy</p>
          <h1 className="ttl">Cửa hàng Gret</h1>
        </div>
        <div className="card flex g8" style={{ padding: '10px 16px', borderRadius: 99 }}>
          <Pearl size={22} />
          <b className="num">{pearlText(app.pearls)} ngọc trai</b>
        </div>
      </div>
      <div className="shop">
        <div className="stack">
          <section className="card" style={{ overflow: 'hidden' }}>
            <Sea scene={scene} style={{ height: 300, display: 'grid', placeItems: 'center' }}>
              <div key={JSON.stringify(wear)} className="dz-pop">
                <Dizzy face="happy" size={180} wear={wear} bob />
              </div>
            </Sea>
            <div className="pad col g10">{pick ? <Buy it={pick} onClose={() => setPick(null)} /> : <p className="mut">Bấm một món để Dizzy mặc thử. Cảnh quan hiện ở Trang chủ, và chọn được làm nền cho khoảng dừng.</p>}</div>
          </section>
          <section className="card pad g8">
            <p className="lbl">Kiếm ngọc trai</p>
            {[
              [`+${pearlText(pearlRule.focusDay)}`, `mỗi ngày đủ ${pearlRule.focusGoal} phút Focus, cộng mọi phiên`],
              [`+${pearlText(pearlRule.tick)}`, 'mỗi việc đã xong'],
              [`+${pearlText(pearlRule.perfect)}`, 'cho ngày xong hết việc'],
            ].map(([a, b]) => (
              <div key={b} className="flex g8">
                <Pearl size={18} />
                <b className="num" style={{ width: 36 }}>
                  {a}
                </b>
                {b}
              </div>
            ))}
            <p className="sm mut">Không bán ngọc trai bằng tiền thật.</p>
          </section>
        </div>
        <div className="stack">
          <section className="col g12">
            <div className="flex wrap between g10">
              <h2 className="h2">Phụ kiện</h2>
              <div className="flex wrap g6">
                {Object.entries({ all: 'Tất cả', ...slotNames }).map(([id, l]) => (
                  <Chip key={id} on={slot === id} onClick={() => setSlot(id)}>
                    {l}
                  </Chip>
                ))}
              </div>
            </div>
            <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fill,minmax(150px,1fr))', gap: 12 }}>
              {acc.map((it) => (
                <button key={it.id} className={`opt${pick?.id === it.id ? ' on' : ''}`} style={{ flexDirection: 'column', gap: 6, textAlign: 'center', padding: 14 }} aria-pressed={pick?.id === it.id} onClick={() => setPick(it)}>
                  {it.slot === 'lure' ? (
                    <span style={{ width: 76, height: 76, display: 'grid', placeItems: 'center' }}>
                      <span style={{ width: 36, height: 36, borderRadius: 99, background: lureColors[it.id], boxShadow: `0 0 26px ${lureColors[it.id]}` }} />
                    </span>
                  ) : (
                    <Dizzy size={76} wear={{ [it.slot!]: it.id }} />
                  )}
                  <b>{it.name}</b>
                  {price(it)}
                </button>
              ))}
            </div>
          </section>
          <section className="col g12">
            <h2 className="h2">Cảnh quan</h2>
            <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fill,minmax(210px,1fr))', gap: 12 }}>
              {scenes.map((it) => (
                <button key={it.id} className={`opt${pick?.id === it.id ? ' on' : ''}`} style={{ flexDirection: 'column', alignItems: 'stretch', gap: 8, padding: 8 }} aria-pressed={pick?.id === it.id} onClick={() => setPick(it)}>
                  <Sea scene={it.id} calm style={{ height: 92, borderRadius: 10 }} />
                  <span style={{ padding: '0 6px 4px' }}>
                    <b>{it.name}</b>
                    <span className="sm mut" style={{ display: 'block' }}>
                      {it.sub}
                      {it.id === 'day' && resolveScene('day') === 'night' && ', tối thành biển đêm'}
                    </span>
                    {price(it)}
                  </span>
                </button>
              ))}
            </div>
          </section>
        </div>
      </div>
    </div>
  );
}

function Buy({ it, onClose }: { it: ShopItem; onClose: () => void }) {
  const own = app.owned.includes(it.id);
  const worn = own && app.isWorn(it);
  const fixed = worn && (!it.slot || it.slot === 'lure');
  const enough = app.pearls >= it.price;
  const verb = it.slot ? 'Đeo' : 'Dùng';
  const act = () => {
    if (!own) {
      if (!app.buy(it)) return;
      app.use(it);
      toast(`Đã đổi ${it.name}. Còn ${pearlText(app.pearls)} ngọc trai.`);
    } else app.use(it);
    if (worn) onClose();
  };
  return (
    <>
      <div>
        <p className="lbl">{own ? 'Đồ của bạn' : 'Đang thử'}</p>
        <h2 className="h2">{it.name}</h2>
        <p className="sm mut">
          {own ? (worn ? `Đang ${verb.toLowerCase()}` : 'Đã có') : enough ? `${it.price} ngọc trai · còn ${pearlText(app.pearls - it.price)} sau khi đổi` : `Cần ${it.price}, bạn có ${pearlText(app.pearls)}. Học đủ ${pearlRule.focusGoal} phút mỗi ngày để kiếm thêm nhé!`}
        </p>
      </div>
      <div className="flex g8">
        <button className="btn b1" disabled={fixed || (!own && !enough)} onClick={act}>
          {fixed ? `Đang ${verb.toLowerCase()}` : worn ? 'Tháo' : own ? verb : enough ? `Đổi ${it.price} ngọc trai` : 'Chưa đủ'}
        </button>
        <button className="btn b2" onClick={onClose}>
          Thôi
        </button>
      </div>
    </>
  );
}
