# Reference recommender for DisGret clips: hard filters -> score -> weighted shuffle from a "bag" with anti-repeat.
import math, random

W = dict(motive=3, motive_cap=2, theme=2, format=2, energy=2, need=1, moment=1)
TOP_K, TAU = 24, 2.0              # sample among the best 24 with weights exp(score / TAU)
RECENT_N, RECENT_H = 40, 72       # never repeat a clip within the last 40 views or 72 hours
REFILL = 0.25                     # refill the bag when under 25% of the eligible pool is left

def energy_fit(clip, prof, mood):
    if mood in (1, 2):            # low mood: gentle first, nothing intense
        return {'calm': 1, 'warm': 1, 'intense': -2}[clip['energy']]
    want = prof.get('energy', 'any')
    if want == 'any':
        return 1 if (mood in (4, 5) and clip['energy'] != 'calm') else 0
    return 1 if clip['energy'] == want else (-1 if {want, clip['energy']} == {'calm', 'intense'} else 0)

def need_today(prof, mood):
    if mood in (1, 2): return 'comfort'
    if mood in (4, 5): return 'push'
    return prof.get('need', 'comfort')

def allowed(clip, prof, mood, ctx):
    if clip.get('broken') or not clip.get('iosPlayable', True) or clip['lang'] not in prof['langs']: return False
    if set(clip['flags']) & set(prof.get('never', [])): return False
    if mood in (1, 2) and set(clip['flags']) & {'heavy_sad', 'loud'}: return False
    if clip['id'] in prof.get('hidden', set()): return False
    if ctx == 'focus' and clip['lengthSec'] > prof.get('max_len', 60): return False
    if ctx == 'notif' and clip['lengthSec'] > 45: return False
    return True

def score(clip, prof, mood, moment):
    s = W['motive'] * min(W['motive_cap'], len(set(clip['motive']) & set(prof['motives'])))
    if clip['theme'] in prof['themes']:
        s += W['theme'] if clip['theme'] != 'sport' or not prof.get('sports') or clip.get('sport') in prof['sports'] else W['theme'] / 2
    s += W['format'] * (clip['format'] in prof['formats']) if prof['formats'] else 0
    s += W['energy'] * energy_fit(clip, prof, mood)
    s += W['need'] * (clip['need'] in (need_today(prof, mood), 'both'))
    s += W['moment'] * (moment in clip['moment'])
    aff = prof.get('affinity', {})            # learned from behaviour, each value clamped to [-2, 2]
    s += sum(aff.get(f'{k}:{clip[k]}', 0) for k in ('theme', 'format', 'energy')) + aff.get(f"author:{clip['author']}", 0)
    return s

class Picker:
    def __init__(self, clips, prof, rng=None):
        self.clips = {c['id']: c for c in clips}; self.prof = prof
        self.rng = rng or random.Random(); self.bag = set(); self.history = []   # (time_h, id)

    def _eligible(self, mood, ctx):
        return [c for c in self.clips.values() if allowed(c, self.prof, mood, ctx)]

    def pick(self, n, now_h, mood=3, ctx='focus', moment='start'):
        pool = self._eligible(mood, ctx)
        ids = {c['id'] for c in pool}
        self.bag &= ids
        if len(self.bag) < max(n, REFILL * len(ids)):
            self.bag |= ids                                   # refill: everything eligible comes back
        rn = min(RECENT_N, int(len(ids) * 0.6))            # small pools: keep the last 60% blocked instead of 40
        recent = {i for t, i in self.history[-rn:]} | {i for t, i in self.history if now_h - t < RECENT_H}
        cand = [self.clips[i] for i in self.bag if i not in recent] or [self.clips[i] for i in self.bag]
        if len(ids) < 15 and ctx == 'focus' and self.prof.get('max_len', 60) < 999:
            pass                                              # the app relaxes length first; see README
        ranked = sorted(cand, key=lambda c: -score(c, self.prof, mood, moment))[:TOP_K]
        out, used_auth, used_theme = [], set(), set()
        day = int(now_h // 24)                                # a liked clip may lead once per day if it passes the filters
        liked = [c for c in cand if c['id'] in self.prof.get('liked', set()) and self.prof.setdefault('pinned_day', {}).get(c['id']) != day]
        if liked and ctx == 'focus':
            c = self.rng.choice(liked); self.prof['pinned_day'][c['id']] = day
            out.append(c); used_auth.add(c['author']); used_theme.add(c['theme'])
            if c in ranked: ranked.remove(c)
        while ranked and len(out) < n:
            ws = [math.exp(score(c, self.prof, mood, moment) / TAU) * (0.25 if (c['author'] in used_auth or c['theme'] in used_theme) else 1) for c in ranked]
            c = self.rng.choices(ranked, ws)[0]
            ranked.remove(c); out.append(c); used_auth.add(c['author']); used_theme.add(c['theme'])
        for c in out:
            self.bag.discard(c['id']); self.history.append((now_h, c['id']))
        return out

    def feedback(self, clip, signal):
        # signal: 'done' watched >=80%, 'heart', 'focus' started Focus within 2 min, 'skip' left in under 3 s, 'nope' "Không hợp"
        d = {'done': 0.2, 'heart': 0.6, 'focus': 0.4, 'skip': -0.3, 'nope': -1.0}[signal]
        aff = self.prof.setdefault('affinity', {})
        for k in ('theme', 'format', 'energy'):
            key = f'{k}:{clip[k]}'; aff[key] = max(-2, min(2, aff.get(key, 0) + d))
        if signal == 'nope': self.prof.setdefault('hidden', set()).add(clip['id'])
