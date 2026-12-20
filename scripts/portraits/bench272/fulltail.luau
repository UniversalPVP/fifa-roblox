local shard, nshards, size=...
local all,assignments=P.ClubPortraits.catalogue()
local ids={}
local G=P.FootballerFaceGeometry
local H=P.FootballerHair
local priority={J709187=1,J560725=2,J1004725=3}
local cats={['0']=5,['t']=6,['l']=7,['w']=8,['b']=9,['m']=10,['k']=11,['p']=12}
for uid in all do local p=P.HairProfiles.get(uid) local cat=p and p.category or "-" table.insert(ids,{uid,priority[uid] or cats[cat] or 20,cat})end
table.sort(ids,function(a,b)return if a[2]~=b[2] then a[2]<b[2] else a[1]<b[1] end)
local function prep(uid)
 local look=P.ClubPortraits.get(uid)
 local t=G.clubHead(0,look.morph,look)
 local f=.638
 local skin=colour(look)
 local hair=look.hair
 local style=look.cut
 t.complexion=skin
 t.hairRoots=H.roots(style,t)
 if t.hairRoots then
  local shaved=t.fitHair and t.fitHair.category=='0'
  local clip=t.fitHair and t.fitHair.category=='b'
  t.rootStrength=if shaved then .058 elseif clip then t.fitHair.density or .94 elseif style==13 then .68 else .98
  local function channel(base,tint)return math.clamp(tint/math.max(base,.06),.025,.97)end
  local c=(t.tune and t.tune.root) or hair
  t.clipTexture=not t.pilot267 and t.sections~=nil and not shaved and not clip and not t.sculptId and c.R<.53 and c.G<.48
  t.rootTone=Color3.new(channel(skin.R,c.R),channel(skin.G,c.G),channel(skin.B,c.B))
 end
 local hue=hair:Lerp(Color3.fromRGB(54,39,30),.08)
 if style==57 or style==34 or (style>=17 and style<=32) or style==99 then
   hue=hair:Lerp(skin,if t.sections then .038 elseif style==57 then .245 else .123)
 elseif style==106 then hue=hair:Lerp(Color3.fromRGB(105,86,71),.39)
 elseif style==13 then hue=skin:Lerp(hair,if t.fitHair and (t.fitHair.category=='0' or t.fitHair.category=='b') then 1 elseif t.sections then .86 else .24)
 end
 if t.contour and t.contour.cut==style and style~=106 then hue=hair end
 local dir=if look.morph.base%2==0 then 1 else -1
 return t,hue,style,dir
end
local function run(uid,far,t,hue,style,dir)
 local g=P.GarmentMesh.new()
 local h=P.GarmentMesh.new()
 local f=.638
 local start=os.clock()
 G.build(h,t,f,far)
 local mid=os.clock()
 H.build(g,f,far,t,if far then hue:Lerp(Color3.new(),.14) else hue,style,dir,true)
 local stop=os.clock()
 local uv=0
 local minY,maxY,maxX,minZ,maxZ=1,-1,0,1,-1
 for _,pt in g.points do
  assert(pt.normal.Magnitude<math.huge,"normal")
  local v=pt.p
  assert(v.Magnitude<1,"bound")
  assert(type(pt.shade)=="table","color")
  minY,maxY=math.min(minY,v.Y),math.max(maxY,v.Y)
  maxX=math.max(maxX,math.abs(v.X))
  minZ,maxZ=math.min(minZ,v.Z),math.max(maxZ,v.Z)
 end
 for _,face in g.faces do for j=1,3 do
 local pt=g.points[face[j]]
 assert(pt,"index")
  if far and face[4] then
   assert(g.project and g.project(pt.p,face[4]),"far mesh requested a missing UV")
  end
 if g.project and not far then local tex=g.project(pt.p,face[4]);assert(tex and tex.Magnitude<2,"uv") uv+=1 end
 end end
 local p=t.fitHair or {}
 local function snap(x)return math.round(x*10000)/10000 end
 print(uid,p.category or "-",p.growth or "-",style,far and "far" or "near", #g.points, #g.faces,#h.faces,uv,snap((mid-start)*1000),snap((stop-mid)*1000),snap(minY),snap(maxY),snap(maxX),snap(minZ),snap(maxZ),g.axes.Longueurs and 1 or 0)
end
for i,r in ids do
 if i>tonumber(size) then break end
 if (i-1)%tonumber(nshards)~=tonumber(shard) then continue end
 local uid=r[1]
 local ok,t,hue,style,dir=pcall(prep,uid)
 if not ok then print("FAIL",uid,"prep",t) continue end
 for _,far in {false,true}do
 local valid,err=pcall(run,uid,far,t,hue,style,dir)
 if not valid then print("FAIL",uid,far and "far" or "near",err) end
 end
end
