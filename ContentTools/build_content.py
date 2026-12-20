import json, re, math, os, sys
import kana, kanji, vocab, grammar, texts, grammar2, scenes, sentences
OUT = sys.argv[1]
os.makedirs(OUT, exist_ok=True)

def tokens_of(d):
    return re.findall(r'[MmCcSsLlHhVvZz]|-?\d*\.?\d+(?:e-?\d+)?', d)

def cubic(p0,p1,p2,p3,n=12):
    pts=[]
    for i in range(1,n+1):
        t=i/n; mt=1-t
        pts.append((mt**3*p0[0]+3*mt*mt*t*p1[0]+3*mt*t*t*p2[0]+t**3*p3[0],
                    mt**3*p0[1]+3*mt*mt*t*p1[1]+3*mt*t*t*p2[1]+t**3*p3[1]))
    return pts

def parse_path(d):
    tk=tokens_of(d); i=0; cur=(0,0); start=(0,0); last_c2=None; cmd=None; pts=[]
    def num():
        nonlocal i; v=float(tk[i]); i+=1; return v
    while i<len(tk):
        if re.match(r'[A-Za-z]',tk[i]): cmd=tk[i]; i+=1
        if cmd in 'Mm':
            x,y=num(),num()
            cur=(cur[0]+x,cur[1]+y) if cmd=='m' and pts else (x,y)
            start=cur; pts.append(cur); last_c2=None
            cmd='l' if cmd=='m' else 'L'
        elif cmd in 'Cc':
            a=[num() for _ in range(6)]
            if cmd=='c': a=[a[0]+cur[0],a[1]+cur[1],a[2]+cur[0],a[3]+cur[1],a[4]+cur[0],a[5]+cur[1]]
            pts+=cubic(cur,(a[0],a[1]),(a[2],a[3]),(a[4],a[5])); last_c2=(a[2],a[3]); cur=(a[4],a[5])
        elif cmd in 'Ss':
            a=[num() for _ in range(4)]
            if cmd=='s': a=[a[0]+cur[0],a[1]+cur[1],a[2]+cur[0],a[3]+cur[1]]
            c1=(2*cur[0]-last_c2[0],2*cur[1]-last_c2[1]) if last_c2 else cur
            pts+=cubic(cur,c1,(a[0],a[1]),(a[2],a[3])); last_c2=(a[0],a[1]); cur=(a[2],a[3])
        elif cmd in 'Ll':
            x,y=num(),num()
            cur=(cur[0]+x,cur[1]+y) if cmd=='l' else (x,y); pts.append(cur); last_c2=None
        elif cmd in 'Hh':
            x=num(); cur=(cur[0]+x if cmd=='h' else x,cur[1]); pts.append(cur); last_c2=None
        elif cmd in 'Vv':
            y=num(); cur=(cur[0],cur[1]+y if cmd=='v' else y); pts.append(cur); last_c2=None
        elif cmd in 'Zz':
            cur=start; pts.append(cur)
        else: raise ValueError(cmd)
    return pts

def resample(pts, n):
    L=[0]
    for a,b in zip(pts,pts[1:]): L.append(L[-1]+math.dist(a,b))
    total=L[-1]
    if total==0: return [pts[0]]*2
    out=[]; j=0
    for k in range(n):
        s=total*k/(n-1)
        while j<len(L)-2 and L[j+1]<s: j+=1
        seg=L[j+1]-L[j] or 1; t=(s-L[j])/seg
        a,b=pts[j],pts[j+1]; out.append((a[0]+(b[0]-a[0])*t,a[1]+(b[1]-a[1])*t))
    return out

def strokes_for(c):
    svg=open(f"/home/claude/svg/{ord(c):05x}.svg",encoding='utf-8').read()
    ds=re.findall(r'<path[^>]*?\sd="([^"]+)"',svg)
    res=[]
    for d in ds:
        p=parse_path(d)
        L=sum(math.dist(a,b) for a,b in zip(p,p[1:]))
        n=max(4,min(16,int(L/6)+2))
        res.append([[round(x/109,3),round(y/109,3)] for x,y in resample(p,n)])
    return res

def lt(zh,en): return {"zh":zh,"en":en}
order=0
def nxt():
    global order; order+=1; return order

# Pitch accents (Kanjium, CC BY-SA 4.0)
acc={}
for line in open('/tmp/dl/accents.txt',encoding='utf-8'):
    p=line.rstrip('\n').split('\t')
    if len(p)>=3: acc.setdefault((p[0],p[1]),p[2])
def pitch(w,r):
    a=acc.get((w,r)) or acc.get((r,r))
    if not a: return None
    try: return [int(x) for x in a.replace('(','').replace(')','').split(',') if x.strip().isdigit()][:2] or None
    except: return None

kana_items=[]
for script,idx in (("hiragana",0),("katakana",1)):
    for row,items in kana.ROWS:
        for t in items:
            c=t[idx]
            kana_items.append({"id":f"ja.kana.{script}.{c}","script":script,"char":c,"romaji":t[2],"row":row,"order":nxt(),"strokes":strokes_for(c)})

kanji_items=[]
for (c,on,kun,zh,en,zf,comps,nzh,nen) in kanji.K:
    st=strokes_for(c)
    kanji_items.append({"id":f"ja.kanji.N5.{c}","level":"N5","char":c,"strokeCount":len(st),
      "onyomi":[x for x in on.split(',') if x],"kunyomi":[x for x in kun.split(',') if x],
      "meaning":lt(zh,en),"zhForm":zf,
      "compounds":[{"word":w,"reading":r,"meaning":lt(z,e)} for w,r,z,e in comps],
      "note":lt(nzh,nen) if nzh else None,"order":nxt(),"strokes":st})

notes={"大丈夫":("日语「大丈夫」是「没关系」，不是中文「男子汉」。","Means 'all right', not 'a real man' as in Chinese."),
       "勉強":("「勉強」是「学习」，不是中文「勉强」。","Means 'study', not 'reluctantly'."),
       "手紙":("「手紙」是「信」，不是「手纸」。","Means 'letter', not toilet paper."),
       "新聞":("「新聞」是「报纸」。新闻是「ニュース」。","Means 'newspaper'; news is ニュース."),
       "元気":("「元気」是「精神好」。","Means lively/healthy."),
       "先生":("「先生」是「老师」，不是「先生（Mr.）」。","Means 'teacher', not 'Mr.'."),
       "やさしい":("「易しい」简单；「優しい」温柔。","易しい = easy; 優しい = kind.")}
vocab_items=[]
my_words=set()
for w,r,zh,en,pos in vocab.V:
    n=notes.get(w); my_words.add(w)
    vocab_items.append({"id":f"ja.vocab.N5.{w}","level":"N5","word":w,"reading":r,"meaning":lt(zh,en),"pos":pos,
      "pitch":pitch(w,r),"note":lt(*n) if n else None,"order":nxt()})
import vocab_lists
zh={}
for fn in ("zh_a.txt","zh_b.txt","zh_c.txt"):
    for line in open(fn,encoding="utf-8"):
        if "|" in line:
            i,t=line.rstrip("\n").split("|",1); zh[int(i)]=t
mr={r:w for w,r,*_ in vocab.V}
lst=vocab_lists.load()
n54=[x for x in lst if x[0] in ("N5","N4") and x[1] not in my_words and not (x[2] in mr and mr[x[2]][0]==x[1][0])]
zh_by_key={(e,r):zh.get(i,"") for i,(l,e,r,m) in enumerate(n54)}
def has_kanji(t): return any('\u4e00'<=c<='\u9fff' for c in t)
used_ids={v["id"] for v in vocab_items}
for l,e,r,m in lst:
    if e in my_words or (r in mr and mr[r][0]==e[0]): continue
    z=zh_by_key.get((e,r),"")
    e2=e.split("、")[0].replace(" ",""); r2=r.split("、")[0].replace(" ","")
    if has_kanji(r2) and not has_kanji(e2): e2,r2=r2,e2
    if r2.endswith("する") and not e2.endswith("する"): r2=r2[:-2]
    vid=f"ja.vocab.{l}.{e2}"
    if vid in used_ids: vid=f"ja.vocab.{l}.{e2}・{r2}"
    if vid in used_ids: continue
    used_ids.add(vid)
    vocab_items.append({"id":vid,"level":l,"word":e2,"reading":r2,"meaning":lt(z,m),"pos":"",
      "pitch":pitch(e2,r2),"order":nxt()})

# ---- scene vocabulary ----
by_word={}
for v in vocab_items: by_word.setdefault(v["word"],[]).append(v)
scene_out=[]; scene_new=0; scene_zh=0
for sid,szh,sen,icon,lvl,words in scenes.parse():
    ids=[]
    for w,r,z,e in words:
        cands=by_word.get(w,[])
        hit=next((c for c in cands if c["reading"]==r),None) or (cands[0] if cands else None)
        if hit is None:
            vid=f"ja.vocab.{lvl}.{w}"
            if vid in used_ids: vid=f"ja.vocab.{lvl}.{w}・{r}"
            used_ids.add(vid)
            hit={"id":vid,"level":lvl,"word":w,"reading":r,"meaning":lt(z,e),"pos":"","pitch":pitch(w,r),"order":nxt()}
            vocab_items.append(hit); by_word.setdefault(w,[]).append(hit); scene_new+=1
        elif not hit["meaning"]["zh"]:
            hit["meaning"]["zh"]=z; scene_zh+=1
        if hit["id"] not in ids: ids.append(hit["id"])
    scene_out.append({"id":sid,"title":lt(szh,sen),"icon":icon,"vocab":ids})
print("scenes",len(scene_out),"words",sum(len(x["vocab"]) for x in scene_out),"new",scene_new,"zh filled",scene_zh)
sentence_out=[]
for i,(sc,chunked,z,e,focus) in enumerate(sentences.S):
    chunks=chunked.split("/")
    sentence_out.append({"id":f"ja.sentence.{sc}.{i+1:03d}","scene":sc,"ja":"".join(chunks),"chunks":chunks,
      "meaning":lt(z,e),"focus":focus})
def is_hira(c): return '\u3041'<=c<='\u309f'
def chunk_ja(s):
    """Split a sentence into phrase chunks after a particle that is followed by a non-hiragana word."""
    out=[]; cur=""
    for i,c in enumerate(s):
        cur+=c
        nxt_c=s[i+1] if i+1<len(s) else ""
        if c=="、" or c=="」":
            out.append(cur); cur=""; continue
        if c in "はがをにでへもとや" and nxt_c and not is_hira(nxt_c) and nxt_c not in "、。！？」ー" and len(cur)>1 and not is_hira(cur[-2]) or \
           (c in "はがをにでへもとや" and nxt_c and not is_hira(nxt_c) and nxt_c not in "、。！？」ー" and len(cur)>2):
            out.append(cur); cur=""
    if cur: out.append(cur)
    assert "".join(out)==s
    return out
def ex_obj(a,b,c):
    ch=chunk_ja(a)
    d={"ja":a,"zh":b,"en":c}
    if len(ch)>=3: d["chunks"]=ch
    return d

grammar_items=[]
for gid,pat,mzh,men,ezh,een,ex in grammar.G:
    grammar_items.append({"id":f"ja.grammar.N5.{gid}","level":"N5","pattern":pat,"meaning":lt(mzh,men),
      "explanation":lt(ezh,een),"examples":[ex_obj(a,b,c) for a,b,c in ex],"order":nxt()})

for lv,gid,pat,mzh,men,ezh,een,ex,_ in grammar2.G2:
    grammar_items.append({"id":f"ja.grammar.{lv}.{gid}","level":lv,"pattern":pat,"meaning":lt(mzh,men),
      "explanation":lt(ezh,een),"examples":[ex_obj(a,b,c) for a,b,c in ex],"order":nxt()})

def toks(s):
    out=[]; pos=0
    for m in re.finditer(r'\{([^|}]*)\|([^|}]*)\|([^|}]*)\|([^}]*)\}',s):
        if m.start()>pos: out.append({"t":s[pos:m.start()]})
        t,r,z,e=m.groups(); tok={"t":t,"g":lt(z,e)}
        if r: tok["r"]=r
        out.append(tok); pos=m.end()
    if pos<len(s): out.append({"t":s[pos:]})
    return out
passages=[]
for pid,tja,tzh,ten,body,qs in texts.PASSAGES:
    passages.append({"id":f"ja.passage.N5.{pid}","level":"N5","titleJa":tja,"title":lt(tzh,ten),"tokens":toks(body),
      "questions":[{"id":f"ja.passage.N5.{pid}.q{i+1}","prompt":q,"options":o,"answer":a} for i,(q,o,a) in enumerate(qs)]})
    assert "{" not in "".join(t["t"] for t in passages[-1]["tokens"]), pid

exercises=[]
for i,(p,ans,tag,g,zh,en) in enumerate(texts.FILL):
    exercises.append({"id":f"ja.ex.N5.fill{i+1:02d}","type":"fillBlank","prompt":p,"answers":ans,"tag":tag,
      "grammarRef":f"ja.grammar.N5.{g}","explanation":lt(zh,en)})
for i,(p,o,a,tag,g,zh,en) in enumerate(texts.MC):
    exercises.append({"id":f"ja.ex.N5.mc{i+1:02d}","type":"multipleChoice","prompt":p,"options":o,"answer":a,"tag":tag,
      "grammarRef":f"ja.grammar.N5.{g}","explanation":lt(zh,en)})

for lv,gid,*_r,exs in grammar2.G2:
    for j,(p,o,a,tag,zh_,en_) in enumerate(exs):
        import random as _r; rnd=_r.Random(gid); correct=o[a]; o=o[:]; rnd.shuffle(o); a=o.index(correct)
        exercises.append({"id":f"ja.ex.{lv}.{gid}.mc{j+1}","type":"multipleChoice","prompt":p,"options":o,"answer":a,"tag":tag,
          "grammarRef":f"ja.grammar.{lv}.{gid}","explanation":lt(zh_,en_)})

def dump(name,obj):
    with open(os.path.join(OUT,name),"w",encoding="utf-8") as f: json.dump(obj,f,ensure_ascii=False,separators=(",",":"))
def strip_none(lst): return [{k:v for k,v in d.items() if v is not None} for d in lst]
chars=set()
for v in vocab_items: chars.update(v["word"])
chars.add("ー")
strokes={}
for c in sorted(chars):
    fn=f"/home/claude/svg/{ord(c):05x}.svg"
    if os.path.exists(fn) and os.path.getsize(fn)>300:
        st=strokes_for(c)
        strokes[c]=[[[round(x,3),round(y,3)] for x,y in s_] for s_ in st]
dump("ja-strokes.json",strokes)
dump("ja-p1-kana.json",kana_items)
dump("ja-p1-kanji.json",strip_none(kanji_items))
dump("ja-vocab.json",strip_none(vocab_items))
dump("ja-p1-grammar.json",grammar_items)
dump("ja-p1-passages.json",passages)
dump("ja-p1-exercises.json",exercises)
dump("ja-scenes.json",scene_out)
dump("ja-sentences.json",sentence_out)
dump("ja-subject.json",{
 "id":"ja","title":lt("日语","Japanese"),
 "skills":["kana","kanji","vocab","grammar","reading","listening","writing","speaking"],
 "phases":[
  {"id":"p1","title":lt("基础 0→N5/N4","Foundations 0→N5/N4"),"months":3,"targets":{"kana":142,"kanji":300,"vocab":1500,"grammar":80}},
  {"id":"p2","title":lt("中级 N3→N2","Intermediate N3→N2"),"months":6,"targets":{"kanji":700,"vocab":4500,"grammar":200}},
  {"id":"p3","title":lt("学术日语与 EJU","Academic Japanese & EJU"),"months":5,"targets":{"kanji":1000,"vocab":3000,"grammar":120}},
  {"id":"p4","title":lt("考前冲刺","Exam sprint"),"months":4,"targets":{"vocab":1000,"grammar":40}}],
 "milestones":[
  {"id":"jlpt-n5","title":lt("JLPT N5","JLPT N5"),"month":2,"level":"N5"},
  {"id":"jlpt-n4","title":lt("JLPT N4","JLPT N4"),"month":3,"level":"N4"},
  {"id":"jlpt-n3","title":lt("JLPT N3","JLPT N3"),"month":6,"level":"N3"},
  {"id":"jlpt-n2","title":lt("JLPT N2","JLPT N2"),"month":9,"level":"N2"},
  {"id":"eju","title":lt("EJU 日语 300+","EJU Japanese 300+"),"month":14,"level":"N1"},
  {"id":"jlpt-n1","title":lt("JLPT N1","JLPT N1"),"month":16,"level":"N1"}],
 "packs":["ja-p1"]})
print(len(kana_items),len(kanji_items),len(vocab_items),len(grammar_items),len(passages),len(exercises))
print("strokes",len(strokes));print("pitch found",sum(1 for v in vocab_items if v["pitch"]),"/",len(vocab_items))
