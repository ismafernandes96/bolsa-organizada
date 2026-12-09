-- Bolsa Organizada: setinha verde em equipamento melhor que o vestido.
-- Mesmo método do OneForAll ("Gear Value"): valor do item = soma dos atributos x pesos da especialização ativa
-- (árvore de talentos com mais pontos; nível 60 = perfil de raide, abaixo = curva de upar daquele nível; sem
-- talentos = curva "Leveling"). Ratings viram % antes. Compara com o que está vestido no mesmo espaço (anéis e
-- berloques: o mais fraco; arma de duas mãos: mão principal + secundária). É melhor quando ganha 0,1 % ou mais do
-- valor de todo o equipamento vestido. Pesos: DadosPesos.lua (Geared Forever).
-- Leve: pesos montados só quando muda especialização/nível; valor de cada item guardado; vestido só quando troca.
local ADDON, BO = ...
local C = {}
BO.Comparar = C

local GetItemInfoInstant = C_Item.GetItemInfoInstant
local GetItemInfo = C_Item.GetItemInfo
local GetItemStats = C_Item.GetItemStats

local LOC_SLOTS = {
    INVTYPE_HEAD = { 1 }, INVTYPE_NECK = { 2 }, INVTYPE_SHOULDER = { 3 }, INVTYPE_CLOAK = { 15 }, INVTYPE_CHEST = { 5 }, INVTYPE_ROBE = { 5 },
    INVTYPE_WRIST = { 9 }, INVTYPE_HAND = { 10 }, INVTYPE_WAIST = { 6 }, INVTYPE_LEGS = { 7 }, INVTYPE_FEET = { 8 },
    INVTYPE_FINGER = { 11, 12 }, INVTYPE_TRINKET = { 13, 14 },
    INVTYPE_WEAPON = { 16, 17 }, INVTYPE_2HWEAPON = { 16 }, INVTYPE_WEAPONMAINHAND = { 16 },
    INVTYPE_WEAPONOFFHAND = { 17 }, INVTYPE_SHIELD = { 17 }, INVTYPE_HOLDABLE = { 17 },
    INVTYPE_RANGED = { 18 }, INVTYPE_RANGEDRIGHT = { 18 }, INVTYPE_THROWN = { 18 }, INVTYPE_RELIC = { 18 },
}
C.LOC_SLOTS = LOC_SLOTS
local GEAR_SLOTS = { 1, 2, 3, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18 }
local HAND_LOC = { INVTYPE_WEAPON = true, INVTYPE_WEAPONMAINHAND = true, INVTYPE_WEAPONOFFHAND = true, INVTYPE_SHIELD = true, INVTYPE_HOLDABLE = true }

-- O que cada classe pode usar (o mesmo do OneForAll)
local ARMOR_MAX = { WARRIOR = 4, PALADIN = 4, HUNTER = 3, SHAMAN = 3, ROGUE = 2, DRUID = 2, PRIEST = 1, MAGE = 1, WARLOCK = 1 }
local SHIELD = { WARRIOR = true, PALADIN = true, SHAMAN = true }
local DUAL_WIELD = { WARRIOR = true, ROGUE = true, HUNTER = true }
local RELIC = { PALADIN = 7, DRUID = 8, SHAMAN = 9 }
local WEAPONS = {
    WARRIOR = { 0, 1, 2, 3, 4, 5, 6, 7, 8, 10, 13, 15, 16, 18 }, PALADIN = { 0, 1, 4, 5, 6, 7, 8 },
    HUNTER = { 0, 1, 2, 3, 6, 7, 8, 10, 13, 15, 18 }, ROGUE = { 0, 2, 3, 4, 7, 13, 15, 16, 18 },
    PRIEST = { 4, 10, 15, 19 }, SHAMAN = { 0, 1, 4, 5, 10, 13, 15 }, MAGE = { 7, 10, 15, 19 }, WARLOCK = { 7, 10, 15, 19 },
    DRUID = { 4, 5, 6, 10, 13, 15 },
}
local podeArma = {}
for cls, l in pairs(WEAPONS) do
    podeArma[cls] = {}
    for _, s in ipairs(l) do podeArma[cls][s] = true end
end

local function Classe() return select(2, UnitClass("player")) end
local function Nivel() return UnitLevel("player") or 1 end

function C.PodeUsar(loc, cid, sub)
    local cls, nivel = Classe(), Nivel()
    if cid == 2 then
        if sub == 6 and nivel < 20 then return false end
        return podeArma[cls] and podeArma[cls][sub] or false
    end
    if cid ~= 4 then return true end
    if loc == "INVTYPE_CLOAK" or sub == 0 then return true end
    if sub == 6 then return SHIELD[cls] or false end
    if sub >= 7 and sub <= 9 then return RELIC[cls] == sub end
    local max = ARMOR_MAX[cls] or 1
    if max >= 3 and nivel < 40 then max = max - 1 end
    return sub <= max
end

--------------------------------------------------------------------------------
-- Especialização: árvore de talentos com mais pontos
--------------------------------------------------------------------------------
-- Pontos por árvore {a1, a2, a3}, ou nil se não der para ler.
function C.PontosPorArvore()
    -- clientes clássicos
    if GetTalentTabInfo then
        local pts, algum = {}, false
        for i = 1, 3 do
            local ok, a, _, c, _, e = pcall(GetTalentTabInfo, i)
            if not ok then pts = nil; break end
            pts[i] = (type(a) == "string" and tonumber(c)) or tonumber(e) or 0
            if pts[i] > 0 then algum = true end
        end
        if pts and algum then return pts, "tabs" end
    end
    -- Forever: árvore de traços; as três árvores ficam lado a lado nas posições dos nós.
    -- Separamos os nós em 3 grupos pelos dois maiores vãos de posição (eixo X) e somamos os pontos de cada grupo.
    if C_ClassTalents and C_ClassTalents.GetActiveConfigID and C_Traits and C_Traits.GetConfigInfo then
        local ok, config = pcall(C_ClassTalents.GetActiveConfigID)
        if not ok or not config then return nil end
        local ci = C_Traits.GetConfigInfo(config)
        if not ci or not ci.treeIDs then return nil end
        local nos = {}
        for _, tree in ipairs(ci.treeIDs) do
            for _, id in ipairs(C_Traits.GetTreeNodes(tree) or {}) do
                local ni = C_Traits.GetNodeInfo(config, id)
                if ni and ni.isVisible ~= false and ni.posX then
                    nos[#nos + 1] = { x = ni.posX, r = ni.currentRank or ni.ranksPurchased or 0 }
                end
            end
        end
        if #nos < 6 then return nil end
        table.sort(nos, function(a, b) return a.x < b.x end)
        local vaos = {}
        for i = 2, #nos do vaos[#vaos + 1] = { d = nos[i].x - nos[i - 1].x, i = i } end
        table.sort(vaos, function(a, b) return a.d > b.d end)
        local c1, c2 = math.min(vaos[1].i, vaos[2].i), math.max(vaos[1].i, vaos[2].i)
        local pts = { 0, 0, 0 }
        for i, n in ipairs(nos) do
            local g = (i < c1 and 1) or (i < c2 and 2) or 3
            pts[g] = pts[g] + n.r
        end
        return pts, "tracos"
    end
end

--------------------------------------------------------------------------------
-- Pesos
--------------------------------------------------------------------------------
local W, nomeSpec
local valores = {}   -- [slot][link ou id] = valor
local vestido = {}   -- [slot] = valor (0 = vazio)
local total
local velocidades, classeOK = {}, {}
C.geracao = 0

local function Curva(curva, nivel)
    local n = #curva
    local a, b = curva[1], curva[n]
    if nivel <= a[1] then b = a
    elseif nivel >= b[1] then a = b
    else
        for i = 1, n - 1 do
            if nivel >= curva[i][1] and nivel <= curva[i + 1][1] then a, b = curva[i], curva[i + 1]; break end
        end
    end
    local t = (b[1] > a[1]) and ((nivel - a[1]) / (b[1] - a[1])) or 0
    local out = {}
    for k, v in pairs(a[2]) do out[k] = v end
    for k in pairs(b[2]) do out[k] = out[k] or 0 end
    for k, va in pairs(out) do
        local v = va + ((b[2][k] or 0) - va) * t
        out[k] = (v > 0 and v < 0.02) and 0 or v
    end
    return out
end

local function MontarPesos()
    W, nomeSpec = nil, nil
    local dados = BO.Pesos and BO.Pesos[Classe()]
    if not dados then return end
    local arvore = BO.db and tonumber(BO.db.specComparar)
    if not arvore then
        local pts = C.PontosPorArvore()
        local melhor = 0
        for i = 1, 3 do
            if pts and (pts[i] or 0) > melhor then arvore, melhor = i, pts[i] end
        end
    end
    local spec = arvore and dados.specs[arvore]
    local nivel = Nivel()
    local w
    if spec and nivel >= 60 then
        w = {}
        for k, v in pairs(spec.raid) do w[k] = v end
    else
        w = Curva(dados.curves[spec and spec.curve or "Leveling"] or dados.curves.Leveling, nivel)
    end
    -- no Forever o acerto e o crítico valem para golpes e feitiços
    w.hit = math.max(w.hit or 0, w.shit or 0)
    w.crit = math.max(w.crit or 0, w.scrit or 0)
    W, nomeSpec = w, spec and spec.name or "Leveling"
end

function C.Spec()
    if not W then MontarPesos() end
    return nomeSpec
end

-- Zera tudo (troca de talentos, de nível ou de escolha nas Opções)
function C.Zerar()
    W = nil
    for k in pairs(valores) do valores[k] = nil end
    for k in pairs(vestido) do vestido[k] = nil end
    total = nil
    C.geracao = C.geracao + 1
end

-- Só o equipamento vestido mudou
function C.VestidoMudou()
    for k in pairs(vestido) do vestido[k] = nil end
    total = nil
    C.geracao = C.geracao + 1
end

--------------------------------------------------------------------------------
-- Valor de um item
--------------------------------------------------------------------------------
local VELOCIDADE = SPEED or "Speed"
local function Velocidade(id)
    local s = velocidades[id]
    if s ~= nil then return s or nil end
    s = false
    local d = C_TooltipInfo and C_TooltipInfo.GetItemByID and C_TooltipInfo.GetItemByID(id)
    for _, l in ipairs(d and d.lines or {}) do
        local rt = type(l.rightText) == "string" and not (issecretvalue and issecretvalue(l.rightText)) and l.rightText or ""
        local v = rt:match("(%d+[%.,]%d+)")
        if v and rt:find(VELOCIDADE, 1, true) then s = tonumber((v:gsub(",", "."))); break end
    end
    velocidades[id] = s
    return s or nil
end

local TIPO_VEL = { twoHand = { 3.3, 2.8, 3.9 }, oneHand = { 2.4, 1.5, 2.9 }, dagger = { 1.7, 1.3, 1.9 }, ranged = { 2.8, 2.0, 3.2 } }
local function BonusVelocidade(valorDps, slot, id)
    local pct = (slot == 16 and W.spdmh) or (slot == 17 and W.spdoh) or (slot == 18 and W.spdrg)
    if not pct or pct == 0 or valorDps <= 0 then return 0 end
    local sp = Velocidade(id)
    if not sp then return 0 end
    local tipo = "ranged"
    if slot ~= 18 then
        local _, _, _, loc, _, cid, sub = GetItemInfoInstant(id)
        tipo = (loc == "INVTYPE_2HWEAPON" and "twoHand") or (cid == 2 and sub == 15 and "dagger") or "oneHand"
    end
    local k = TIPO_VEL[tipo]
    return valorDps * pct / 100 * (math.min(math.max(sp, k[2]), k[3]) - k[1])
end

local function Pontuar(stats, slot, id, varinha)
    local CH, RT = BO.PesosChaves, BO.PesosRating
    local soma, valorDps = 0, 0
    for k, v in pairs(stats) do
        local s = CH[k]
        if s and type(v) == "number" then
            local wk = s
            if s == "dps" then
                if slot == 17 and W.dpsoh then wk = "dpsoh"
                elseif (slot == 16 or slot == 17) and W.dpsmelee then wk = "dpsmelee"
                elseif varinha and W.dpswand then wk = "dpswand" end
            end
            local w = W[wk] or 0
            if s == "hit" or s == "shit" then w = math.max(W.hit or 0, W.shit or 0)
            elseif s == "crit" or s == "scrit" then w = math.max(W.crit or 0, W.scrit or 0) end
            if k == "ITEM_MOD_SPELL_POWER_SHORT" then w = math.max(w, W.heal or 0) end
            if w > 0 then
                local val = RT[s] and v / RT[s] or v
                if slot == 17 and s == "dps" and wk ~= "dpsoh" then val = val * 0.5 end
                soma = soma + val * w
                if s == "dps" then valorDps = valorDps + val * w end
            end
        end
    end
    local wsp = (slot == 16 and W.speed) or (slot == 17 and W.speedoh) or 0
    if wsp ~= 0 and stats.ITEM_MOD_DAMAGE_PER_SECOND_SHORT then
        local sp = Velocidade(id)
        if sp then soma = soma + (wsp > 0 and sp * wsp or -wsp * math.max(0, 4 - sp)) end
    end
    return soma + BonusVelocidade(valorDps, slot, id)
end

-- Itens só de algumas classes ("Classes: Warlock")
local padraoClasses
local function ParaMinhaClasse(id)
    local ok = classeOK[id]
    if ok ~= nil then return ok end
    local d = C_TooltipInfo and C_TooltipInfo.GetItemByID and C_TooltipInfo.GetItemByID(id)
    if not (d and d.lines and d.lines[1]) then return true end
    padraoClasses = padraoClasses or ("^" .. (type(ITEM_CLASSES_ALLOWED) == "string" and ITEM_CLASSES_ALLOWED or "Classes: %s")
        :gsub("[%^%$%(%)%.%[%]%*%+%-%?]", "%%%0"):gsub("%%s", "(.+)") .. "$")
    ok = true
    for _, l in ipairs(d.lines) do
        local txt = type(l.leftText) == "string" and not (issecretvalue and issecretvalue(l.leftText)) and l.leftText or ""
        local lista = txt:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):match(padraoClasses)
        if lista then
            local cls = Classe()
            local m = LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[cls] or UnitClass("player")
            local fm = LOCALIZED_CLASS_NAMES_FEMALE and LOCALIZED_CLASS_NAMES_FEMALE[cls]
            ok = false
            for nome in lista:gmatch("[^,]+") do
                nome = nome:match("^%s*(.-)%s*$")
                if nome == m or nome == fm then ok = true; break end
            end
            break
        end
    end
    classeOK[id] = ok
    return ok
end

-- valor do item num espaço; nil enquanto o jogo ainda não tem os dados dele
local function ValorItem(id, slot, link)
    if not W then MontarPesos() end
    if not W or not GetItemStats then return nil end
    local cache = valores[slot]
    if not cache then cache = {}; valores[slot] = cache end
    local chave = link or id
    local v = cache[chave]
    if v then return v end
    if not GetItemInfo(id) then return nil end
    local stats = GetItemStats(link or ("item:" .. id))
    if not stats then return nil end
    local _, _, _, _, _, cid, sub = GetItemInfoInstant(id)
    v = Pontuar(stats, slot, id, cid == 2 and sub == 19)
    cache[chave] = v
    return v
end

-- só os atributos do próprio item: o encantamento sai do link (o sufixo "of the Bear" fica)
local function Puro(link) return type(link) == "string" and (link:gsub("(item:%d+):%d*", "%1:0", 1)) or nil end

local function ValorVestido(slot)
    local v = vestido[slot]
    if v ~= nil then return v end
    local link = GetInventoryItemLink("player", slot)
    if not link then vestido[slot] = 0; return 0 end
    link = Puro(link)
    local id = tonumber(link:match("item:(%d+)"))
    v = id and ValorItem(id, slot, link) or nil
    if v then vestido[slot] = v end
    return v
end

local function Total()
    if total then return total end
    local t = 0
    for _, s in ipairs(GEAR_SLOTS) do
        local v = ValorVestido(s)
        if not v then return nil end
        t = t + v
    end
    total = t
    return t
end

--------------------------------------------------------------------------------
-- Arma de duas mãos vestida: arma de uma mão / escudo / item de mão secundária na bolsa é comparado em PAR
-- com o melhor parceiro da bolsa (como o OneForAll faz; ele também olha o banco, nós só as bolsas)
--------------------------------------------------------------------------------
local OH_LOC = { INVTYPE_SHIELD = true, INVTYPE_HOLDABLE = true, INVTYPE_WEAPONOFFHAND = true }
local maos, maosSujo = {}, true
function C.BolsaMudou() maosSujo = true end
local function ListaMaos()
    if not maosSujo then return maos end
    maosSujo = false
    for k in pairs(maos) do maos[k] = nil end
    for bag = 0, tonumber(NUM_BAG_SLOTS) or 4 do
        for i = 1, C_Container.GetContainerNumSlots(bag) or 0 do
            local link = C_Container.GetContainerItemLink(bag, i)
            local id = type(link) == "string" and tonumber(link:match("item:(%d+)"))
            local loc = id and select(4, GetItemInfoInstant(id))
            if loc and HAND_LOC[loc] then maos[#maos + 1] = { id = id, link = Puro(link), loc = loc } end
        end
    end
    return maos
end
local function DuasArmas()
    if not DUAL_WIELD[Classe()] then return false end
    if IsPlayerSpell then return IsPlayerSpell(674) and true or false end
    return Nivel() >= 20
end
local function Cabe(loc, mao, dw)
    if mao == 16 then return loc == "INVTYPE_WEAPON" or loc == "INVTYPE_WEAPONMAINHAND" end
    if loc == "INVTYPE_SHIELD" or loc == "INVTYPE_HOLDABLE" then return true end
    return dw and (loc == "INVTYPE_WEAPON" or loc == "INVTYPE_WEAPONOFFHAND") or false
end
local function MelhorPar(id, loc, link)
    local dw = DuasArmas()
    local melhor, parceiro
    for _, mao in ipairs({ 16, 17 }) do
        if Cabe(loc, mao, dw) then
            local v = ValorItem(id, mao, link)
            if v then
                local outra = mao == 16 and 17 or 16
                local pv, pid = 0, nil
                for _, e in ipairs(ListaMaos()) do
                    if Cabe(e.loc, outra, dw) and (e.id ~= id or (C_Item.GetItemCount and C_Item.GetItemCount(e.id) or 0) >= 2) then
                        local _, _, _, l2, _, c2, s2 = GetItemInfoInstant(e.id)
                        if C.PodeUsar(l2, c2, s2) and ParaMinhaClasse(e.id) then
                            local ev = ValorItem(e.id, outra, e.link)
                            if ev and ev > pv then pv, pid = ev, e.id end
                        end
                    end
                end
                if not melhor or v + pv > melhor then melhor, parceiro = v + pv, pid end
            end
        end
    end
    return melhor, parceiro
end

--------------------------------------------------------------------------------
-- Comparação
--------------------------------------------------------------------------------
-- Devolve "up" (melhor), "down" (pior), "same", "new" (espaço vazio), "worn" (é o vestido),
-- nil (não é equipamento, não serve, ou sem dados ainda), e a diferença em % do equipamento todo.
function C.Mudanca(id, link)
    local _, _, _, loc, _, cid, sub = GetItemInfoInstant(id)
    local slots = loc and LOC_SLOTS[loc]
    if not slots or not C.PodeUsar(loc, cid, sub) then return nil end
    local slot = (loc == "INVTYPE_WEAPONOFFHAND") and 17 or slots[1]
    link = link and tonumber(link:match("item:(%d+)")) == id and Puro(link) or nil
    local v = ValorItem(id, slot, link)
    if not v or not ParaMinhaClasse(id) then return nil end
    for _, s in ipairs(slots) do
        if GetInventoryItemID("player", s) == id then return "worn" end
    end

    local base, cobre
    if HAND_LOC[loc] then
        local mh = GetInventoryItemID("player", 16)
        if mh and select(4, GetItemInfoInstant(mh)) == "INVTYPE_2HWEAPON" then
            local par, parceiro = MelhorPar(id, loc, link)
            if not par or (OH_LOC[loc] and not parceiro) then return nil end
            local b16 = ValorVestido(16)
            if not b16 then return nil end
            v, base, cobre = par, b16, { 16, 17 }
        end
    end

    if base then
        -- já resolvido pelo par acima
    elseif loc == "INVTYPE_2HWEAPON" then
        local cls = Classe()
        if (cls == "WARRIOR" or cls == "PALADIN") and C.Spec() == "Protection" then
            local mh = GetInventoryItemID("player", 16)
            if not (mh and select(4, GetItemInfoInstant(mh)) == "INVTYPE_2HWEAPON") then return nil end
        end
        local a, b = ValorVestido(16), ValorVestido(17)
        base = a and b and (a + b)
        cobre = { 16, 17 }
    elseif #slots == 2 and (loc ~= "INVTYPE_WEAPON" or (DUAL_WIELD[Classe()] and select(6, GetItemInfoInstant(GetInventoryItemID("player", 17) or 0)) == 2)) then
        local a, b = ValorVestido(slots[1]), ValorVestido(slots[2])
        if not (a and b) then return nil end
        local va, vb = ValorItem(id, slots[1], link), ValorItem(id, slots[2], link)
        if not (va and vb) then return nil end
        local usaA
        if a <= 0 or b <= 0 then
            usaA = a <= 0
        else
            local ga, gb = va - a, vb - b
            usaA = ga > gb or (ga == gb and a <= b)
        end
        if usaA then v, base = va, a else v, base = vb, b end
        cobre = { usaA and slots[1] or slots[2] }
    else
        base = ValorVestido(slot)
        cobre = { slot }
    end
    if not base then return nil end

    local tot = Total()
    if base <= 0 then
        if v <= 0 then
            for _, s in ipairs(cobre) do
                if GetInventoryItemLink("player", s) then return "same" end
            end
            return "new"
        end
        return "new", tot and tot > 0 and v / tot * 100 or nil
    end
    if not tot or tot <= 0 then return nil end
    local pct = (v - base) / tot * 100
    if pct >= 0.1 then return "up", pct end
    if pct <= -0.1 then return "down", -pct end
    return "same", 0
end

-- true quando o item na bolsa é melhor e o personagem já pode vestir (nível)
function C.EhMelhor(id, link)
    if not id then return false end
    local minimo = select(5, GetItemInfo(id))
    if minimo and minimo > Nivel() then return false end
    local tipo = C.Mudanca(id, link)
    return tipo == "up" or tipo == "new"
end

--------------------------------------------------------------------------------
-- Eventos: só quando algo pode ter mudado
--------------------------------------------------------------------------------
local function Talentos()
    BO.Agendar("CompararTalentos", 0.5, function()
        C.Zerar()
        if BO.Janela and BO.Janela.Agendar then BO.Janela.Agendar() end
    end)
end
for _, ev in ipairs({ "PLAYER_TALENT_UPDATE", "CHARACTER_POINTS_CHANGED", "ACTIVE_TALENT_GROUP_CHANGED", "TRAIT_CONFIG_UPDATED", "PLAYER_LEVEL_UP" }) do
    BO.Registrar(ev, Talentos)
end
BO.Registrar("BAG_UPDATE_DELAYED", C.BolsaMudou)
BO.Registrar("PLAYER_EQUIPMENT_CHANGED", function()
    C.VestidoMudou()
    if BO.Janela and BO.Janela.Agendar then BO.Janela.Agendar() end
end)

-- nome da especialização que o modo automático escolheria (para o menu)
function C.SpecAuto()
    local dados = BO.Pesos and BO.Pesos[Classe()]
    if not dados then return "?" end
    local pts = C.PontosPorArvore()
    if not pts then return "não detectada" end
    local arvore, melhor = nil, 0
    for i = 1, 3 do
        if (pts[i] or 0) > melhor then arvore, melhor = i, pts[i] end
    end
    local sp = arvore and dados.specs[arvore]
    return (sp and sp.name or "sem talentos") .. " (" .. (pts[1] or 0) .. "/" .. (pts[2] or 0) .. "/" .. (pts[3] or 0) .. ")"
end
