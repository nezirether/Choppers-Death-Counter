local _, CDC = ...
local A = {seen={}, active={}}
CDC.Announcer=A
A.MODES = {'selected','category','all','favorites','silent'}
local function dead(u) return not UnitIsFeignDeath(u) and (UnitIsDead(u) or UnitIsGhost(u)) end
local function allowed(u)
 local d=CDC.db
 if not d.announce then return false end
 local _, kind=IsInInstance()
 if kind=='pvp' or kind=='arena' then if not d.annBG then return false end
 elseif kind=='raid' then if not d.annRaid then return false end
 elseif kind=='party' then if not d.annDungeon then return false end end
 if UnitIsUnit(u,'player') then return d.annSelf end
 return d.annParty
end
function A:Selected()
 local S=CDC.Sounds
 return S.byId[CDC.db.annSound] or S:Default()
end
-- Sounds eligible for the current playback mode. An empty pool falls back to the
-- selected sound, so an empty category or favorites list never goes quiet by surprise.
function A:Pool()
 local d=CDC.db; local mode=d.annMode
 if mode=='silent' then return {} end
 if mode=='category' or mode=='all' or mode=='favorites' then
  local pool=CDC.Sounds:Filter(mode=='category' and d.annCategory or mode,'',d.favorites,d.annProvider)
  if #pool>0 then return pool end
 end
 return {self:Selected()}
end
local NOT_ACCEPTED='If CDC was installed or updated while WoW was running, close WoW completely and start it again. Type /cdc sounddiag for details.'
local describe
-- Returns the playback status: "accepted", "unconfirmed", "refused" or "error".
local function start(self,sound,channel)
 local status,handle,raw=CDC.Sounds:Play(sound,channel or CDC.db.annChannel)
 if status=='accepted' or status=='unconfirmed' then
  if self.handle and self.handle~=handle and StopSound then pcall(StopSound,self.handle) end
  self.handle=handle
  self.lastSound=sound.id
 end
 -- Kept in the saved settings so a playback report can be read after /reload.
 CDC.db.lastPlay={build=CDC.Sounds.BUILD,id=sound.id,target=sound.file or (sound.lsm and ('shared media '..sound.lsm)) or ('kit '..tostring(sound.kit)),channel=channel or CDC.db.annChannel,status=status,reply=describe(raw)}
 return status,raw
end
local function sent(status) return status=='accepted' or status=='unconfirmed' end
-- Plays one named sound, for the library preview button.
function A:PlayById(id)
 local sound=CDC.Sounds.byId[id]
 if not sound then CDC.Print('That sound is not installed in this build.'); return false end
 local status=start(self,sound)
 local blocker=CDC.Sounds:Blocker(CDC.db.annChannel)
 if blocker then CDC.Print(blocker); return false end
 if sent(status) then return true end
 if status=='error' then CDC.Print('The game raised an error when asked to play that sound. Type /cdc sounddiag for details.')
 else CDC.Print('The game did not accept "'..sound.name..'". '..NOT_ACCEPTED) end
 return false
end
function A:Sound(preview)
 local d=CDC.db
 if d.annMode=='silent' or (not preview and not d.annAudio) then return end
 local now=GetTime()
 if not preview and now<(self.nextSound or 0) then return end
 local pool=self:Pool()
 if #pool==0 then return end
 local tried,played={},false
 -- A refused file moves a random mode on to another choice. An unconfirmed result
 -- never does, so two sounds cannot be started for one death.
 for _=1,math.min(4,#pool) do
  local choices={}
  for _,s in ipairs(pool) do if not tried[s.id] and (#pool==1 or s.id~=self.lastSound) then choices[#choices+1]=s end end
  if #choices==0 then break end
  local sound=choices[math.random(#choices)]
  tried[sound.id]=true
  if sent(start(self,sound)) then played=true; break end
 end
 -- Avoid a repeat on the first pass, but allow it if the alternatives fail.
 if not played then
  for _,sound in ipairs(pool) do
   if sound.id==self.lastSound and not tried[sound.id] then
    tried[sound.id]=true
    played=sent(start(self,sound))
    break
   end
  end
 end
 if not played then
  local fallback=CDC.Sounds:Default()
  if fallback and not tried[fallback.id] then played=sent(start(self,fallback)) end
 end
 if not preview then self.nextSound=now+5 end
 local blocker=CDC.Sounds:Blocker(d.annChannel)
 if blocker then
  if preview or not self.warned then self.warned=true; CDC.Print(blocker) end
  return false
 end
 if preview and not played then CDC.Print('The game did not accept the sound. '..NOT_ACCEPTED) end
 return played
end
function describe(raw)
 if not raw then return 'no result' end
 local parts={}
 for i=2,raw.n do parts[#parts+1]=tostring(raw[i])..' ('..type(raw[i])..')' end
 return 'call '..(raw[1] and 'ok' or 'ERROR')..', returned '..(#parts>0 and table.concat(parts,', ') or 'nothing')
end
-- /cdc sounddiag [sound id]: reports the facts, then plays comparison sounds 6 s apart.
function A:Diagnose(id)
 local S,d=CDC.Sounds,CDC.db
 local sound=(id and id~='') and S.byId[id] or nil
 if id and id~='' and not sound then CDC.Print('No sound has the id "'..id:gsub('|','||')..'".'); return end
 sound=sound or self:Selected()
 if not sound then CDC.Print('No sounds are registered.'); return end
 local log={}
 d.lastDiag=log
 local function say(text) log[#log+1]=text; CDC.Print(text) end
 say('Sound diagnostics, '..S.BUILD)
 if type(GetBuildInfo)=='function' then
  local ok,version,build,_,toc=pcall(GetBuildInfo)
  if ok then say('Client: '..tostring(version)..' build '..tostring(build)..' interface '..tostring(toc)) end
 end
 say('API: PlaySoundFile='..type(PlaySoundFile)..' PlaySound='..type(PlaySound)..' StopSound='..type(StopSound)..' C_Sound.PlaySoundFile='..type(C_Sound and C_Sound.PlaySoundFile))
 say('Sound: '..sound.name..' ['..sound.id..']  mode: '..d.annMode..'  saved selection: '..tostring(d.annSound))
 say(sound.file and ('File: '..sound.file) or (sound.lsm and ('Shared media entry: '..sound.lsm) or ('Game sound kit: '..tostring(sound.kit))))
 say('Channel: '..d.annChannel..'  death audio: '..tostring(d.annAudio)..'  announcer: '..tostring(d.announce))
 for _,name in ipairs(S.CVARS) do say('  '..name..' = '..tostring(S:CVar(name))) end
 say('Blocking setting: '..(S:Blocker(d.annChannel) or 'none detected'))
 local tests={{'selected sound, your channel',sound,d.annChannel}}
 if d.annChannel~='Master' then tests[#tests+1]={'selected sound, Master',sound,'Master'} end
 local original=S.byId.legacy_death
 if original and original~=sound then tests[#tests+1]={'original DeathAnnouncer file, Master',original,'Master'} end
 tests[#tests+1]={'built-in game sound, Master',{id='diag_kit',name='Raid Warning',kit=8959},'Master'}
 self.diagRun=(self.diagRun or 0)+1; local run=self.diagRun
 for i,test in ipairs(tests) do
  local function play()
   if run~=self.diagRun then return end
   local status,raw=start(self,test[2],test[3])
   say('Test '..i..'/'..#tests..' ('..test[1]..'): '..status..'; '..describe(raw))
   if i==#tests then say('Note which tests you could hear. If only the built-in sound plays, restart WoW completely.') end
  end
  if i==1 or not (C_Timer and C_Timer.After) then play() else C_Timer.After((i-1)*6,play) end
 end
end
function A:Refresh()
 local d=CDC.db; local lines={}; local now=GetTime()
 for guid,v in pairs(self.active) do
  if (not v.preview and (not d.announce or (not d.annPermanent and now>=v.untilTime))) or (v.preview and now>=v.untilTime) then self.active[guid]=nil
  elseif d.annVisual or v.preview then lines[#lines+1]=v end
 end
 table.sort(lines,function(a,b) return a.untilTime>b.untilTime end)
 local text={}
 for i=1,math.min(#lines,6) do local v=lines[i]; text[i]=(d.annClass and v.color or '|cffffffff')..v.name..'|r |cffff4444HAS DIED!|r' end
 if #lines>6 then text[#text+1]='+'..(#lines-6)..' more' end
 self.label:SetFont('Fonts\\FRIZQT__.TTF',d.annSize,'OUTLINE')
 self.label:SetText(table.concat(text,'\n')); self.display:SetShown(#text>0)
end
function A:Notice(u,guid)
 local name=UnitName(u) or 'Unknown'; local _,class=UnitClass(u); local c=RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
 local color=c and string.format('|cff%02x%02x%02x',math.floor(c.r*255),math.floor(c.g*255),math.floor(c.b*255)) or '|cffffffff'
 self.active[guid]={name=name:gsub('|','||'),color=color,untilTime=GetTime()+CDC.db.annDuration}
 local compat,played=CDC.Compat,false
 if not (compat and compat:AudioClaimed(guid)) then played=self:Sound(false) end
 if compat then compat:DeathAnnounced(guid,name,UnitIsUnit(u,'player') and true or false,played==true) end
 self:Refresh()
end
function A:Scan(baseline)
 if not self.ready then return end
 local units={'player'}; local present={}
 if IsInRaid() then for i=1,GetNumGroupMembers() do units[#units+1]='raid'..i end
 else for i=1,GetNumSubgroupMembers() do units[#units+1]='party'..i end end
 for _,u in ipairs(units) do
  if UnitExists(u) and UnitIsConnected(u) then
   local g=UnitGUID(u)
   if g and not present[g] then
    present[g]=true; local state=not not dead(u); local previous=self.seen[g]; self.seen[g]=state
    if not state then if CDC.db.annPermanent then self.active[g]=nil end
    elseif previous==false and not baseline and allowed(u) then self:Notice(u,g) end
   end
  end
 end
 for g in pairs(self.seen) do if not present[g] then self.seen[g]=nil; self.active[g]=nil end end
 self:Refresh()
end
function A:Preview()
 self.active.preview={name='CHOPPER (PREVIEW)',color='|cffffaa44',untilTime=GetTime()+CDC.db.annDuration,preview=true}; self:Sound(true); self:Refresh()
end
function A:Initialize()
 local f=CreateFrame('Frame',nil,UIParent); self.display=f; f:SetSize(560,180); f:SetPoint('CENTER',UIParent,'CENTER',CDC.db.annX,CDC.db.annY); f:SetFrameStrata('HIGH'); f:SetClampedToScreen(true); f:Hide()
 self.label=CDC.Label(f,24,''); self.label:SetPoint('TOP',f,'TOP'); self.label:SetWidth(560)
 local e=CreateFrame('Frame'); local elapsed=0
 e:RegisterEvent('PLAYER_ENTERING_WORLD'); e:RegisterEvent('PLAYER_LEAVING_WORLD'); e:RegisterEvent('GROUP_ROSTER_UPDATE'); e:RegisterEvent('PLAYER_DEAD'); e:RegisterEvent('PLAYER_ALIVE'); e:RegisterEvent('PLAYER_UNGHOST')
 e:SetScript('OnEvent',function(_,event)
  if event=='PLAYER_LEAVING_WORLD' then self.ready=false; self.seen={}; self.active={}; self:Refresh()
  elseif event=='PLAYER_ENTERING_WORLD' then self.ready=true; self.seen={}; self.active={}; self:Scan(true)
  else self:Scan(false) end
 end)
 e:SetScript('OnUpdate',function(_,dt) elapsed=elapsed+dt; if elapsed>=0.25 then elapsed=0; self:Scan(false); self:Refresh() end end)
 if IsPlayerInWorld() then self.ready=true; self:Scan(true) end
end
