"""Render Muslim Prime packs with Pillow 13 (RAQM + WebP) on macOS."""
from PIL import Image, ImageDraw, ImageFont
from pathlib import Path
from math import pi, sin, cos
import json

out = Path("assets/stickers")
out.mkdir(exist_ok=True)
packs = [
("daily","Everyday faith","✨","الحمد لله|ما شاء الله|سبحان الله|إن شاء الله|بسم الله|الله أكبر|أستغفر الله|توكلت على الله|يا رب|بإذن الله|Alhamdulillah|Masha Allah|Insha Allah|Subhan Allah|Bismillah|Allahu Akbar|Astaghfirullah|Allah knows best|All praise to Allah|By Allah’s grace"),
("salam","Greetings","🌷","السلام عليكم|وعليكم السلام|صباح الخير|مساء الخير|أهلا وسهلا|مرحبا|في أمان الله|مع السلامة|صباح النور|مساء النور|Assalamu Alaikum|Wa Alaikum Assalam|Salam!|Peace be upon you|Good morning|Have a blessed day|Welcome home|Good night|Until next time|Stay blessed"),
("dua","Duas for you","🤲","جزاك الله خيرا|بارك الله فيك|حفظك الله|شفاك الله|وفقك الله|تقبل الله منك|آمين يا رب|اللهم آمين|الله يسعدك|رزقك الله خيرا|JazakAllahu khayran|May Allah bless you|May Allah protect you|May Allah heal you|May Allah guide us|May Allah forgive us|May Allah accept it|May Allah grant ease|May Allah reward you|Ameen ya Rabb"),
("friday","Blessed Friday","🕌","جمعة مباركة|يوم الجمعة|سورة الكهف|ساعة إجابة|اللهم صل على محمد|لا تنس الدعاء|أكثروا من الصلاة على النبي|جمعة طيبة|Jumu’ah Mubarak|Blessed Friday|Time for Jumu’ah|Read Surah Al-Kahf|Remember me in dua|Send salawat today|See you at the masjid|Friday blessings|Make time for dua|Let’s go early|Give sadaqah today|Spread salaam"),
("ramadan","Ramadan nights","🌙","رمضان مبارك|رمضان كريم|تقبل الله صيامكم|إفطارا شهيا|وقت السحور|صلاة التراويح|ليلة القدر|اللهم إنك عفو تحب العفو فاعف عني|Ramadan Mubarak|Ramadan Kareem|Iftar time!|Wake up for suhoor|I’m fasting|Join us for iftar|Taraweeh tonight?|The last ten nights|Seek Laylat al-Qadr|May Allah accept our fast|Dates and water|Time for Quran"),
("eid","Eid celebrations","🎉","عيد مبارك|عيد سعيد|تقبل الله منا ومنكم|كل عام وأنتم بخير|عيد الفطر مبارك|عيد الأضحى مبارك|عساكم من عواده|فرحة العيد|Eid Mubarak!|Happy Eid!|Eid al-Fitr Mubarak|Eid al-Adha Mubarak|Eid hugs|Eid prayer time|Eidi please!|Enjoy the feast|Eid with family|Sending Eid wishes|Blessings to your family|See you after Eid prayer"),
("comfort","Comfort & hope","💛","لا تحزن|الله معك|صبر جميل|الحمد لله على كل حال|حسبنا الله ونعم الوكيل|طهور إن شاء الله|إنا لله وإنا إليه راجعون|رحمه الله|You’re in my duas|Allah is near|Hold on to hope|Have sabr|Trust in Allah|Allah hears you|With hardship comes ease|Take heart|You’re not alone|One day at a time|Here for you|May Allah bring peace"),
("prayer","Time to pray","🕌","حي على الصلاة|حي على الفلاح|صلاة الفجر|صلاة الظهر|صلاة العصر|صلاة المغرب|صلاة العشاء|تقبل الله|Time for salah|Fajr time|Dhuhr time|Asr time|Maghrib time|Isha time|Let’s pray together|Making wudu|Off to the masjid|Back after salah|Don’t forget Witr|Tahajjud time"),
("joy","Good news","🌸","مبروك|ألف مبروك|تبارك الله|ما شاء الله تبارك الله|بارك الله لكما|حج مبرور|عمرة مقبولة|حمدا لله على السلامة|Congratulations!|So happy for you|Nikah Mubarak|Hajj Mubarak|Umrah Mubarak|Welcome little one|Bless your new home|Safe travels|Proud of you|Wonderful news!|What a blessing!|So grateful"),
("glow","Little lights","⭐","آمين|يا الله|الحمد لله دائما|نور على نور|سبحان الله وبحمده|الله كريم|شكرا لله|ربي زدني علما|Ameen!|Sabr|Shukr|Tawakkul|Barakah|Ihsan|Sakina|Ya Rabb!|Keep making dua|Choose kindness|Peace and blessings|Faith over fear")
]
colors = "104D46 943950 324881 1D6173 392C65 922E55 854722 164965 7C365D 183A59".split()
accents = "82E4C7 FFACAD BFC7FF 9BEDFF D5B7FF FFAD88 FFBCA0 9DDFF2 FFB4D6 85F4ED".split()
gold = '#FFD170'
white = '#FFFDF1'
def star(x,y,r,n=4):
    return [(x+sin(i*pi/n)*r*(.36 if i%2 else 1),y-cos(i*pi/n)*r*(.36 if i%2 else 1)) for i in range(n*2)]

def emblem(draw,k,x,y,s,bg,a):
    def box(l,t,r,b):
        return (x+l*s,y+t*s,x+r*s,y+b*s)
    def oval(*args):
        draw.ellipse(box(*args[:4]),args[4])
    if k in (0,4,9):
        oval(-40,-40,40,40,gold)
        oval(-14,-49,48,13,bg)
        draw.polygon(star(x+22*s,y-16*s,19*s,5),a)
    elif k in (1,8):
        for i in range(8):
            u,v=26*cos(i*pi/4),26*sin(i*pi/4)
            oval(u-14,v-14,u+14,v+14,a)
        oval(-16,-16,16,16,gold)
    elif k in (2,6):
        for u in [-19,19]: oval(u-23,-32,u+23,14,a)
        draw.polygon([box(u,v,u,v)[:2] for u,v in [(-40,0),(40,0),(0,40)]],a)
        draw.polygon(star(x-20*s,y-15*s,10*s),white)
    elif k in (3,7):
        draw.rectangle(box(-30,5,30,33),a)
        draw.pieslice(box(-31,-25,31,36),180,360,gold)
        draw.rectangle(box(-4,-36,4,-20),gold)
        for u in [-42,42]:
            draw.rectangle(box(u-5,-15,u+5,33),a)
            oval(u-6,-24,u+6,-13,gold)
        oval(-10,11,10,31,bg)
        draw.rectangle(box(-10,21,10,34),bg)
    else:
        draw.rectangle(box(-34,-10,34,36),a)
        draw.rectangle(box(-40,-16,40,-3),gold)
        draw.rectangle(box(-6,-15,6,36),gold)
        for u in [-13,13]:
            oval(u-13,-38,u+13,-12,gold)
            oval(u-6,-31,u+6,-19,bg)

def lettering(t):
    ar=ord(t[0])>1500
    face='assets/NotoNaskh.ttf' if ar else '/System/Library/Fonts/Supplemental/Arial Rounded Bold.ttf'
    words=t.split()
    for size in range(100 if ar else 88,20,-2):
        f=ImageFont.truetype(face,size)
        lines=['']
        for w in words:
            if f.getlength(w)>390:break
            line=(lines[-1]+' '+w).strip()
            if f.getlength(line)>390: lines.append(w)
            else: lines[-1]=line
        else:
            bounds=[f.getbbox(line) for line in lines]
            h=sum(b[3]-b[1]+10 for b in bounds)
            if h<203:return f,lines,bounds,h,ar
    raise ValueError(t)

logo = Image.open("assets/prime_launcher.png").convert("RGBA").resize((64,64), Image.Resampling.LANCZOS)
mask = Image.new("L",(64,64))
ImageDraw.Draw(mask).ellipse((0,0,63,63),255)
logo.putalpha(mask)
def watermark(im,y):
    d=ImageDraw.Draw(im)
    d.ellipse((222,y-34,290,y+34),gold)

    im.alpha_composite(logo,(224,y-32))
    return im

def artwork(p,i,t,phase):
    bg='#'+colors[(p+i%3*3)%10]
    a='#'+accents[(p+i%3*3)%10]
    im=Image.new('RGBA',(512,512))
    d=ImageDraw.Draw(im)
    f,lines,bounds,h,ar=lettering(t)
    style=(p+i)%5
    radius=[94,140,68,114][i%4]
    if style==1:
        for stroke,c in [(32,white),(23,bg),(1,white)]:
            y=276-h/2
            if stroke>2: d.ellipse((187+32-stroke,25+32-stroke,325-32+stroke,163-32+stroke),c)
            for j,(line,(l,top,r,b)) in enumerate(zip(lines,bounds)):
                d.text((256-(r+l)/2,y-top),line,c if stroke>2 or not j else a,font=f,stroke_width=stroke,stroke_fill=c if stroke>2 or not j else a)
                y+=b-top+10
        emblem(d,p,256,94,1.15,bg,a)
        for side in [-1,1]:
            for x,y0 in [(107,90),(87,276+h/2+46)]:
                for r,c in [(29,white),(21,gold)]:
                    d.polygon(star(256+side*x,y0,r+5*sin(phase)),c)
        return watermark(im,435)
    for inset,c in [(0,white),(10,bg),(21,gold),(25,bg)]:
        if style==2:
            d.ellipse((18+inset,23+inset,494-inset,491-inset),c)
            d.rounded_rectangle((17+inset,123+inset,495-inset,409-inset),70-inset,c)
        elif style==3:
            d.rounded_rectangle((17+inset,140+inset,495-inset,458-inset),64-inset,c)
            d.pieslice((50+inset,38+inset,462-inset,343-inset),180,360,c)
        elif style==4:
            d.rounded_rectangle((18+inset,68+inset,494-inset,451-inset),130-inset,c)
            for x in [131,256,381]:
                for y in [130,385]:
                    d.ellipse((x-95+inset,y-95+inset,x+95-inset,y+95-inset),c)
        else:
            d.rounded_rectangle((17+inset,48+inset,495-inset,464-inset),radius-inset,c)
    d.ellipse((188,16,324,152),white)
    d.ellipse((198,26,314,142),bg)
    emblem(d,p,256,90,1,bg,a)
    for sign in [-1,1]:
        for j in range(3):
            r=(18 if j==1 else 9)*(1+.36*sin(phase+j*2))
            d.polygon(star(256+sign*(86+j*38),111+(j%2)*16,r),gold if j==1 else a)
        d.line((256+sign*40,404,256+sign*117,404),a,4)
        d.polygon(star(256+sign*123,404,10),a)

    y=270-h/2
    for j,(line,(l,top,r,b)) in enumerate(zip(lines,bounds)):
        d.text((256-(r+l)/2,y-top),line,white if j==0 else a,font=f,stroke_width=1 if ar else 0)
        y+=b-top+10
    return watermark(im,410)
catalog=[]
sheet=Image.new('RGB',(1000,500),'#e1e6df')
for p,(key,title,emoji,raw) in enumerate(packs):
    labels=raw.split('|')
    assert len(labels)==len(set(labels))==20
    key='mp_'+key
    tray=Image.new('RGBA',(96,96))
    d=ImageDraw.Draw(tray)
    d.ellipse((0,0,95,95),'#'+colors[p])
    emblem(d,p,48,48,.9,'#'+colors[p],'#'+accents[p])
    tray.save(out/(key+'.png'))
    animated=p==9
    catalog.append(dict(id=key,name=title,emoji=emoji,labels=labels,animated=animated))
    for i,t in enumerate(labels):
        frames=[artwork(p,i,t,j*pi/4) for j in range(8 if animated else 1)]
        path=out/f'{key}_{i}.webp'
        frames[0].save(path,lossless=True,save_all=True,append_images=frames[1:],duration=130,loop=0)
        assert path.stat().st_size < (500 if animated else 100)*1024
        if i in (0,1,9,11,16):
            thumb=frames[0].resize((100,100))
            sheet.paste(thumb,((p%2*5+[0,1,9,11,16].index(i))*100,p//2*100),thumb)
# The name packs are rendered separately by name_stickers.py.
manifest = out / 'packs.json'
if manifest.exists():
    catalog.extend(p for p in json.loads(manifest.read_text(encoding='utf8'))
                   if p['id'].startswith('mp_names_'))
manifest.write_text(json.dumps(catalog,ensure_ascii=False,indent=2)+'\n',encoding='utf8')
sheet.save('.runtime/stickers.png')
