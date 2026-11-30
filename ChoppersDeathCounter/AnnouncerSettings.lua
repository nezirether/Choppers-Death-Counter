local _, CDC=...
local A=CDC.Announcer
local MODE_NAMES={selected='Selected sound',category='Random in category',all='Random: all sounds',favorites='Random favorites',silent='Silent'}
local ROWS=9

function A:ToggleSettings()
 CDC.Settings:ShowPage("announcer")
end

function A:ShowSubPage(page)
 if not self.optionsPage then return end
 self.subPage=page=='library' and 'library' or 'options'
 self.optionsPage:SetShown(self.subPage=='options')
 self.libraryPage:SetShown(self.subPage=='library')
 if self.subPage=='options' then self.optionsTab:Disable(); self.libraryTab:Enable()
 else self.optionsTab:Enable(); self.libraryTab:Disable() end
 self:RefreshLibrary()
end

local function button(parent,text,x,y,w,fn)
 local b=CreateFrame('Button',nil,parent,'UIPanelButtonTemplate'); b:SetSize(w,24); b:SetPoint('TOPLEFT',x,y); b:SetText(text); b:SetScript('OnClick',fn); return b
end

local function indexOf(list,value)
 for i,v in ipairs(list) do if v==value then return i end end
 return 1
end

local function modeLabel()
 local d=CDC.db
 if d.annMode=='category' then return 'Random: '..(CDC.Sounds.categoryName[d.annCategory] or 'category') end
 return MODE_NAMES[d.annMode] or MODE_NAMES.selected
end

local function cycleMode(delta)
 local modes=A.MODES
 CDC.db.annMode=modes[(indexOf(modes,CDC.db.annMode)-1+delta)%#modes+1]
 A:RefreshLibrary()
end

-- Filters offered by the library: all, favorites, then every category that has a sound.
local function filters()
 local list={'all','favorites'}
 for _,c in ipairs(CDC.Sounds.CATEGORIES) do if #CDC.Sounds:Filter(c.id,'')>0 then list[#list+1]=c.id end end
 return list
end

function A:SetFilter(filter)
 self.filter=filter; self.offset=0
 if CDC.Sounds.categoryName[filter] then CDC.db.annCategory=filter end
 self:RefreshLibrary()
end

-- Cycles All -> each provider that currently has sounds.
function A:CycleProvider()
 local list={'all'}
 for _,p in ipairs(CDC.Sounds:ActiveProviders()) do list[#list+1]=p.id end
 CDC.db.annProvider=list[indexOf(list,CDC.db.annProvider)%#list+1]
 self.offset=0; self:RefreshLibrary()
end

function A:ToggleFavorite(id)
 if not CDC.Sounds.byId[id] then return end
 local fav=CDC.db.favorites
 if fav[id] then fav[id]=nil else fav[id]=true end
 self:RefreshLibrary()
end

function A:Select(id)
 if not CDC.Sounds.byId[id] then return end
 CDC.db.annSound=id
 self:RefreshLibrary()
end

function A:Scroll(offset)
 local maximum=math.max(0,#(self.results or {})-ROWS)
 offset=CDC.Clamp(math.floor(offset+0.5),0,maximum)
 if offset~=self.offset then self.offset=offset; self:RefreshLibrary() end
end

function A:RefreshLibrary()
 if not self.rows then return end
 local d=CDC.db; local S=CDC.Sounds
 local results=S:Filter(self.filter,self.search,d.favorites,d.annProvider); self.results=results
 local maximum=math.max(0,#results-ROWS)
 self.offset=CDC.Clamp(self.offset,0,maximum)
 local name=self.filter=='all' and 'All Sounds' or self.filter=='favorites' and 'Favorites' or S.categoryName[self.filter]
 local total=#S:Filter(self.filter,'',d.favorites,d.annProvider)
 self.filterLabel:SetText(name..' ('..total..')')
 local selected=self:Selected()
 for i,row in ipairs(self.rows) do
  local sound=results[self.offset+i]; row.soundId=sound and sound.id
  row:SetShown(sound~=nil)
  if sound then
   row.text:SetText(sound.name)
   if selected and sound.id==selected.id then row.text:SetTextColor(1,0.55,0.15); row.mark:Show()
   else row.text:SetTextColor(1,0.88,0.69); row.mark:Hide() end
   row.favorite:SetChecked(d.favorites[sound.id]==true)
  end
 end
 if #results==0 then
  local message='No sounds match this search.'
  if self.search=='' and self.filter=='favorites' then message='No favorites yet. Tick the box beside a sound.'
  end
  self.status:SetText(message)
 else
  self.status:SetText((self.offset+1)..'-'..math.min(self.offset+ROWS,#results)..' of '..#results..'   |   tick = favorite')
 end
 self.refreshingScroll=true
 self.scroll:SetMinMaxValues(0,maximum); self.scroll:SetValue(self.offset); self.scroll:SetShown(maximum>0)
 self.refreshingScroll=false
 self.modeButton:SetText(modeLabel())
 if self.providerButton then self.providerButton:SetText('Source: '..(d.annProvider=='all' and 'All' or S.providerName[d.annProvider] or 'All')) end
 self.selectedLabel:SetText('Selected: '..(selected and selected.name or 'none'))
 self.optionsSound:SetText(modeLabel()..(d.annMode=='selected' and selected and (': '..selected.name) or ''))
end

local function createOptions(f)
 local opts={{'announce','Enable announcer'},{'annSelf','Personal deaths'},{'annParty','Group members'},{'annDungeon','Dungeons'},{'annRaid','Raids'},{'annBG','Battlegrounds / arenas'},{'annVisual','Visual announcements'},{'annAudio','Death audio'},{'annPermanent','Until resurrection'},{'annClass','Class-colored names'}}
 for i,v in ipairs(opts) do
  local key,label=v[1],v[2]; local b=CreateFrame('CheckButton',nil,f,'UICheckButtonTemplate'); b:SetSize(24,24); b:SetPoint('TOPLEFT',20+((i-1)%2)*210,-4-math.floor((i-1)/2)*28); b:SetChecked(CDC.db[key]); local t=CDC.Label(b,12,label); t:SetPoint('LEFT',b,'RIGHT',2,0); b:SetScript('OnClick',function(self) CDC.db[key]=not not self:GetChecked(); A:Refresh() end)
 end
 local label=CDC.Label(f,13,''); label:SetPoint('TOP',0,-152); label:SetWidth(390); label:SetWordWrap(false); A.optionsSound=label
 button(f,'<',20,-172,42,function() cycleMode(-1) end); button(f,'>',378,-172,42,function() cycleMode(1) end)
 button(f,'Choose sounds...',70,-172,300,function() A:ShowSubPage('library') end)
 button(f,'Preview',20,-202,190,function() A:Preview() end)
 local channel; channel=button(f,'Channel: '..CDC.db.annChannel,230,-202,190,function() CDC.db.annChannel=CDC.db.annChannel=='Master' and 'SFX' or 'Master'; channel:SetText('Channel: '..CDC.db.annChannel); local blocker=CDC.Sounds:Blocker(CDC.db.annChannel); if blocker then CDC.Print(blocker) end end)
 local function slider(key,text,y,min,max,step,callback)
  local t=CDC.Label(f,13,''); t:SetPoint('TOPLEFT',22,y); local s=CreateFrame('Slider',nil,f); s:SetSize(390,16); s:SetOrientation('HORIZONTAL'); s:SetThumbTexture(CDC.Texture(s,'OVERLAY','Thumb')); local track=CDC.Texture(s,'BACKGROUND','Track'); track:SetAllPoints(s); s:SetPoint('TOPLEFT',25,y-22); s:SetMinMaxValues(min,max); s:SetValueStep(step); s:SetValue(CDC.db[key]); t:SetText(text..': '..CDC.db[key]); s:SetScript('OnValueChanged',function(_,v) v=math.floor(v/step+0.5)*step; CDC.db[key]=v; t:SetText(text..': '..v); if callback then callback() end; A:Refresh() end)
 end
 slider('annSize','Text size',-236,14,40,1)
 slider('annDuration','Duration (seconds)',-284,1,15,1)
 slider('annY','Vertical position',-332,-250,300,10,function() A.display:ClearAllPoints(); A.display:SetPoint('CENTER',UIParent,'CENTER',CDC.db.annX,CDC.db.annY) end)
end

local function createLibrary(f)
 button(f,'<',20,0,32,function() local list=filters(); A:SetFilter(list[(indexOf(list,A.filter)-2)%#list+1]) end)
 button(f,'>',388,0,32,function() local list=filters(); A:SetFilter(list[indexOf(list,A.filter)%#list+1]) end)
 A.filterLabel=CDC.Label(f,14,''); A.filterLabel:SetPoint('TOP',0,-5)
 local searchLabel=CDC.Label(f,13,'Search'); searchLabel:SetPoint('TOPLEFT',22,-33)
 local box=CreateFrame('EditBox',nil,f,'InputBoxTemplate'); box:SetSize(330,20); box:SetPoint('TOPLEFT',84,-29); box:SetAutoFocus(false); box:SetMaxLetters(40)
 box:SetScript('OnTextChanged',function(self) local text=self:GetText() or ''; if text~=A.search then A.search=text; A.offset=0; A:RefreshLibrary() end end)
 box:SetScript('OnEnterPressed',function(self) self:ClearFocus() end)
 box:SetScript('OnEscapePressed',function(self) self:SetText(''); self:ClearFocus() end)
 A.searchBox=box
 local list=CreateFrame('Frame',nil,f); list:SetSize(400,ROWS*23); list:SetPoint('TOPLEFT',20,-55); list:EnableMouseWheel(true)
 list:SetScript('OnMouseWheel',function(_,delta) A:Scroll(A.offset-delta*3) end)
 A.list=list
 A.rows={}
 for i=1,ROWS do
  local row=CreateFrame('Button',nil,list); row:SetSize(376,23); row:SetPoint('TOPLEFT',0,-(i-1)*23)
  local favorite=CreateFrame('CheckButton',nil,row); favorite:SetSize(18,18); favorite:SetPoint('LEFT',0,0)
  favorite:SetNormalTexture(CDC.Texture(favorite,'ARTWORK','Box')); favorite:SetCheckedTexture(CDC.Texture(favorite,'OVERLAY','Checked'))
  favorite:SetScript('OnClick',function() if row.soundId then A:ToggleFavorite(row.soundId) end end)
  row.favorite=favorite
  row.mark=CDC.Texture(row,'BACKGROUND','Fill'); row.mark:SetPoint('TOPLEFT',24,-2); row.mark:SetPoint('BOTTOMRIGHT',0,2); row.mark:SetAlpha(0.25)
  row.text=CDC.Label(row,13,''); row.text:SetPoint('LEFT',28,0); row.text:SetWidth(340); row.text:SetJustifyH('LEFT'); row.text:SetWordWrap(false)
  local hover=CDC.Texture(row,'HIGHLIGHT','Fill'); hover:SetPoint('TOPLEFT',24,-2); hover:SetPoint('BOTTOMRIGHT',0,2); hover:SetAlpha(0.15)
  row:SetScript('OnClick',function(self) if self.soundId then A:Select(self.soundId) end end)
  A.rows[i]=row
 end
 local scroll=CreateFrame('Slider',nil,f); scroll:SetSize(14,ROWS*23); scroll:SetPoint('TOPLEFT',404,-55); scroll:SetOrientation('VERTICAL')
 local track=scroll:CreateTexture(nil,'BACKGROUND'); track:SetAllPoints(scroll); track:SetColorTexture(0.63,0.39,0.15,0.25)
 scroll:SetThumbTexture(CDC.Texture(scroll,'OVERLAY','Thumb')); scroll:GetThumbTexture():SetSize(13,24)
 scroll:SetMinMaxValues(0,0); scroll:SetValueStep(1); scroll:SetValue(0)
 scroll:SetScript('OnValueChanged',function(_,value) if not A.refreshingScroll then A:Scroll(value) end end)
 A.scroll=scroll
 A.status=CDC.Label(f,11,''); A.status:SetPoint('TOP',0,-266)
 A.selectedLabel=CDC.Label(f,13,''); A.selectedLabel:SetPoint('TOP',0,-284); A.selectedLabel:SetWidth(390); A.selectedLabel:SetWordWrap(false)
 button(f,'Preview',20,-303,130,function() local s=A:Selected(); if s then A:PlayById(s.id) end end)
 button(f,'Favorite',155,-303,110,function() local s=A:Selected(); if s then A:ToggleFavorite(s.id) end end)
 A.providerButton=button(f,'',270,-303,150,function() A:CycleProvider() end)
 local modeText=CDC.Label(f,13,'On death play:'); modeText:SetPoint('TOPLEFT',22,-337)
 button(f,'<',124,-332,32,function() cycleMode(-1) end); button(f,'>',388,-332,32,function() cycleMode(1) end)
 A.modeButton=button(f,'',160,-332,224,function() cycleMode(1) end)
end

function A:CreateSettings(f)
 local function tab(text,x,page) return button(f,text,x,0,150,function() A:ShowSubPage(page) end) end
 self.optionsTab=tab('Options',66,'options'); self.libraryTab=tab('Sound Library',224,'library')
 local options=CreateFrame('Frame',nil,f); options:SetSize(440,400); options:SetPoint('TOPLEFT',0,-30)
 local library=CreateFrame('Frame',nil,f); library:SetSize(440,400); library:SetPoint('TOPLEFT',0,-32)
 self.optionsPage,self.libraryPage=options,library
 self.filter=CDC.db.annCategory; self.offset=0; self.search=''
 createOptions(options)
 createLibrary(library)
 self:ShowSubPage('options')
end
