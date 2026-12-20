local P={SquadSculpt={depth=function()return 0 end}}
local script={Parent=P}
local game={GetService=function()return {PleinAxe=P}end}
local function require(v)return v or {}end
local v={}
v.__index=function(x,k)
if k=='Magnitude' then return math.sqrt(x.X^2+x.Y^2+x.Z^2) end
if k=='Unit' then return x/x.Magnitude end
return v[k]
end
function v.new(x,y,z)return setmetatable({X=x or 0,Y=y or 0,Z=z or 0},v)end
function v.__add(x,y)return v.new(x.X+y.X,x.Y+y.Y,x.Z+y.Z)end
function v.__sub(x,y)return v.new(x.X-y.X,x.Y-y.Y,x.Z-y.Z)end
function v.__unm(x)return v.new(-x.X,-x.Y,-x.Z) end
function v.__mul(x,y)
 if type(x)=='number' then x,y=y,x end
 if type(y)=='number'then return v.new(x.X*y,x.Y*y,x.Z*y)end
 return v.new(x.X*y.X,x.Y*y.Y,x.Z*y.Z)
end
function v.__div(x,y)return x*(1/y)end
function v:Dot(y)return self.X*y.X+self.Y*y.Y+self.Z*y.Z end
function v:Cross(y)return v.new(self.Y*y.Z-self.Z*y.Y,self.Z*y.X-self.X*y.Z,self.X*y.Y-self.Y*y.X)end
function v:Lerp(y,t)return self+(y-self)*t end
function v:Min(y)return v.new(math.min(self.X,y.X),math.min(self.Y,y.Y),math.min(self.Z,y.Z))end
function v:Max(y)return v.new(math.max(self.X,y.X),math.max(self.Y,y.Y),math.max(self.Z,y.Z))end
v.one=v.new(1,1,1) v.zero=v.new() v.xAxis=v.new(1) v.yAxis=v.new(0,1) v.zAxis=v.new(0,0,1)
local Vector3,Vector2=v,v
local Color3={}
function Color3.new(r,g,b) return setmetatable({R=r or 0,G=g or 0,B=b or 0},{__index=Color3}) end
function Color3.fromRGB(r,g,b) return Color3.new(r/255,g/255,b/255) end
function Color3:Lerp(c,t) return Color3.new(self.R*(1-t)+c.R*t,self.G*(1-t)+c.G*t,self.B*(1-t)+c.B*t) end
local function typeof(t) return type(t)=='table' and t.R and "Color3" or type(t)end
local Random={};Random.__index=Random
function Random.new(seed)return setmetatable({x=math.abs(seed)%2147483647+1},Random) end
function Random:NextNumber(a,b)self.x=self.x*48271%2147483647 return (a or 0)+((b or 1)-(a or 0))*self.x/2147483647 end
function Random:NextInteger(a,b)return math.floor(self:NextNumber(a,b+1))end
