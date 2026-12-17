import re, json, csv, glob, os, statistics as st
D="../freqzip/freq/"
sets=[ # label, nominal Hz, file, note
("0.02 Hz",0.02,"f0p02Hz"),("0.05 Hz",0.05,"f0p05Hz"),("0.2 Hz",0.2,"f0p2Hz"),("0.5 Hz",0.5,"f0p5Hz"),
("1 Hz",1,"f1Hz"),("10 Hz",10,"f10Hz"),("100 Hz",100,"f100Hz"),("1 kHz",1e3,"f1kHz"),("10 kHz",1e4,"f10kHz"),
("100 kHz",1e5,"f100kHz"),("1 MHz",1e6,"f1MHz"),("5 MHz",5e6,"f5MHz"),("10 MHz",1e7,"f10MHz"),("20 MHz",2e7,"f20MHz"),("25 MHz",2.5e7,"f25MHz"),
("1 kHz d30",1e3,"f1kHz_d30"),("1 kHz d70",1e3,"f1kHz_d70"),("1 MHz d30",1e6,"f1MHz_d30"),("1 MHz d70",1e6,"f1MHz_d70"),
("0.011 Hz",0.011,"f0p011Hz"),("25 kHz",2.5e4,"f25kHz"),("49 kHz",4.9e4,"f49kHz_b"),("49 kHz (COUNT, from above)",4.9e4,"f49kHz_hyst"),("1 kHz (calibrated)",1e3,"f1kHz_cal")]
pat=re.compile(r'\| VALID (\S+)\s+q=(\d+) uHz\s+N=(\d+)(?:\s+win=(\d+)ms)?.*?age=(\d+) ms.*?ovr=(\d+)\s+CPU=([\d.]+)%')
rows=[];stats=[]
for lab,nom,fn in sets:
    lines=[l for l in open(D+fn+".txt",errors="ignore") if "| VALID" in l]
    # drop leading stale lines whose frequency is clearly far from nominal (buffer remnants)
    recs=[]
    for l in lines:
        m=pat.search(l)
        if not m: continue
        mode,q,N,win,age,ovr,cpu=m.groups(); q=int(q)/1e6
        recs.append(dict(label=lab,file=fn,nominal=nom,mode=mode,f=q,N=int(N),win=int(win) if win else 0,age=int(age),ovr=int(ovr),cpu=float(cpu)))
    stale=[r for r in recs if abs(r["f"]-nom)/nom>0.02]
    recs=[r for r in recs if abs(r["f"]-nom)/nom<=0.02]
    # distinct readings
    dist=[];prev=None
    for r in recs:
        k=(r["f"],r["N"])
        if k!=prev: dist.append(r)
        prev=k
    for r in recs: rows.append(r)
    use=dist
    e=[(r["f"]-nom)/nom*1e6 for r in use]   # ppm
    ea=[(r["f"]-nom)/nom*1e6 for r in recs]
    s=dict(label=lab,file=fn,nominal=nom,mode="/".join(sorted(set(r["mode"] for r in recs))),
      lines=len(recs),distinct=len(dist),stale=len(stale),
      fmin=min(r["f"] for r in recs),fmax=max(r["f"] for r in recs),fmean=st.mean(r["f"] for r in recs),
      mean_ppm=st.mean(ea),sd_ppm=st.pstdev(ea),worst_ppm=max(abs(x) for x in ea),
      within2=sum(1 for r in recs if abs(r["f"]-nom)/nom<=0.02),
      cpu=max(r["cpu"] for r in recs),win=max(r["win"] for r in recs),ovr_last=recs[-1]["ovr"])
    stats.append(s)
json.dump(stats,open("stats.json","w"),indent=1)
with open("readings.csv","w",newline="") as f:
    w=csv.DictWriter(f,fieldnames=list(rows[0].keys()));w.writeheader();w.writerows(rows)
for s in stats:
    print(f'{s["label"]:10s} {s["mode"]:12s} lines={s["lines"]:4d} dist={s["distinct"]:4d} stale={s["stale"]} mean={s["mean_ppm"]:+7.1f}ppm sd={s["sd_ppm"]:6.1f} worst={s["worst_ppm"]:7.1f}ppm cpu={s["cpu"]} win={s["win"]}')
