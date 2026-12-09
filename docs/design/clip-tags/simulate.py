# Simulate 30 days for the sample profile and report repeat statistics on the real tagged library.
import json, random, collections, sys
sys.path.insert(0, __import__('os').path.dirname(__file__))
from recommend import Picker
clips = json.load(open(__import__('os').path.join(__import__('os').path.dirname(__file__), 'clips_tagged.json')))['clips']
def prof_khang(): return dict(motives=['family', 'money_tuition', 'prove_self'], themes=['study', 'family', 'sport'], sports=['gym', 'football'],
                  formats=['speech', 'study_with'], energy='any', need='comfort', langs=['vi', 'vi_sub', 'en'], max_len=60, never=['wealth', 'loud'])
def run(prof, seed, days=30, out=None):
    rng = random.Random(seed); pk = Picker(clips, prof, rng); views = []
    moods = [rng.choice([1, 2, 3, 3, 4, 4, 5]) for _ in range(days)]
    for d in range(days):
        for h, ctx, n, mom in ((9, 'focus', 3, 'start'), (14, 'notif', 1, 'distracted'), (19, 'focus', 3, 'start'), (21, 'notif', 1, 'distracted')):
            got = pk.pick(n, d * 24 + h, moods[d], ctx, mom)
            views += [(d * 24 + h, c['id'], d, ctx, moods[d]) for c in got]
            if out is not None and d < 3: out.append((d + 1, h, moods[d], ctx, [c['id'] for c in got]))
    return pk, views
from recommend import allowed
P = prof_khang()
pool = [c for c in clips if allowed(c, P, 3, 'focus')]
stats = collections.Counter(); gaps = []; uniq = []; theme_share = collections.Counter(); first14 = []
for seed in range(50):
    sample = [] if seed == 0 else None
    pk, v = run(prof_khang(), seed, out=sample)
    if seed == 0: demo = sample
    last = {}
    for k, (t, i, d, ctx, m) in enumerate(v):
        if i in last: gaps.append(k - last[i])
        last[i] = k; theme_share[next(c['theme'] for c in clips if c['id'] == i)] += 1
    uniq.append(len(set(i for _, i, *_ in v)))
    first14.append(len(set(i for _, i, d, *_ in v if d < 7)) / len([1 for _, i, d, *_ in v if d < 7]))
    # low-mood check
    for t, i, d, ctx, m in v:
        c = next(c for c in clips if c['id'] == i)
        if m <= 2: stats['low_total'] += 1; stats['low_intense'] += c['energy'] == 'intense'
print('pool (mood 3, focus):', len(pool), ' views per 30 days:', len(v))
print('unique clips seen in 30 days (avg of 50 runs):', sum(uniq) / len(uniq))
print('first 7 days: share of views that are first-time:', round(sum(first14) / len(first14), 3))
print('min gap between repeats (views):', min(gaps) if gaps else None, ' median:', sorted(gaps)[len(gaps) // 2] if gaps else None)
tot = sum(theme_share.values()); print('theme share:', {k: round(v / tot, 3) for k, v in theme_share.most_common()})
print('low mood views that were intense:', stats['low_intense'], '/', stats['low_total'])
print('demo:', demo[:8])
PV = prof_khang(); PV['langs'] = ['vi', 'vi_sub']
pv, vv = run(PV, 7); last = {}; gv = []
for k, (t, i, *_) in enumerate(vv):
    if i in last: gv.append(k - last[i])
    last[i] = k
vi_pool = len([c for c in clips if allowed(c, PV, 3, 'focus')])
print('VN only: pool', vi_pool, 'min gap', min(gv), 'unique', len(last))
json.dump(dict(vi_pool=vi_pool, vi_min_gap=min(gv), vi_unique=len(last), pool=len(pool), views=len(v), uniq=sum(uniq) / len(uniq), first7=sum(first14) / len(first14), min_gap=min(gaps), median_gap=sorted(gaps)[len(gaps) // 2],
               theme_share={k: v / tot for k, v in theme_share.most_common()}, low=[stats['low_intense'], stats['low_total']], demo=demo[:8]),
          open(__import__('os').path.join(__import__('os').path.dirname(__file__), 'sim.json'), 'w'))
