local _, CDC = ...
local A = {seen={}, active={}, rotations={}}
CDC.Announcer=A
A.MODES = {'selected','category','all','favorites','silent'}
A.ORDERS = {'random','sequential','shuffle'}
A.TRIGGERS = {'personal','party','raid'}
local enabledKeys = {personal='annSelf',party='annParty',raid='annRaidMembers'}
local function dead(u) return not UnitIsFeignDeath(u) and (UnitIsDead(u) or UnitIsGhost(u)) end
local function allowed(trigger)
 local d=CDC.db
 if not d.announce then return false end
 local _, kind=IsInInstance()
 if kind=='pvp' or kind=='arena' then if not d.annBG then return false end
 elseif kind=='raid' then if not d.annRaid then return false end
 elseif kind=='party' then if not d.annDungeon then return false end end
 return A:IsTriggerEnabled(trigger)
end
function A:IsTriggerEnabled(trigger)
 return CDC.db[enabledKeys[trigger]]
end
function A:SetTriggerEnabled(trigger,enabled)
 CDC.db[enabledKeys[trigger]]=enabled
end
function A:Config(trigger)
 return CDC.db.annTriggers[trigger] or CDC.db
end
function A:IsIncluded(id)
 local d=CDC.db
 return d.rotationExcludeAll == (d.rotationOverrides[id]==true)
end
function A:ToggleInclusion(id)
 local overrides=CDC.db.rotationOverrides
 if overrides[id] then overrides[id]=nil else overrides[id]=true end
end
function A:SetAllIncluded(included)
 CDC.db.rotationExcludeAll=not included
 CDC.db.rotationOverrides={}
end
function A:Selected(trigger)
 local S=CDC.Sounds
 return S.byId[self:Config(trigger).annSound] or S:Default()
end
function A:Pool(trigger,automatic)
 local d=self:Config(trigger); local mode=d.annMode
 if mode=='silent' then return {} end
 local pool
 if mode=='category' or mode=='all' or mode=='favorites' then
  pool=CDC.Sounds:Filter(mode=='category' and d.annCategory or mode,'',CDC.db.favorites,d.annProvider)
  if automatic then
   local eligible={}
   for _,sound in ipairs(pool) do if self:IsIncluded(sound.id) then eligible[#eligible+1]=sound end end
   return eligible
  end
  if #pool>0 then return pool end
 end
 if automatic and not self:IsIncluded(d.annSound) then return {} end
 local selected=self:Selected(trigger)
 if selected and (not automatic or self:IsIncluded(selected.id)) then return {selected} end
 return {}
end
local NOT_ACCEPTED='If CDC was installed or updated while WoW was running, close WoW completely and start it again. Type /cdc sounddiag for details.'
local describe
-- Returns the playback status: "accepted", "unconfirmed", "refused" or "error".
local function stopHandle(handle)
 if not handle or type(StopSound)~='function' then return false end
 local ok, stopped=pcall(StopSound,handle)
 return ok and stopped~=false
end
local function sent(status) return status=='accepted' or status=='unconfirmed' end
function A:PlayControlled(sound,channel,slot)
 local status,handle,raw=CDC.Sounds:Play(sound,channel or CDC.db.annChannel)
 if sent(status) then
  if self[slot]~=handle then stopHandle(self[slot]) end
  self[slot]=handle
 end
 return status,raw
end
function A:Stop()
 self.diagRun=(self.diagRun or 0)+1
 local stopped, seen=false, {}
 for _,slot in ipairs({'handle','companionHandle','burstHandle'}) do
  local handle=self[slot]
  if handle and seen[handle]==nil then seen[handle]=stopHandle(handle) end
  if handle and seen[handle] then self[slot]=nil; stopped=true end
 end
 if not stopped then CDC.Print('No CDC sound with a stoppable handle.') end
 return stopped
end
local function start(self,sound,channel)
 local status,raw=self:PlayControlled(sound,channel,'handle')
 if sent(status) then self.lastSound=sound.id end
 -- Kept in the saved settings so a playback report can be read after /reload.
 CDC.db.lastPlay={build=CDC.Sounds.BUILD,id=sound.id,target=sound.file or (sound.lsm and ('shared media '..sound.lsm)) or ('kit '..tostring(sound.kit)),channel=channel or CDC.db.annChannel,status=status,reply=describe(raw)}
 return status,raw
end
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
local function randomPlayback(self,pool,last,preview)
 local tried={}
 -- A refused file moves a random mode on to another choice. An unconfirmed result
 -- never does, so two sounds cannot be started for one death.
 for _=1,math.min(4,#pool) do
  local choices={}
  for _,s in ipairs(pool) do if not tried[s.id] and (#pool==1 or s.id~=last) then choices[#choices+1]=s end end
  if #choices==0 then break end
  local sound=choices[math.random(#choices)]
  tried[sound.id]=true
  if sent(start(self,sound)) then return true end
 end
 -- Avoid a repeat on the first pass, but allow it if the alternatives fail.
 for _,sound in ipairs(pool) do
  if sound.id==last and not tried[sound.id] then
   tried[sound.id]=true
   if sent(start(self,sound)) then return true end
   break
  end
 end
 local fallback=CDC.Sounds:Default()
 return fallback and not tried[fallback.id] and (preview or self:IsIncluded(fallback.id)) and sent(start(self,fallback)) or false
end

local function orderedPlayback(self,pool,order,state)
 local ids, byId={}, {}
 for i,sound in ipairs(pool) do ids[i]=sound.id; byId[sound.id]=sound end
 local signature=order..':'..table.concat(ids,',')
 if state.signature~=signature or (order=='shuffle' and state.index>#ids) then
  if order=='shuffle' then
   for i=#ids,2,-1 do
    local j=math.random(i)
    ids[i],ids[j]=ids[j],ids[i]
   end
  end
  state.signature,state.ids,state.index=signature,ids,1
 end
 local count=order=='shuffle' and (#ids-state.index+1) or #ids
 for _=1,math.min(4,count) do
  local sound=byId[state.ids[state.index]]
  state.index=state.index+1
  if order=='sequential' and state.index>#ids then state.index=1 end
  -- Consume a failed entry too, so one missing clip cannot stall the rotation.
  if sent(start(self,sound)) then return true end
 end
 return false
end

function A:Sound(preview,trigger)
 trigger=trigger or 'personal'
 local d=CDC.db
 if not preview and (not d.annAudio or not self:IsTriggerEnabled(trigger)) then return end
 local state=self.rotations[trigger]
 if not state then state={}; self.rotations[trigger]=state end
 local now=GetTime()
 if not preview and now<(state.nextSound or 0) then return end
 local pool=self:Pool(trigger,not preview)
 if #pool==0 then return end
 local order=self:Config(trigger).annOrder
 local played
 if order=='random' then
  played=randomPlayback(self,pool,preview and self.lastSound or state.lastSound,preview)
 else
  played=orderedPlayback(self,pool,order,preview and {} or state)
 end
 if not preview then
  state.nextSound=now+5
  if played then state.lastSound=self.lastSound end
 end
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
function A:Notice(u,guid,trigger)
 local name=UnitName(u) or 'Unknown'; local _,class=UnitClass(u); local c=RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
 local color=c and string.format('|cff%02x%02x%02x',math.floor(c.r*255),math.floor(c.g*255),math.floor(c.b*255)) or '|cffffffff'
 self.active[guid]={name=name:gsub('|','||'),color=color,untilTime=GetTime()+CDC.db.annDuration}
 local compat,played=CDC.Compat,false
 if not (compat and compat:AudioClaimed(guid)) then played=self:Sound(false,trigger) end
 if compat then compat:DeathAnnounced(guid,name,UnitIsUnit(u,'player') and true or false,played==true) end
 self:Refresh()
end
function A:Scan(baseline)
 if not self.ready then return end
 local units={'player'}; local present={}
 local groupTrigger=IsInRaid() and 'raid' or 'party'
 if groupTrigger=='raid' then for i=1,GetNumGroupMembers() do units[#units+1]='raid'..i end
 else for i=1,GetNumSubgroupMembers() do units[#units+1]='party'..i end end
 for _,u in ipairs(units) do
  if UnitExists(u) and UnitIsConnected(u) then
   local g=UnitGUID(u)
   if g and not present[g] then
    present[g]=true; local state=not not dead(u); local previous=self.seen[g]; self.seen[g]=state
    if not state then if CDC.db.annPermanent then self.active[g]=nil end
    elseif previous==false and not baseline then
     local trigger=UnitIsUnit(u,'player') and 'personal' or groupTrigger
     if allowed(trigger) then self:Notice(u,g,trigger) end
    end
   end
  end
 end
 for g in pairs(self.seen) do if not present[g] then self.seen[g]=nil; self.active[g]=nil end end
 self:Refresh()
end
function A:Preview(trigger)
 self.active.preview={name='CHOPPER (PREVIEW)',color='|cffffaa44',untilTime=GetTime()+CDC.db.annDuration,preview=true}; self:Sound(true,trigger); self:Refresh()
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
