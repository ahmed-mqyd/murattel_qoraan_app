"""يولّد assets/mutashabihat.json من assets/quran.json بمطابقة نصية آلية.

الفكرة: آيتان تبدآن بالكلمات الأولى نفسها (≥ MIN_PREFIX كلمات بعد إزالة
التشكيل) ثم تفترقان. لا يستعمل مصدراً خارجياً: كل ما يُعرض نص المصحف نفسه.
المجموعات الكبيرة جداً (مثل «يا أيها الذين آمنوا») تُهمَل لأنها ليست من
المتشابهات التي يُخطأ فيها عادةً.

الاستعمال:  python3 -I tools/build_mutashabihat.py
"""
import json
import re
from collections import defaultdict
from itertools import combinations

MIN_PREFIX = 4   # أقل عدد كلمات مشتركة في البداية
MAX_GROUP = 6    # أكبر مجموعة آيات تشترك في البداية نفسها
MIN_WORDS = 6    # أقل طول للآية ليكون لها تكملة تُسأل عنها

MARKS = re.compile(r'[\u0610-\u061A\u064B-\u065F\u0670\u06D6-\u06ED\u0640\ufeff]')

def norm(word):
    w = MARKS.sub('', word)
    w = re.sub('[إأآٱ]', 'ا', w)
    return w.replace('ى', 'ي').replace('ة', 'ه')

def main():
    with open('assets/quran.json', encoding='utf-8') as f:
        surahs = json.load(f)

    groups = defaultdict(list)
    for s in surahs:
        for a in s['ayahs']:
            words = [norm(w) for w in a['text'].split()]
            words = [w for w in words if w]
            if len(words) >= MIN_WORDS:
                groups[tuple(words[:MIN_PREFIX])].append(
                    (s['number'], a['numberInSurah'], words))

    pairs = []
    for key, members in groups.items():
        if not 2 <= len(members) <= MAX_GROUP:
            continue
        for (s1, a1, w1), (s2, a2, w2) in combinations(members, 2):
            if w1 == w2:
                continue  # آيتان متطابقتان: لا فرق يُسأل عنه
            common = 0
            for x, y in zip(w1, w2):
                if x != y:
                    break
                common += 1
            if common < len(w1) and common < len(w2):
                pairs.append([s1, a1, s2, a2, common])

    pairs.sort()
    with open('assets/mutashabihat.json', 'w', encoding='utf-8') as f:
        json.dump(pairs, f, ensure_ascii=False, separators=(',', ':'))
    print(len(pairs), 'pairs')

if __name__ == '__main__':
    main()
