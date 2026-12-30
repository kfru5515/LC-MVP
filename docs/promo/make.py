from PIL import Image, ImageDraw, ImageFont, ImageFilter, ImageEnhance
SERIF='/usr/share/fonts/opentype/noto/NotoSerifCJK-Bold.ttc'
SANS='/usr/share/fonts/opentype/noto/NotoSansCJK-Black.ttc'
def font(p,size,idx=1): return ImageFont.truetype(p,size,index=idx)
def crop169(im, cx):
    h=im.height; w=int(h*16/9)
    x=max(0,min(im.width-w,int(cx*im.width-w/2)))
    return im.crop((x,0,x+w,h))
def prep(path,cx,out=(1920,1080)):
    im=Image.open(path).convert('RGB')
    im=crop169(im,cx).resize(out,Image.LANCZOS)
    im=im.filter(ImageFilter.UnsharpMask(radius=2,percent=60,threshold=2))
    im=ImageEnhance.Color(im).enhance(1.12); im=ImageEnhance.Contrast(im).enhance(1.06)
    return im
def shade(im, side='bottom', strength=210, frac=0.45):
    W,H=im.size; ov=Image.new('RGBA',im.size,(0,0,0,0)); d=ImageDraw.Draw(ov)
    n=int(H*frac) if side in('bottom','top') else int(W*frac)
    for i in range(n):
        a=int(strength*(i/n)**1.6)
        if side=='bottom': d.line([(0,H-1-(n-i)),(W,H-1-(n-i))],fill=(0,0,0,int(strength*((i)/n)**1.6)))
    if side=='bottom':
        ov=Image.new('RGBA',im.size,(0,0,0,0)); d=ImageDraw.Draw(ov)
        for y in range(H-n,H):
            t=(y-(H-n))/n; d.line([(0,y),(W,y)],fill=(0,0,0,int(strength*t**1.4)))
    elif side=='left':
        ov=Image.new('RGBA',im.size,(0,0,0,0)); d=ImageDraw.Draw(ov)
        for x in range(0,n):
            t=1-x/n; d.line([(x,0),(x,H)],fill=(0,0,0,int(strength*t**1.4)))
    return Image.alpha_composite(im.convert('RGBA'),ov)
GOLD=(246,206,120); WHITE=(250,244,232); RED=(214,70,48)
def text(d,xy,s,f,fill,anchor='la',stroke=4):
    d.text(xy,s,font=f,fill=fill,anchor=anchor,stroke_width=stroke,stroke_fill=(20,10,6))
def title_block(im, sub, tag=None, pos='bl'):
    d=ImageDraw.Draw(im); W,H=im.size
    x=80; y=H-90
    text(d,(x,y-150),'강호',font(SERIF,190),GOLD,'ls',6)
    tw=d.textlength('강호',font=font(SERIF,190))
    text(d,(x+tw+20,y-160),'江湖',font(SERIF,96),(230,180,96),'ls',5)
    text(d,(x+4,y-40),sub,font(SERIF,58),WHITE,'ls',4)
    if tag:
        f=font(SANS,40,1); tw=d.textlength(tag,font=f)
        d.rounded_rectangle([W-tw-110,50,W-50,124],radius=37,fill=RED+(235,),outline=(255,220,150),width=3)
        d.text((W-tw/2-80,87),tag,font=f,fill=WHITE,anchor='mm')
    return im
# 1 town
im=shade(prep('src_town.jpg',0.5),'bottom',225,0.5); title_block(im,'구파일방·오대세가의 무협 오픈월드 MMORPG','출시 기념 14일 경험치 1.5배'); im.convert('RGB').save('thumb1_town.jpg',quality=93)
# 2 skill
im=shade(prep('src_skill.jpg',0.5),'bottom',225,0.5)
d=ImageDraw.Draw(im); W,H=im.size
text(d,(80,H-190),'화려한 무공, 손맛 나는 전투',font(SERIF,96),GOLD,'ls',5)
text(d,(84,H-90),'검사 · 궁사 · 도사 · 문주 · 악사  다섯 직업 50가지 무공',font(SERIF,54),WHITE,'ls',4)
im.convert('RGB').save('thumb2_skill.jpg',quality=93)
# 3 cheonma
im=shade(prep('src_cheonma.jpg',0.48),'bottom',225,0.5)
d=ImageDraw.Draw(im)
text(d,(80,H-190),'천마신교를 토벌하라',font(SERIF,104),GOLD,'ls',5)
text(d,(84,H-90),'지역 보스 9종 · 강화 +11 · PK · 문파 점령전',font(SERIF,54),WHITE,'ls',4)
im.convert('RGB').save('thumb3_cheonma.jpg',quality=93)
# 4 launch event on heuksa
im=shade(prep('src_boss.jpg',0.45),'bottom',235,0.62)
d=ImageDraw.Draw(im)
text(d,(80,H-300),'출시 기념 이벤트',font(SERIF,110),GOLD,'ls',5)
text(d,(84,H-190),'14일 동안 모든 사냥 경험치 1.5배',font(SERIF,64),WHITE,'ls',4)
text(d,(84,H-95),'기간 중 접속하면 영구 칭호 〔개국공신〕 + 출시 선물',font(SERIF,56),(255,214,140),'ls',4)
im.convert('RGB').save('thumb4_launch.jpg',quality=93)
# icon 512
src=Image.open('src_town.jpg').convert('RGB')
c=src.crop((560,120,560+440,120+440)).resize((512,512),Image.LANCZOS)
c=ImageEnhance.Brightness(c).enhance(0.62); c=ImageEnhance.Color(c).enhance(1.1)
ov=Image.new('RGBA',(512,512),(0,0,0,0)); d=ImageDraw.Draw(ov)
for r in range(256,0,-1):
    pass
c=c.convert('RGBA')
# vignette
vg=Image.new('L',(512,512),0); dv=ImageDraw.Draw(vg)
for i in range(60):
    dv.rounded_rectangle([i,i,511-i,511-i],radius=60,outline=int(200*(1-i/60)),width=1)
c=Image.alpha_composite(c,Image.merge('RGBA',[Image.new('L',(512,512),0)]*3+[vg]))
d=ImageDraw.Draw(c)
d.rounded_rectangle([14,14,497,497],radius=56,outline=GOLD,width=8)
text(d,(256,228),'江湖',font(SERIF,210),GOLD,'mm',8)
text(d,(256,410),'강호',font(SERIF,92),WHITE,'mm',6)
c.convert('RGB').save('icon_512.png')
print('done')
