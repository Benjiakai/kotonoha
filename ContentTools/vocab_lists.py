import csv, re
def clean(s):
    s=s.split(';')[0]
    s=re.sub(r'\s*[\(（][^)）]*[\)）]','',s).strip()
    return s
def load():
    seen=set(); out=[]
    for l in [5,4,3,2,1]:
        for r in csv.DictReader(open(f"/tmp/dl/n{l}.csv",encoding="utf-8")):
            e=clean(r['expression']); rd=clean(r['reading'])
            if not e or not rd: continue
            k=(e,rd)
            if k in seen: continue
            seen.add(k); out.append((f"N{l}",e,rd,r['meaning'].strip()))
    return out
