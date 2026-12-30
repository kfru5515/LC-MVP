import sys,os,re
root=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..','src','ReplicatedStorage')+os.sep
mods=['MonsterData','ItemData','JobData','WorldMap','QuestData','CombatRules','CheonmaHall','Wanderers','Dungeons','WorldConfig','SectArts','CraftData','RobuxShop']
out=['local MODS = {}']
for m in mods:
    p=root+m+'.lua'
    if not os.path.exists(p): continue
    src=open(p).read()
    eq='='*6
    assert (']'+eq+']') not in src
    out.append('MODS[%r] = [%s[\n%s]%s]'%(m,eq,src,eq))
here=os.path.dirname(os.path.abspath(__file__))
out.append(open(os.path.join(here,'harness.luau')).read())
out.append('local load = loadModule')
out.append(open(os.path.join(here,'lib.luau')).read())
for extra in sys.argv[2:]:
    out.append(open(extra).read())
out.append(open(sys.argv[1]).read())
open(os.path.join(here,'bundle.luau'),'w').write('\n'.join(out))
