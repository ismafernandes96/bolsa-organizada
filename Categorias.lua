-- Bolsa Organizada: categorias dos itens (a ideia do BetterBags)
local ADDON, BO = ...

-- A ordem desta lista é a ordem do botão Arrumar e das seções.
BO.Categorias = {
    { id = "set",        nome = "No set",          cor = { 0.20, 1.00, 0.80 } },
    { id = "equip",      nome = "Equipamento",     cor = { 0.70, 0.55, 1.00 } },
    { id = "consumivel", nome = "Consumíveis",     cor = { 0.35, 0.90, 0.35 } },
    { id = "usavel",     nome = "Usáveis",         cor = { 0.30, 0.80, 1.00 } },
    { id = "reagente",   nome = "Profissão",       cor = { 1.00, 0.60, 0.20 } },
    { id = "missao",     nome = "Missão",          cor = { 1.00, 0.85, 0.10 } },
    { id = "futura",     nome = "Missão futura",   cor = { 0.85, 0.70, 0.35 } },
    { id = "entrega",    nome = "Fichas e entregas", cor = { 0.90, 0.55, 0.95 } },
    { id = "chave",      nome = "Chaves",          cor = { 0.95, 0.95, 0.60 } },
    { id = "outros",     nome = "Outros",          cor = { 0.55, 0.75, 0.95 } },
    { id = "sobra",      nome = "Sobras de missão", cor = { 0.75, 0.45, 0.45 } },
    { id = "lixo",       nome = "Lixo",            cor = { 0.60, 0.60, 0.60 } },
}
BO.CatPorId, BO.OrdemCat = {}, {}
for i, c in ipairs(BO.Categorias) do
    BO.CatPorId[c.id] = c
    BO.OrdemCat[c.id] = i
    c.hex = string.format("ff%02x%02x%02x", math.floor(c.cor[1] * 255 + 0.5), math.floor(c.cor[2] * 255 + 0.5), math.floor(c.cor[3] * 255 + 0.5))
end

local IC = (Enum and Enum.ItemClass) or {}
local function Eh(classe, nome)
    return classe ~= nil and IC[nome] ~= nil and classe == IC[nome]
end

-- Itens guardados em sets do Gerenciador de Equipamentos: mapa[bolsa][slot] = nome do set.
-- Relido a cada atualização da janela (são poucos sets, é barato e acompanha os itens que mudaram de lugar).
BO.mapaSet = {}
local function Local(loc)
    if type(loc) ~= "number" or loc <= 1 then return end
    if EquipmentManager_GetLocationData then
        local d = EquipmentManager_GetLocationData(loc)
        if d and d.isBags and not d.isBank then return d.bag, d.slot end
    elseif EquipmentManager_UnpackLocation then
        local _, banco, bolsas, _, slot, bag = EquipmentManager_UnpackLocation(loc)
        if bolsas and not banco then return bag, slot end
    end
end

function BO.AtualizarSets()
    local mapa = BO.mapaSet
    for k in pairs(mapa) do mapa[k] = nil end
    if not (C_EquipmentSet and C_EquipmentSet.GetEquipmentSetIDs) then return end
    for _, id in ipairs(C_EquipmentSet.GetEquipmentSetIDs() or {}) do
        local nome = C_EquipmentSet.GetEquipmentSetInfo(id)
        local locais = C_EquipmentSet.GetItemLocations(id)
        if locais then
            for _, loc in pairs(locais) do
                local ok, bag, slot = pcall(Local, loc)
                if ok and bag and slot then
                    mapa[bag] = mapa[bag] or {}
                    local lista = mapa[bag][slot] or {}
                    lista[#lista + 1] = nome or "Set"
                    mapa[bag][slot] = lista
                end
            end
        end
    end
end

-- Lista de sets do item (nil se não está em nenhum) e o nome para mostrar ("Healer + Retribution").
function BO.SetsDoItem(bag, slot)
    return BO.mapaSet[bag] and BO.mapaSet[bag][slot]
end

function BO.NomeDoSet(bag, slot)
    local l = BO.SetsDoItem(bag, slot)
    return l and table.concat(l, " + ")
end

-- Ordem dos sets como aparecem no Gerenciador de Equipamentos.
function BO.OrdemDosSets()
    local ordem = {}
    if C_EquipmentSet and C_EquipmentSet.GetEquipmentSetIDs then
        for i, id in ipairs(C_EquipmentSet.GetEquipmentSetIDs() or {}) do
            local nome = C_EquipmentSet.GetEquipmentSetInfo(id)
            if nome and not ordem[nome] then ordem[nome] = i end
        end
    end
    return ordem
end

--------------------------------------------------------------------------------
-- Missões: o que está no diário agora (relido só quando uma missão entra, sai ou é entregue)
--------------------------------------------------------------------------------
local noDiario = {}        -- [questID] = true
local nomesPedidos = {}    -- nome do item (minúsculo) pedido por um objetivo de missão no diário
local concluida = {}       -- cache de IsQuestFlaggedCompleted
BO.versaoMissoes = 0

function BO.LerDiario()
    for k in pairs(noDiario) do noDiario[k] = nil end
    for k in pairs(nomesPedidos) do nomesPedidos[k] = nil end
    for k in pairs(concluida) do concluida[k] = nil end
    local Q = C_QuestLog
    if Q and Q.GetNumQuestLogEntries and Q.GetInfo then
        for i = 1, Q.GetNumQuestLogEntries() or 0 do
            local info = Q.GetInfo(i)
            if info and not info.isHeader and info.questID and info.questID > 0 then
                noDiario[info.questID] = true
                local objs = Q.GetQuestObjectives and Q.GetQuestObjectives(info.questID)
                if objs then
                    for _, o in ipairs(objs) do
                        if o.type == "item" and type(o.text) == "string" then
                            local nome = o.text:match("^(.-):%s*%d+%s*/%s*%d+") or o.text:match("^%d+%s*/%s*%d+%s+(.+)$")
                            if nome then nomesPedidos[string.lower(nome)] = true end
                        end
                    end
                end
            end
        end
    end
    BO.versaoMissoes = BO.versaoMissoes + 1
end

local function Concluida(q)
    local v = concluida[q]
    if v == nil then
        v = (C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted and C_QuestLog.IsQuestFlaggedCompleted(q)) and true or false
        concluida[q] = v
    end
    return v
end

-- "ativa": uma missão do diário pede o item (ou ele inicia uma missão que você ainda não fez).
-- "futura": item de missão guardado para uma missão que ainda não está no diário nem foi feita.
-- "sobra": item de missão cujas missões você já concluiu.
-- nil: o item não é de missão nenhuma agora.
function BO.SituacaoMissao(itemID, classe, nome, bag, slot)
    local pede = BO.MissaoPede and BO.MissaoPede[itemID]
    if pede then
        for _, q in ipairs(pede) do
            if noDiario[q] then return "ativa" end
        end
    end
    if nome and nomesPedidos[nome] then return "ativa" end

    local inicia = BO.MissaoInicia and BO.MissaoInicia[itemID]
    if not inicia and C_Container.GetContainerItemQuestInfo then
        local qi = C_Container.GetContainerItemQuestInfo(bag, slot)
        if qi and qi.questID and not qi.isActive then inicia = qi.questID end
    end
    if inicia and not noDiario[inicia] and not Concluida(inicia) then return "ativa" end

    local ehDeMissao = Eh(classe, "Questitem")
    if not ehDeMissao then return nil end
    if pede then
        local algumaFeita, faltaAlguma = false, false
        for _, q in ipairs(pede) do
            if Concluida(q) and not (BO.MissaoRepetivel and BO.MissaoRepetivel[q]) then
                algumaFeita = true
            else
                faltaAlguma = true
            end
        end
        if algumaFeita then return "sobra" end
        if faltaAlguma then return "futura" end
    end
    if inicia then return "sobra" end   -- a missão que ele inicia já foi feita
    return "futura"
end

-- Devolve o id da categoria do item (nil para slot vazio).
-- Ordem pensada a partir do levantamento de todos os itens do Forever (DadosItens.lua):
--  1 set do Gerenciador  2 missão do diário  3 lixo  4 item de missão (futura / sobra)
--  5 equipamento (menos ferramentas de profissão e varas de pesca)  6 consumível (menos peixe/ingrediente cru)
--  7 material de profissão (receitas, reagentes, classe Reagente usada em receita, ferramentas)
--  8 fichas e entregas  9 chaves  10 usáveis (abrir, montaria, mascote, efeito de usar)  11 outros
local function Bit(v, b) return v and (math.floor(v / b) % 2 == 1) end

function BO.Classificar(bag, slot, info)
    if not info or not info.itemID then return nil end
    if BO.NomeDoSet(bag, slot) then return "set" end

    local id = info.itemID
    local _, _, _, _, _, classe, sub = C_Item.GetItemInfoInstant(id)
    local nome = info.hyperlink and info.hyperlink:match("%[(.-)%]")
    local missao = BO.SituacaoMissao(id, classe, nome and string.lower(nome), bag, slot)
    if missao == "ativa" then return "missao" end
    if info.quality == 0 and not info.hasNoValue then return "lixo" end

    local P, F = BO.ItemProfissoes or {}, BO.ItemFerramenta or {}
    local material = P[id] ~= nil
    -- item de missão que também é material de receita (ex.: Dig Rat) fica em Profissão
    if missao and material then return "reagente" end
    if missao == "futura" then return "futura" end
    if missao == "sobra" then return "sobra" end

    if Eh(classe, "Weapon") or Eh(classe, "Armor") then
        -- Picareta, martelo de ferreiro, faca de esfolar, varas de pesca: ferramentas, não equipamento de luta
        if F[id] or (Eh(classe, "Weapon") and sub == 20) then return "reagente" end
        return "equip"
    end
    if Eh(classe, "Consumable") then
        if BO.ItemCru and BO.ItemCru[id] then return "reagente" end
        return "consumivel"
    end
    if Eh(classe, "Projectile") then return "consumivel" end
    if Eh(classe, "Reagent") then
        -- classe "Reagent": Elemental Fire, Heart of the Wild... (material) ou Symbol of Kings, Ankh, Soul Shard (feitiço)
        return material and "reagente" or "consumivel"
    end
    if F[id] or material or Eh(classe, "Tradegoods") or Eh(classe, "Recipe") or Eh(classe, "Gem")
        or Eh(classe, "ItemEnhancement") or Eh(classe, "Profession")
        or (Eh(classe, "Miscellaneous") and sub == 1) then
        return "reagente"
    end
    -- montarias e mascotes antes das entregas (troca de montaria antiga é missão repetível)
    if Eh(classe, "Miscellaneous") and (sub == 2 or sub == 5) then return "usavel" end
    if BO.ItemEntrega and BO.ItemEntrega[id] then return "entrega" end
    if Eh(classe, "Key") then return "chave" end
    -- Pedra de Regresso, saco de dormir, montarias e mascotes ainda não aprendidos, caixas e bolsinhas para abrir
    if info.hasLoot or (BO.ItemAbrir and BO.ItemAbrir[id])
        or (Eh(classe, "Miscellaneous") and (sub == 2 or sub == 5))
        or (C_Item.GetItemSpell and C_Item.GetItemSpell(id)) then
        return "usavel"
    end
    return "outros"
end
