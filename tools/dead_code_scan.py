"""Dead-code and duplicate scan for Fumble (heuristic, word counts).

Usage: python tools/dead_code_scan.py [report.txt]
Reports: symbols declared in scripts/ that nothing else references (dead),
that only tests or tools reference, scripts referenced by at most one other
file, and identical function bodies (>= 6 lines). Names shared across files
(e.g. `seat`) are never reported - the scan is conservative, not complete.
"""
import re, os, sys, json, collections, hashlib
root = "."
def files(d, exts):
    for dp, dn, fn in os.walk(os.path.join(root, d)):
        if '.godot' in dp or 'addons' in dp: continue
        for f in fn:
            if f.endswith(exts): yield os.path.join(dp, f)
src = list(files('scripts', ('.gd',)))
tests = list(files('test', ('.gd',)))
tools = list(files('tools', ('.gd',)))
scenes = list(files('.', ('.tscn','.tres','.gdshader','.cfg','.godot')))
scenes = [s for s in scenes if not s.startswith(os.path.join(root,'test')) ]
text = {f: open(f, encoding='utf-8', errors='ignore').read() for f in set(src+tests+tools+scenes)}
word = re.compile(r'[A-Za-z_][A-Za-z0-9_]*')
cnt = {k: collections.Counter(word.findall(v)) for k,v in text.items()}
decl = re.compile(r'^(?:static\s+)?(func|const|var|signal|class_name|enum)\s+([A-Za-z_][A-Za-z0-9_]*)', re.M)
VIRT = {'_ready','_process','_physics_process','_input','_unhandled_input','_init','_draw','_notification','_gui_input','_exit_tree','_enter_tree','_to_string','_get_minimum_size','_integrate_forces','_get','_set','_get_property_list','_unhandled_key_input','_shortcut_input','_make_custom_tooltip','_has_point','_can_drop_data','_drop_data','_get_drag_data','_validate_property','_physics_process'}
out = {'dead':[], 'testonly':[], 'toolonly':[]}
per_file = collections.Counter()
for f in src:
    for m in decl.finditer(text[f]):
        kind, name = m.groups()
        if name in VIRT: continue
        tot_src = sum(cnt[g][name] for g in src) + sum(cnt[g][name] for g in scenes)
        tot_test = sum(cnt[g][name] for g in tests)
        tot_tool = sum(cnt[g][name] for g in tools)
        rel = os.path.relpath(f, root).replace(os.sep,'/')
        line = text[f][:m.start()].count('\n')+1
        if tot_src <= 1:
            key = 'dead' if tot_test==0 and tot_tool==0 else ('testonly' if tot_test else 'toolonly')
            out[key].append((rel, line, kind, name, tot_test, tot_tool))
            per_file[(rel,key)] += 1
for k in out:
    print(f'### {k}: {len(out[k])}')
with open((sys.argv[1] if len(sys.argv) > 1 else "dead_code_report.txt"),'w',encoding='utf-8') as fh:
    for k in out:
        fh.write(f'### {k} ({len(out[k])})\n')
        for r in sorted(out[k]): fh.write(f'{r[0]}:{r[1]} {r[2]} {r[3]} tests={r[4]} tools={r[5]}\n')
print('### per file (dead+testonly)')
agg = collections.Counter()
for (rel,key),n in per_file.items():
    if key!='toolonly': agg[rel]+=n
for rel,n in agg.most_common(40): print(n, rel)

# --- file usage and duplicates ---
def walk(d, ext):
    for dp,dn,fn in os.walk(d):
        if ".godot" in dp or "addons" in dp: continue
        for f in fn:
            if f.endswith(ext): yield os.path.join(dp,f).replace(os.sep,"/")
src=list(walk('scripts','.gd')); tests=list(walk('test','.gd')); tools=list(walk('tools','.gd'))
scenes=[s for s in list(walk('.','.tscn'))+list(walk('.','.tres')) if not s.startswith('./test')]
T={f:open(f,encoding='utf-8',errors='ignore').read() for f in src+tests+tools+scenes}
print('## file usage (class_name / path refs outside own file)')
for f in src:
    m=re.search(r'^class_name\s+(\w+)',T[f],re.M)
    base=os.path.basename(f)
    keys=[base]+([m.group(1)] if m else [])
    def refs(group): return sum(1 for g in group if g!=f and any(re.search(r'\b'+re.escape(k)+r'\b',T[g]) for k in keys))
    s=refs(src+scenes); t=refs(tests); o=refs(tools)
    if s<=1: print(f'{f}: src/scenes={s} tests={t} tools={o}')
print('## duplicate function bodies (>=6 lines, across or within files)')
fn=re.compile(r'^((?:static\s+)?func\s+(\w+)[^\n]*\n)((?:(?:\t|    )[^\n]*\n|\s*\n)+)',re.M)
H=collections.defaultdict(list)
for f in src:
    for m in fn.finditer(T[f]):
        body=[l.strip() for l in m.group(3).splitlines() if l.strip() and not l.strip().startswith('#')]
        if len(body)<6: continue
        h=hashlib.md5('\n'.join(body).encode()).hexdigest()
        H[h].append((f,T[f][:m.start()].count('\n')+1,m.group(2),len(body)))
for h,v in sorted(H.items(),key=lambda kv:-kv[1][0][3]):
    if len(v)>1: print(v[0][3],'lines:',' | '.join(f'{a}:{b} {c}' for a,b,c,_ in v))
