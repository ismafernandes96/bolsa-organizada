-- Bolsa Organizada: a janela (visual do Bagnon + categorias do BetterBags)
local ADDON, BO = ...
local J = {}
BO.Janela = J

local TAM, ESP, MARGEM = 42, 3, 12
local TOPO = 72       -- altura do título + linha de botões
local RODAPE = 36
local CHIP_H = 22
local BOLSA_TAM = 34   -- botões da faixa de bolsas
local BOLSAS_H = BOLSA_TAM + 8
local FUNDO_SLOT = "Interface\\PaperDoll\\UI-Backpack-EmptySlot"
local BRANCO = "Interface\\Buttons\\WHITE8x8"

local f                 -- janela principal
local botoes = {}       -- botoes[bolsa][slot]
local proxies = {}      -- um quadro por bolsa (o modelo do jogo lê o número da bolsa pelo pai)
local visiveis = {}
local cabecalhos = {}
local chips = {}
J.filtro, J.busca = "tudo", ""
J.sujo = true
J.contagem = {}

--------------------------------------------------------------------------------
-- Peças visuais
--------------------------------------------------------------------------------
-- Temas (os mesmos do Guia de Itens, mais o Clássico do Bagnon). Tudo opaco: quando cobre outra bolsa, só a nossa aparece.
BO.Temas = {
    { id = "classico", nome = "Clássico (Bagnon)", fundo = { 0.06, 0.05, 0.04 }, titulo = { 0.15, 0.11, 0.06 }, borda = { 0.85, 0.68, 0.20 }, destaque = { 1.00, 0.82, 0.00 } },
    { id = "leilao", nome = "Casa de Leilões", fundo = { 0.10, 0.10, 0.10 }, titulo = { 0.06, 0.06, 0.06 }, borda = { 0.36, 0.34, 0.31 }, destaque = { 1.00, 0.82, 0.00 } },
    { id = "alianca", nome = "Aliança", fundo = { 0.04, 0.07, 0.17 }, titulo = { 0.08, 0.15, 0.36 }, borda = { 1.00, 0.82, 0.25 }, destaque = { 0.40, 0.66, 1.00 } },
    { id = "noite", nome = "Noite Azul", fundo = { 0.04, 0.06, 0.10 }, titulo = { 0.10, 0.13, 0.21 }, borda = { 0.78, 0.62, 0.26 }, destaque = { 0.25, 0.65, 1.00 } },
    { id = "forja", nome = "Forja", fundo = { 0.10, 0.05, 0.03 }, titulo = { 0.24, 0.11, 0.05 }, borda = { 0.95, 0.45, 0.15 }, destaque = { 1.00, 0.55, 0.15 } },
    { id = "floresta", nome = "Floresta", fundo = { 0.03, 0.08, 0.04 }, titulo = { 0.08, 0.18, 0.10 }, borda = { 0.55, 0.78, 0.35 }, destaque = { 0.35, 0.85, 0.40 } },
    { id = "arcano", nome = "Arcano", fundo = { 0.07, 0.03, 0.11 }, titulo = { 0.17, 0.09, 0.26 }, borda = { 0.72, 0.52, 0.98 }, destaque = { 0.75, 0.45, 1.00 } },
    { id = "pergaminho", nome = "Pergaminho", fundo = { 0.17, 0.12, 0.06 }, titulo = { 0.30, 0.21, 0.10 }, borda = { 0.88, 0.72, 0.42 }, destaque = { 1.00, 0.82, 0.30 } },
    { id = "gelo", nome = "Gelo", fundo = { 0.05, 0.09, 0.12 }, titulo = { 0.12, 0.20, 0.27 }, borda = { 0.72, 0.90, 1.00 }, destaque = { 0.55, 0.85, 1.00 } },
}
local temados = {}   -- { quadro, papel }

local function Tema()
    local id = BO.db and BO.db.tema
    for _, t in ipairs(BO.Temas) do
        if t.id == id then return t end
    end
    return BO.Temas[1]
end
J.Tema = Tema

local function Pintar(q, papel)
    local t = Tema()
    if papel == "janela" then
        q:SetBackdropColor(t.fundo[1], t.fundo[2], t.fundo[3], 1)
        q:SetBackdropBorderColor(t.borda[1], t.borda[2], t.borda[3], 1)
    elseif papel == "botao" then
        q:SetBackdropColor(t.titulo[1], t.titulo[2], t.titulo[3], 1)
        q:SetBackdropBorderColor(t.borda[1], t.borda[2], t.borda[3], 0.9)
    elseif papel == "faixa" then
        q:SetColorTexture(t.titulo[1], t.titulo[2], t.titulo[3], 1)
    end
end

local function Temar(q, papel)
    temados[#temados + 1] = { q, papel }
    Pintar(q, papel)
end

local function Moldura(q)
    q:SetBackdrop({ bgFile = BRANCO, edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 14,
        insets = { left = 3, right = 3, top = 3, bottom = 3 } })
end

local function BotaoTexto(pai, texto, w, h, semTema)
    local b = CreateFrame("Button", nil, pai, "BackdropTemplate")
    b:SetSize(w, h or 26)
    Moldura(b)
    if not semTema then Temar(b, "botao") end
    b.txt = b:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    b.txt:SetPoint("CENTER")
    b.txt:SetText(texto)
    local hl = b:CreateTexture(nil, "HIGHLIGHT")
    hl:SetTexture(BRANCO)
    hl:SetVertexColor(1, 0.85, 0.3, 0.15)
    hl:SetPoint("TOPLEFT", 3, -3)
    hl:SetPoint("BOTTOMRIGHT", -3, 3)
    b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    return b
end

--------------------------------------------------------------------------------
-- Botões de item (mesmo modelo que o Bagnon usa: usar, arrastar, vender, link etc. funcionam igual)
--------------------------------------------------------------------------------
local function Proxy(bag)
    local p = proxies[bag]
    if not p then
        p = CreateFrame("Frame", nil, f.grade)
        p:SetID(bag)
        p:SetSize(1, 1)
        p:SetPoint("TOPLEFT")
        proxies[bag] = p
    end
    return p
end

local function NovoBotao(bag, slot)
    local nome = "BolsaOrganizadaItem" .. bag .. "_" .. slot
    local b = CreateFrame("ItemButton", nome, Proxy(bag), "ContainerFrameItemButtonTemplate")
    b:SetID(slot)
    b:SetScript("OnEvent", nil)
    b:SetScript("OnShow", nil)
    b:SetSize(TAM, TAM)
    b.bag, b.slot = bag, slot
    b.Cooldown = b.Cooldown or _G[nome .. "Cooldown"]
    b.BO_quest = b.IconQuestTexture or _G[nome .. "IconQuestTexture"]
    if b.BattlepayItemTexture then b.BattlepayItemTexture:Hide() end
    if b.NewItemTexture then b.NewItemTexture:Hide() end

    b.BO_marca = b:CreateTexture(nil, "OVERLAY", nil, 3)
    b.BO_marca:SetTexture(BRANCO)
    b.BO_marca:SetHeight(3)
    b.BO_marca:SetPoint("TOPLEFT", 2, -2)
    b.BO_marca:SetPoint("TOPRIGHT", -2, -2)
    b.BO_marca:Hide()

    -- setinha verde: equipamento melhor que o vestido (mesmo cálculo do OneForAll)
    b.BO_seta = b:CreateTexture(nil, "OVERLAY", nil, 7)
    b.BO_seta:SetSize(16, 16)
    b.BO_seta:SetPoint("TOPLEFT", 1, -1)
    if not (C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo("bags-greenarrow") and pcall(b.BO_seta.SetAtlas, b.BO_seta, "bags-greenarrow")) then
        b.BO_seta:SetTexture("Interface\\AddOns\\BolsaOrganizada\\SetaMelhor")
    end
    b.BO_seta:Hide()

    b.BO_setTxt = b:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
    b.BO_setTxt:SetPoint("BOTTOMLEFT", 3, 3)
    b.BO_setTxt:SetTextColor(0.2, 1, 0.8)
    b.BO_setTxt:Hide()

    b:HookScript("OnEnter", function(self) BO.Seguro("item OnEnter", J.AoPassarItem, self) end)
    b:Hide()
    botoes[bag] = botoes[bag] or {}
    botoes[bag][slot] = b
    return b
end

function J.AtualizarCooldown(b)
    if not b.Cooldown then return end
    if b.BO_info and b.BO_info.itemID then
        local s, d, e = C_Container.GetContainerItemCooldown(b.bag, b.slot)
        CooldownFrame_Set(b.Cooldown, s or 0, d or 0, e)
    else
        CooldownFrame_Set(b.Cooldown, 0, 0, 0)
        b.Cooldown:Hide()
    end
end

function J.AtualizarNovo(b)
    local novo = b.BO_info and b.BO_info.itemID and C_NewItems and C_NewItems.IsNewItem(b.bag, b.slot)
    b.BO_novo = novo and true or false
    local t = b.NewItemTexture
    if not t then return end
    if b.BO_novo then
        local q = b.BO_info.quality
        t:SetAtlas((q and NEW_ITEM_ATLAS_BY_QUALITY and NEW_ITEM_ATLAS_BY_QUALITY[q]) or "bags-glow-white")
        t:Show()
        if b.flashAnim and not b.flashAnim:IsPlaying() then b.flashAnim:Play() end
        if b.newitemglowAnim and not b.newitemglowAnim:IsPlaying() then b.newitemglowAnim:Play() end
    else
        t:Hide()
        if b.flashAnim then b.flashAnim:Stop() end
        if b.newitemglowAnim then b.newitemglowAnim:Stop() end
    end
end

function J.AtualizarBotao(b)
    local bag, slot = b.bag, b.slot
    local info = C_Container.GetContainerItemInfo(bag, slot)
    b.BO_info = info
    if info and info.itemID then
        SetItemButtonTexture(b, info.iconFileID)
        SetItemButtonCount(b, info.stackCount)
        SetItemButtonQuality(b, info.quality, info.hyperlink, false, info.isBound)
        SetItemButtonDesaturated(b, info.isLocked)

        local _, _, _, _, _, classe, sub = C_Item.GetItemInfoInstant(info.itemID)
        b.BO_classe, b.BO_sub = classe or 99, sub or 99
        b.BO_cat = BO.Classificar(bag, slot, info)
        b.BO_sets = BO.SetsDoItem(bag, slot)
        b.BO_setNome = BO.NomeDoSet(bag, slot)
        if b.BO_sets then
            -- 3 primeiras letras de cada set: "Hea", "Ret", "Hea+Ret"
            local curtos = {}
            for i, nome in ipairs(b.BO_sets) do curtos[i] = nome:sub(1, 3) end
            b.BO_setTxt:SetText(table.concat(curtos, "+"))
            b.BO_setTxt:SetTextColor(0.2, 1, 0.8)
            b.BO_setTxt:Show()
        elseif b.BO_cat == "equip" and not info.isBound
            and select(14, C_Item.GetItemInfo(info.itemID)) == 2 then
            -- equipamento "Bind on Equip" ainda não vinculado: dá para vender no leilão
            b.BO_setTxt:SetText("BoE")
            b.BO_setTxt:SetTextColor(1, 1, 1)
            b.BO_setTxt:Show()
        else
            b.BO_setTxt:Hide()
        end
        b.BO_qual = info.quality or 0
        b.BO_nome = string.lower((info.hyperlink and info.hyperlink:match("%[(.-)%]")) or "")

        local melhor = false
        if BO.db.setinhas ~= false and (b.BO_classe == 2 or b.BO_classe == 4) and BO.Comparar then
            if not C_Item.GetItemInfo(info.itemID) then
                J.esperandoDados = true
            else
                melhor = BO.Comparar.EhMelhor(info.itemID, info.hyperlink)
            end
        end
        b.BO_melhor = melhor
        b.BO_seta:SetShown(melhor)

        local c = BO.CatPorId[b.BO_cat]
        if c and BO.db.marcadores then
            b.BO_marca:SetVertexColor(c.cor[1], c.cor[2], c.cor[3], 1)
            b.BO_marca:Show()
        else
            b.BO_marca:Hide()
        end
        if b.JunkIcon then b.JunkIcon:SetShown(b.BO_cat == "lixo") end

        -- moldura dourada só para o que uma missão do diário pede agora; "!" para item que inicia missão
        local q = b.BO_cat == "missao" and C_Container.GetContainerItemQuestInfo and C_Container.GetContainerItemQuestInfo(bag, slot)
        if b.BO_quest then
            if q and q.questID and not q.isActive then
                b.BO_quest:SetTexture(TEXTURE_ITEM_QUEST_BANG)
                b.BO_quest:Show()
            elseif b.BO_cat == "missao" then
                b.BO_quest:SetTexture(TEXTURE_ITEM_QUEST_BORDER)
                b.BO_quest:Show()
            else
                b.BO_quest:Hide()
            end
        end
    else
        SetItemButtonTexture(b, FUNDO_SLOT)
        SetItemButtonCount(b, 0)
        SetItemButtonQuality(b, nil)
        SetItemButtonDesaturated(b, false)
        b.BO_cat, b.BO_nome, b.BO_sets, b.BO_setNome = nil, nil, nil, nil
        b.BO_marca:Hide()
        b.BO_setTxt:Hide()
        b.BO_seta:Hide()
        b.BO_melhor = false
        if b.JunkIcon then b.JunkIcon:Hide() end
        if b.BO_quest then b.BO_quest:Hide() end
    end
    J.AtualizarNovo(b)
    J.AtualizarCooldown(b)
    if GameTooltip:IsOwned(b) then
        local fn = b:GetScript("OnEnter")
        if fn then fn(b) end
    end
end

function J.AoPassarItem(b)
    if b.BO_novo and C_NewItems then
        C_NewItems.RemoveNewItem(b.bag, b.slot)
        J.AtualizarNovo(b)
        J.contagem.novos = math.max(0, (J.contagem.novos or 1) - 1)
        J.AtualizarChips()
        J.AplicarDestaque()
    end
end

--------------------------------------------------------------------------------
-- Filtro e busca
--------------------------------------------------------------------------------
function J.Combina(b)
    local fil = J.filtro
    if fil ~= "tudo" then
        if not b.BO_cat then return false end
        if fil == "novos" then
            if not b.BO_novo then return false end
        elseif fil:sub(1, 4) == "set:" then
            if not b.BO_sets or not tContains(b.BO_sets, fil:sub(5)) then return false end
        elseif b.BO_cat ~= fil then
            return false
        end
    end
    if J.busca ~= "" then
        if not b.BO_nome then return false end
        if not b.BO_nome:find(J.busca, 1, true) then
            local c = BO.CatPorId[b.BO_cat]
            local noSet = b.BO_setNome and string.lower(b.BO_setNome):find(J.busca, 1, true)
            if not noSet and not (c and string.lower(c.nome):find(J.busca, 1, true)) then return false end
        end
    end
    return true
end

function J.AplicarDestaque()
    local foco = J.bolsaFoco
    for _, b in ipairs(visiveis) do
        local ok = J.Combina(b) and (foco == nil or b.bag == foco)
        b:SetAlpha(ok and 1 or 0.22)
    end
end

--------------------------------------------------------------------------------
-- Chips de categoria (filtros clicáveis com a cor e a quantidade)
--------------------------------------------------------------------------------
local function Chip(i)
    local c = chips[i]
    if not c then
        c = BotaoTexto(f.chips, "", 40, CHIP_H, true)
        c.txt:SetFontObject("GameFontHighlight")
        c:SetScript("OnClick", function(self)
            J.filtro = (J.filtro == self.id and self.id ~= "tudo") and "tudo" or self.id
            J.Layout()
        end)
        chips[i] = c
    end
    return c
end

function J.AtualizarChips()
    if not f then return end
    local cont = J.contagem
    local lista = { { id = "tudo", nome = "Tudo", hex = "ffffd100", n = cont.tudo or 0 } }
    if (cont.novos or 0) > 0 then
        lista[#lista + 1] = { id = "novos", nome = "Novos", hex = "ff66ccff", n = cont.novos }
    elseif J.filtro == "novos" then
        J.filtro = "tudo"
    end
    local temFiltro = (J.filtro == "tudo" or J.filtro == "novos")
    for _, c in ipairs(BO.Categorias) do
        if c.id == "set" then
            -- um botão por set do Gerenciador de Equipamentos
            for _, nome in ipairs(J.setsNaOrdem or {}) do
                local id = "set:" .. nome
                lista[#lista + 1] = { id = id, nome = nome, hex = c.hex, n = cont[id], cor = c.cor }
                if J.filtro == id then temFiltro = true end
            end
        elseif (cont[c.id] or 0) > 0 then
            lista[#lista + 1] = { id = c.id, nome = c.nome, hex = c.hex, n = cont[c.id], cor = c.cor }
            if J.filtro == c.id then temFiltro = true end
        end
    end
    if not temFiltro then J.filtro = "tudo" end

    local largura = f.grade:GetWidth()
    local x, y = 0, 0
    for i, d in ipairs(lista) do
        local c = Chip(i)
        c.id = d.id
        c.txt:SetText("|c" .. d.hex .. d.nome .. "|r " .. d.n)
        local w = math.ceil(c.txt:GetStringWidth()) + 16
        c:SetWidth(w)
        if x > 0 and x + w > largura then x, y = 0, y + CHIP_H + 3 end
        c:ClearAllPoints()
        c:SetPoint("TOPLEFT", f.chips, "TOPLEFT", x, -y)
        local ativo = (J.filtro == d.id)
        local t = Tema()
        local fundo = t.titulo
        local mais = ativo and 0.22 or 0
        c:SetBackdropColor(math.min(1, fundo[1] + mais), math.min(1, fundo[2] + mais), math.min(1, fundo[3] + mais), 1)
        local cor = d.cor or t.borda
        c:SetBackdropBorderColor(cor[1], cor[2], cor[3], ativo and 1 or 0.55)
        c:Show()
        x = x + w + 4
    end
    for i = #lista + 1, #chips do chips[i]:Hide() end
    local altura = y + CHIP_H
    f.chips:SetSize(largura, altura)
    return altura
end

--------------------------------------------------------------------------------
-- Layout
--------------------------------------------------------------------------------
local function Cabecalho(i)
    local h = cabecalhos[i]
    if not h then
        h = f.grade:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        cabecalhos[i] = h
    end
    return h
end

local function OrdemSecao(a, b)
    if a.BO_classe ~= b.BO_classe then return a.BO_classe < b.BO_classe end
    if a.BO_sub ~= b.BO_sub then return a.BO_sub < b.BO_sub end
    if a.BO_qual ~= b.BO_qual then return a.BO_qual > b.BO_qual end
    if a.BO_nome ~= b.BO_nome then return a.BO_nome < b.BO_nome end
    if a.bag ~= b.bag then return a.bag < b.bag end
    return a.slot < b.slot
end

local function Colocar(b, x, y)
    b:ClearAllPoints()
    b:SetPoint("TOPLEFT", f.grade, "TOPLEFT", x * (TAM + ESP), -y)
    b:Show()
    visiveis[#visiveis + 1] = b
end

function J.Layout()
    if not f then return end
    J.sujo = false
    BO.AtualizarSets()

    for _, porSlot in pairs(botoes) do
        for _, b in pairs(porSlot) do b:Hide() end
    end
    for _, h in ipairs(cabecalhos) do h:Hide() end
    for k in pairs(visiveis) do visiveis[k] = nil end

    -- lê todos os slots
    local lista, livres, total = {}, 0, 0
    local cont = { tudo = 0, novos = 0 }
    local setsVistos = {}
    for _, bag in ipairs(BO.Bolsas()) do
        local n = C_Container.GetContainerNumSlots(bag) or 0
        for slot = 1, n do
            local b = botoes[bag] and botoes[bag][slot]
            if not b then
                if InCombatLockdown() then
                    J.faltaCriar = true
                else
                    b = NovoBotao(bag, slot)
                end
            end
            if b then
                J.AtualizarBotao(b)
                total = total + 1
                if b.BO_cat then
                    cont.tudo = cont.tudo + 1
                    cont[b.BO_cat] = (cont[b.BO_cat] or 0) + 1
                    if b.BO_novo then cont.novos = cont.novos + 1 end
                    if b.BO_sets then
                        for _, nome in ipairs(b.BO_sets) do
                            local id = "set:" .. nome
                            if not cont[id] then
                                cont[id] = 0
                                setsVistos[#setsVistos + 1] = nome
                            end
                            cont[id] = cont[id] + 1
                        end
                    end
                else
                    livres = livres + 1
                end
                lista[#lista + 1] = b
            end
        end
    end
    J.contagem = cont
    local ordemSets = BO.OrdemDosSets()
    table.sort(setsVistos, function(a, b)
        local oa, ob = ordemSets[a] or 999, ordemSets[b] or 999
        if oa ~= ob then return oa < ob end
        return a < b
    end)
    J.setsNaOrdem = setsVistos

    local col = BO.db.colunas
    local largura = col * (TAM + ESP) - ESP
    f.grade:SetWidth(largura)
    local alturaChips = J.AtualizarChips()

    local altura = 0
    if BO.db.vista == "secoes" then
        -- Seções no estilo do BetterBags
        local grupos, vazios = {}, {}
        for _, b in ipairs(lista) do
            if b.BO_cat then
                grupos[b.BO_cat] = grupos[b.BO_cat] or {}
                table.insert(grupos[b.BO_cat], b)
            else
                vazios[#vazios + 1] = b
            end
        end
        local y, hi = 0, 0
        local function Secao(titulo, hex, g)
            table.sort(g, OrdemSecao)
            hi = hi + 1
            local h = Cabecalho(hi)
            h:ClearAllPoints()
            h:SetPoint("TOPLEFT", f.grade, "TOPLEFT", 2, -y)
            h:SetText("|c" .. hex .. titulo .. "|r  |cff999999" .. #g .. "|r")
            h:Show()
            y = y + 19
            local x = 0
            for _, b in ipairs(g) do
                if x >= col then x, y = 0, y + TAM + ESP end
                Colocar(b, x, y)
                x = x + 1
            end
            y = y + TAM + 10
        end
        local geral = (J.filtro == "tudo" or J.filtro == "novos")
        for _, c in ipairs(BO.Categorias) do
            local g = grupos[c.id]
            if g and #g > 0 then
                if c.id == "set" then
                    -- uma seção por set (item em dois sets aparece na seção "Healer + Retribution")
                    local porSet, ordem = {}, {}
                    for _, b in ipairs(g) do
                        local nome = b.BO_setNome or "Set"
                        if not porSet[nome] then porSet[nome] = {}; ordem[#ordem + 1] = nome end
                        table.insert(porSet[nome], b)
                    end
                    local ordemS = BO.OrdemDosSets()
                    table.sort(ordem, function(a, b)
                        local oa, ob = ordemS[a] or 999, ordemS[b] or 999
                        if oa ~= ob then return oa < ob end
                        return a < b
                    end)
                    for _, nome in ipairs(ordem) do
                        local mostra = geral
                        if J.filtro:sub(1, 4) == "set:" then
                            mostra = tContains(porSet[nome][1].BO_sets, J.filtro:sub(5))
                        end
                        if mostra then Secao("Set: " .. nome, c.hex, porSet[nome]) end
                    end
                elseif geral or J.filtro == c.id then
                    Secao(c.nome, c.hex, g)
                end
            end
        end
        -- Espaço livre: um quadradinho com o número; clique com um item na mão para guardar.
        if J.filtro == "tudo" then
            hi = hi + 1
            local h = Cabecalho(hi)
            h:ClearAllPoints()
            h:SetPoint("TOPLEFT", f.grade, "TOPLEFT", 2, -y)
            h:SetText("|cffccccccEspaço livre|r")
            h:Show()
            y = y + 19
            f.livre:ClearAllPoints()
            f.livre:SetPoint("TOPLEFT", f.grade, "TOPLEFT", 0, -y)
            f.livre.txt:SetText(livres)
            f.livre:Show()
            y = y + TAM + 2
        else
            f.livre:Hide()
        end
        altura = math.max(y, TAM)
    else
        -- Grade no estilo do Bagnon: todos os slots na ordem das bolsas
        f.livre:Hide()
        if BO.db.invertido then
            local n = #lista
            for i = 1, math.floor(n / 2) do lista[i], lista[n - i + 1] = lista[n - i + 1], lista[i] end
        end
        local x, linha = 0, 0
        for _, b in ipairs(lista) do
            if x >= col then x, linha = 0, linha + 1 end
            Colocar(b, x, linha * (TAM + ESP))
            x = x + 1
        end
        altura = (linha + 1) * (TAM + ESP) - ESP
    end

    f.grade:SetHeight(math.max(altura, 1))
    local alturaBolsas = J.AtualizarBolsas() or 0
    J.natural = { largura + 2 * MARGEM, TOPO + alturaBolsas + alturaChips + 6 + altura + RODAPE }
    J.AjustarTamanho()

    J.AplicarDestaque()
    f.livres:SetText("Livres: |cffffffff" .. livres .. "|r / " .. total)
    J.AtualizarDinheiro()
    J.AtualizarVender()
    J.AtualizarTextos()
end

function J.AtualizarDinheiro()
    if not f then return end
    local dinheiro = GetMoney() or 0
    if GetMoneyString then
        f.dinheiro:SetText(GetMoneyString(dinheiro, true))
    else
        f.dinheiro:SetText(GetCoinTextureString(dinheiro))
    end
end

function J.AtualizarVender()
    if not f then return end
    local noVendedor = MerchantFrame and MerchantFrame:IsShown()
    f.vender:SetShown(noVendedor and (J.contagem.lixo or 0) > 0 and not J.vendendo)
end

--------------------------------------------------------------------------------
-- Vender lixo (itens cinza que valem algo)
--------------------------------------------------------------------------------
function J.VenderLixo()
    if J.vendendo or not (MerchantFrame and MerchantFrame:IsShown()) then return end
    local fila, valor = {}, 0
    for _, bag in ipairs(BO.Bolsas()) do
        for slot = 1, C_Container.GetContainerNumSlots(bag) or 0 do
            local info = C_Container.GetContainerItemInfo(bag, slot)
            if info and info.itemID and info.quality == 0 and not info.hasNoValue and not info.isLocked then
                fila[#fila + 1] = { bag, slot }
                local preco = select(11, C_Item.GetItemInfo(info.itemID)) or 0
                valor = valor + preco * (info.stackCount or 1)
            end
        end
    end
    if #fila == 0 then return end
    J.vendendo = true
    J.AtualizarVender()
    local i = 0
    local relogio
    relogio = C_Timer.NewTicker(0.15, function()
        BO.Seguro("VenderLixo", function()
            i = i + 1
            local it = fila[i]
            if not it or not (MerchantFrame and MerchantFrame:IsShown()) then
                relogio:Cancel()
                J.vendendo = false
                local vendidos = i - 1
                local txt = GetMoneyString and GetMoneyString(valor, true) or tostring(valor)
                BO.Msg(vendidos .. " itens de lixo vendidos" .. (vendidos == #fila and (" por " .. txt) or "") .. ".")
                J.AtualizarVender()
                return
            end
            C_Container.UseContainerItem(it[1], it[2])
        end)
    end)
end

--------------------------------------------------------------------------------
-- Menu de opções (botão Opções ou clique direito na janela)
--------------------------------------------------------------------------------
local function Mudou()
    J.Layout()
end

function J.Menu(dono)
    if not (MenuUtil and MenuUtil.CreateContextMenu) then
        BO.Msg("/bolsa ajuda para ver os comandos.")
        return
    end
    MenuUtil.CreateContextMenu(dono, function(_, raiz)
        raiz:CreateTitle("Bolsa Organizada " .. BO.versao)

        local temas = raiz:CreateButton("Tema")
        for _, t in ipairs(BO.Temas) do
            temas:CreateRadio(t.nome, function() return Tema().id == t.id end,
                function() BO.db.tema = t.id; J.AplicarTema() end)
        end
        raiz:CreateButton("Tamanho e itens por linha...", function() J.AbrirAjustes() end)
        raiz:CreateCheckbox("Faixa colorida da categoria", function() return BO.db.marcadores end,
            function() BO.db.marcadores = not BO.db.marcadores; Mudou() end)
        raiz:CreateCheckbox("Setinha verde em equipamento melhor", function() return BO.db.setinhas ~= false end,
            function() BO.db.setinhas = (BO.db.setinhas == false); Mudou() end)
        local comparar = raiz:CreateButton("Comparar equipamento como")
        local dadosClasse = BO.Pesos and BO.Pesos[select(2, UnitClass("player"))]
        comparar:CreateRadio("Automático (talentos): " .. (BO.Comparar and BO.Comparar.SpecAuto and BO.Comparar.SpecAuto() or "?"),
            function() return BO.db.specComparar == nil end,
            function() BO.db.specComparar = nil; BO.Comparar.Zerar(); Mudou() end)
        for i, sp in ipairs(dadosClasse and dadosClasse.specs or {}) do
            comparar:CreateRadio(sp.name, function() return BO.db.specComparar == i end,
                function() BO.db.specComparar = i; BO.Comparar.Zerar(); Mudou() end)
        end
        raiz:CreateCheckbox("Abrir sempre em cima da bolsa", function() return BO.db.automatico end,
            function()
                BO.db.automatico = not BO.db.automatico
                J.Posicionar()
            end)
        raiz:CreateCheckbox("Abrir sozinha no vendedor, correio e banco", function() return BO.db.abrirSozinha end,
            function() BO.db.abrirSozinha = not BO.db.abrirSozinha end)
        raiz:CreateDivider()
        raiz:CreateTitle("Botão Arrumar")
        raiz:CreateCheckbox("Arrumar de trás para frente", function() return BO.db.invertido end,
            function() BO.db.invertido = not BO.db.invertido; Mudou() end)
        if C_Container.SortBags then
            raiz:CreateCheckbox("Usar a arrumação do jogo (rápida, sem categorias)",
                function() return BO.db.arrumarBlizzard end,
                function() BO.db.arrumarBlizzard = not BO.db.arrumarBlizzard end)
        end
        raiz:CreateDivider()
        raiz:CreateButton("Voltar a janela para o lugar padrão", function() J.PosicaoPadrao() end)
    end)
end

--------------------------------------------------------------------------------
-- Criação da janela
--------------------------------------------------------------------------------
local function SalvarPosicao()
    local p, _, rp, x, y = f:GetPoint(1)
    BO.db.pos = { p, rp, x, y }
end

-- Onde a outra bolsa abre: a do Bagnon (se estiver ligado), senão o canto da bolsa do jogo.
-- Retângulo da janela do Bagnon na tela (esquerda, baixo, direita, cima), se ele estiver ligado.
local function LocalDaBolsa()
    for _, nome in ipairs({ "BagBrother", "Bagnon" }) do
        local g = _G[nome]
        if type(g) == "table" and type(g.Frames) == "table" and g.Frames.Get then
            local ok, fr = pcall(g.Frames.Get, g.Frames, "inventory")
            if ok and type(fr) == "table" and fr[0] and fr.GetRight then
                local l, b, r, t = fr:GetLeft(), fr:GetBottom(), fr:GetRight(), fr:GetTop()
                if l and b and r and t then
                    local esc = fr:GetEffectiveScale()
                    return l * esc, b * esc, r * esc, t * esc
                end
            end
        end
    end
end

local SOBRA = 6   -- quanto a nossa janela passa da outra em cada lado

-- Tamanho = o do conteúdo, mas nunca menor que a bolsa que estamos cobrindo.
function J.AjustarTamanho()
    if not f or not J.natural then return end
    local w, h = J.natural[1], J.natural[2]
    if BO.db.automatico then
        local l, b, r, t = LocalDaBolsa()
        if l then
            local esc = f:GetEffectiveScale()
            w = math.max(w, (r - l) / esc + 2 * SOBRA)
            h = math.max(h, (t - b) / esc + 2 * SOBRA)
        end
    end
    f:SetSize(w, h)
end

function J.Posicionar()
    if not f then return end
    f:ClearAllPoints()
    local pos = BO.db.pos
    if BO.db.automatico or not pos then
        local _, b, r = LocalDaBolsa()
        if r then
            local esc = f:GetEffectiveScale()
            f:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMLEFT", r / esc + SOBRA, b / esc - SOBRA)
        else
            f:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMRIGHT", -50, 100)
        end
    else
        f:SetPoint(pos[1], UIParent, pos[2], pos[3], pos[4])
    end
    J.AjustarTamanho()
end

function J.PosicaoPadrao()
    if not BO.db then return end
    BO.db.pos = nil
    BO.db.automatico = true
    J.Posicionar()
    BO.Msg("a janela volta a abrir em cima da bolsa.")
end

function J.MudarEscala(n)
    n = math.floor(n * 100 + 0.5) / 100
    if math.abs((BO.db.escala or 1) - n) < 0.001 and f and math.abs(f:GetScale() - n) < 0.001 then return end
    BO.db.escala = n
    if not f then return end
    if BO.db.automatico then
        f:SetScale(n)
        J.Posicionar()
    else
        -- mantém o canto inferior direito no mesmo lugar da tela
        local r, b = f:GetRight(), f:GetBottom()
        local antes = f:GetEffectiveScale()
        f:SetScale(n)
        if r and b then
            local depois = f:GetEffectiveScale()
            f:ClearAllPoints()
            f:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMLEFT", r * antes / depois, b * antes / depois)
            SalvarPosicao()
        end
    end
end

function J.AplicarTema()
    if not f then return end
    for _, it in ipairs(temados) do Pintar(it[1], it[2]) end
    local t = Tema()
    f.titulo:SetTextColor(t.destaque[1], t.destaque[2], t.destaque[3])
    J.AtualizarChips()
end

function J.Criar()
    if f then return f end
    f = CreateFrame("Frame", "BolsaOrganizadaFrame", UIParent, "BackdropTemplate")
    J.f = f
    Moldura(f)
    Temar(f, "janela")
    f:SetFrameStrata("DIALOG")
    f:SetToplevel(true)
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScale(BO.db.escala or 1)
    f:Hide()
    tinsert(UISpecialFrames, "BolsaOrganizadaFrame")

    f:SetScript("OnDragStart", function(self) self:StartMoving() end)
    f:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        pcall(self.SetUserPlaced, self, false)
        BO.Seguro("SalvarPosicao", SalvarPosicao)
        if BO.db.automatico then
            BO.db.automatico = false
            BO.Msg("posição fixada aqui. Para voltar a abrir em cima da bolsa: Opções > Abrir sempre em cima da bolsa.")
        end
    end)
    f:SetScript("OnMouseUp", function(self, botao)
        if botao == "RightButton" then J.Menu(self) end
    end)
    f:SetScript("OnShow", function() BO.Seguro("OnShow", J.AoMostrar) end)
    f:SetScript("OnHide", function() BO.Seguro("OnHide", J.AoEsconder) end)

    -- Linha 1: título, opções e fechar
    f.faixa = f:CreateTexture(nil, "BORDER")
    f.faixa:SetPoint("TOPLEFT", 4, -4)
    f.faixa:SetPoint("TOPRIGHT", -4, -4)
    f.faixa:SetHeight(28)
    Temar(f.faixa, "faixa")

    f.titulo = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    f.titulo:SetPoint("TOPLEFT", 14, -11)
    f.titulo:SetText("Bolsa de " .. (UnitName("player") or ""))

    f.fechar = CreateFrame("Button", nil, f, "UIPanelCloseButton")
    f.fechar:SetPoint("TOPRIGHT", 1, 0)
    f.fechar:SetScript("OnClick", function() f:Hide() end)

    f.opcoes = BotaoTexto(f, "Opções", 70, 22)
    f.opcoes:SetPoint("RIGHT", f.fechar, "LEFT", -2, 0)
    f.opcoes:SetScript("OnClick", function(self) J.Menu(self) end)

    -- Linha 2: Arrumar, modo de ver e busca
    f.arrumar = BotaoTexto(f, "Arrumar", 96, 26)
    f.arrumar:SetPoint("TOPLEFT", MARGEM, -38)
    f.arrumar.icone = f.arrumar:CreateTexture(nil, "ARTWORK")
    f.arrumar.icone:SetTexture("Interface\\Icons\\INV_Pet_Broom")
    f.arrumar.icone:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    f.arrumar.icone:SetSize(18, 18)
    f.arrumar.icone:SetPoint("LEFT", 6, 0)
    f.arrumar.txt:ClearAllPoints()
    f.arrumar.txt:SetPoint("LEFT", f.arrumar.icone, "RIGHT", 4, 0)
    f.arrumar:SetScript("OnClick", function() BO.Arrumar.Iniciar() end)

    f.vista = BotaoTexto(f, "", 104, 26)
    f.vista:SetPoint("LEFT", f.arrumar, "RIGHT", 4, 0)
    f.vista:SetScript("OnClick", function()
        BO.db.vista = (BO.db.vista == "grade") and "secoes" or "grade"
        J.Layout()
    end)

    f.buscaCaixa = CreateFrame("EditBox", "BolsaOrganizadaBusca", f, "SearchBoxTemplate")
    f.buscaCaixa:SetHeight(24)
    f.bolsasBotao = BotaoTexto(f, "Bolsas", 72, 26)
    f.bolsasBotao:SetPoint("LEFT", f.vista, "RIGHT", 4, 0)
    f.bolsasBotao:SetScript("OnClick", function()
        BO.db.mostrarBolsas = not BO.db.mostrarBolsas
        J.bolsaFoco = nil
        J.Layout()
    end)

    -- Faixa das bolsas equipadas (aparece embaixo dos botões quando "Bolsas" está ligado)
    f.bolsas = CreateFrame("Frame", nil, f)
    f.bolsas:SetPoint("TOPLEFT", MARGEM, -TOPO)
    f.bolsas:SetSize(100, BOLSA_TAM)
    f.bolsas.dica = f.bolsas:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    f.bolsas.dica:SetJustifyH("LEFT")
    f.bolsas.dica:SetText("Arraste uma bolsa para cá para equipar.\nClique para ver os espaços dela.")
    f.bolsas:Hide()

    f.buscaCaixa:SetPoint("LEFT", f.bolsasBotao, "RIGHT", 10, 0)
    f.buscaCaixa:SetPoint("RIGHT", f, "RIGHT", -12, 0)
    f.buscaCaixa:SetAutoFocus(false)
    f.buscaCaixa:HookScript("OnTextChanged", function(self)
        local txt = string.lower(self:GetText() or "")
        if txt ~= J.busca then
            J.busca = txt
            BO.Seguro("Busca", J.AplicarDestaque)
        end
    end)

    -- Chips e grade
    f.chips = CreateFrame("Frame", nil, f)
    f.chips:SetPoint("TOPLEFT", MARGEM, -TOPO)   -- reposicionado em J.AtualizarBolsas
    f.chips:SetSize(100, CHIP_H)
    f.grade = CreateFrame("Frame", nil, f)
    f.grade:SetPoint("TOPLEFT", f.chips, "BOTTOMLEFT", 0, -6)
    f.grade:SetSize(100, 100)

    -- Quadradinho de espaço livre (vista em seções)
    f.livre = CreateFrame("Button", nil, f.grade)
    f.livre:SetSize(TAM, TAM)
    f.livre.fundo = f.livre:CreateTexture(nil, "BACKGROUND")
    f.livre.fundo:SetAllPoints()
    f.livre.fundo:SetTexture(FUNDO_SLOT)
    f.livre.txt = f.livre:CreateFontString(nil, "OVERLAY", "NumberFontNormalLarge")
    f.livre.txt:SetPoint("CENTER")
    local function Guardar()
        if GetCursorInfo() ~= "item" then return end
        for _, bag in ipairs(BO.Bolsas()) do
            if BO.BolsaComum(bag) then
                for slot = 1, C_Container.GetContainerNumSlots(bag) or 0 do
                    if not C_Container.GetContainerItemInfo(bag, slot) then
                        C_Container.PickupContainerItem(bag, slot)
                        return
                    end
                end
            end
        end
    end
    f.livre:SetScript("OnClick", function() BO.Seguro("Guardar", Guardar) end)
    f.livre:SetScript("OnReceiveDrag", function() BO.Seguro("Guardar", Guardar) end)
    f.livre:Hide()

    -- Rodapé
    f.livres = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    f.livres:SetPoint("BOTTOMLEFT", 14, 13)
    f.dinheiro = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    f.dinheiro:SetPoint("BOTTOMRIGHT", -14, 13)
    f.vender = BotaoTexto(f, "Vender lixo", 104, 24)
    f.vender:SetPoint("BOTTOM", f, "BOTTOM", 0, 7)
    f.vender:SetScript("OnClick", function() BO.Seguro("VenderLixo", J.VenderLixo) end)
    f.vender:Hide()

    J.AplicarTema()
    J.Posicionar()
    return f
end

--------------------------------------------------------------------------------
-- Faixa de bolsas: ver, trocar e equipar bolsas (arrastar, como na barra do jogo)
--------------------------------------------------------------------------------
local botoesBolsa = {}

local function SlotDaBolsa(bag)
    if bag == 0 then return nil end
    if C_Container.ContainerIDToInventoryID then return C_Container.ContainerIDToInventoryID(bag) end
    return ContainerIDToInventoryID and ContainerIDToInventoryID(bag)
end

local function AtualizarBotaoBolsa(bb)
    local bag = bb.bag
    local slot = bb.slotInv
    local icone
    if bag == 0 then
        icone = 130716   -- mochila
    else
        icone = slot and GetInventoryItemTexture("player", slot)
    end
    bb.icone:SetTexture(icone or "Interface\\PaperDoll\\UI-PaperDoll-Slot-Bag")
    local n = C_Container.GetContainerNumSlots(bag) or 0
    local livres = n > 0 and C_Container.GetContainerNumFreeSlots(bag) or 0
    bb.contagem:SetText(n > 0 and (livres .. "/" .. n) or "")
    bb.icone:SetDesaturated(slot and IsInventoryItemLocked(slot) and true or false)
    bb.foco:SetShown(J.bolsaFoco == bag)
end

local function NovoBotaoBolsa(bag)
    local bb = CreateFrame("Button", "BolsaOrganizadaBolsa" .. bag, f.bolsas)
    bb:SetSize(BOLSA_TAM, BOLSA_TAM)
    bb.icone = bb:CreateTexture(nil, "ARTWORK")
    bb.icone:SetAllPoints()
    bb.icone:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    local borda = bb:CreateTexture(nil, "OVERLAY")
    borda:SetTexture("Interface\\Buttons\\UI-Quickslot2")
    borda:SetPoint("CENTER", 0, -1)
    borda:SetSize(BOLSA_TAM * 64 / 36, BOLSA_TAM * 64 / 36)
    bb:SetPushedTexture("Interface\\Buttons\\UI-Quickslot-Depress")
    bb:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
    bb.bag = bag
    bb.slotInv = SlotDaBolsa(bag)
    bb.contagem = bb:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
    bb.contagem:SetPoint("BOTTOMRIGHT", -2, 2)
    bb.foco = bb:CreateTexture(nil, "OVERLAY")
    bb.foco:SetTexture("Interface\\Buttons\\CheckButtonHilight")
    bb.foco:SetBlendMode("ADD")
    bb.foco:SetAllPoints()
    bb.foco:Hide()
    bb:RegisterForDrag("LeftButton")
    bb:RegisterForClicks("LeftButtonUp", "RightButtonUp")

    local function Soltar(self)
        if self.bag == 0 then
            PutItemInBackpack()
        elseif self.slotInv then
            PutItemInBag(self.slotInv)
        end
    end
    bb:SetScript("OnClick", function(self)
        BO.Seguro("Bolsa clique", function()
            if CursorHasItem() then
                Soltar(self)
            else
                -- clique sem item na mão: destaca os espaços desta bolsa (clique de novo para desligar)
                J.bolsaFoco = (J.bolsaFoco ~= self.bag) and self.bag or nil
                for _, outro in pairs(botoesBolsa) do outro.foco:SetShown(J.bolsaFoco == outro.bag) end
                J.AplicarDestaque()
            end
        end)
    end)
    bb:SetScript("OnReceiveDrag", function(self) BO.Seguro("Bolsa soltar", Soltar, self) end)
    bb:SetScript("OnDragStart", function(self)
        if self.slotInv and not InCombatLockdown() then
            PickupBagFromSlot(self.slotInv)
        end
    end)
    bb:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOMLEFT")
        if self.bag == 0 then
            GameTooltip:SetText(BACKPACK_TOOLTIP or "Mochila", 1, 1, 1)
        elseif self.slotInv and GetInventoryItemLink("player", self.slotInv) then
            GameTooltip:SetInventoryItem("player", self.slotInv)
        else
            GameTooltip:SetText("Espaço de bolsa vazio", 1, 1, 1)
        end
        GameTooltip:Show()
    end)
    bb:SetScript("OnLeave", function() GameTooltip:Hide() end)
    botoesBolsa[bag] = bb
    return bb
end

-- Mostra/esconde a faixa e devolve a altura que ela ocupa.
function J.AtualizarBolsas()
    if not f then return 0 end
    local ligada = BO.db.mostrarBolsas and true or false
    local t = Tema()
    f.bolsasBotao:SetBackdropBorderColor(t.borda[1], t.borda[2], t.borda[3], ligada and 1 or 0.9)
    f.bolsasBotao.txt:SetTextColor(ligada and 1 or t.destaque[1], ligada and 1 or t.destaque[2], ligada and 1 or t.destaque[3])
    f.chips:ClearAllPoints()
    if not ligada then
        f.bolsas:Hide()
        f.chips:SetPoint("TOPLEFT", MARGEM, -TOPO)
        return 0
    end
    local x = 0
    for _, bag in ipairs(BO.Bolsas()) do
        local bb = botoesBolsa[bag]
        if not bb then
            if InCombatLockdown() then J.faltaCriar = true else bb = NovoBotaoBolsa(bag) end
        end
        if bb then
            bb:ClearAllPoints()
            bb:SetPoint("LEFT", f.bolsas, "LEFT", x, 0)
            AtualizarBotaoBolsa(bb)
            bb:Show()
            x = x + BOLSA_TAM + 4
        end
    end
    f.bolsas.dica:ClearAllPoints()
    f.bolsas.dica:SetPoint("LEFT", f.bolsas, "LEFT", x + 6, 0)
    f.bolsas.dica:SetPoint("RIGHT", f.bolsas, "RIGHT", 0, 0)
    f.bolsas:SetWidth(f.grade:GetWidth())
    f.bolsas:Show()
    f.chips:SetPoint("TOPLEFT", MARGEM, -(TOPO + BOLSAS_H))
    return BOLSAS_H
end

function J.AtualizarTextos()
    if not f then return end
    f.vista.txt:SetText(BO.db.vista == "grade" and "Ver: Grade" or "Ver: Seções")
    f.arrumar.txt:SetText(BO.Arrumar.ativo and "Parar" or "Arrumar")
end

function J.AoMudarArrumacao()
    J.AtualizarTextos()
end

--------------------------------------------------------------------------------
-- Mostrar / esconder
--------------------------------------------------------------------------------
function J.AoMostrar()
    J.AtualizarTextos()
    J.Layout()
    if BO.db.automatico then
        J.Posicionar()
        -- de novo no quadro seguinte, caso a outra bolsa tenha acabado de abrir
        C_Timer.After(0, function() BO.Seguro("Posicionar", J.Posicionar) end)
    end
    f:Raise()
    PlaySound(SOUNDKIT.IG_BACKPACK_OPEN or 862, "SFX")
end

--------------------------------------------------------------------------------
-- Painel de ajustes: barras deslizantes (como a de volume) para tamanho e itens por linha
--------------------------------------------------------------------------------
local ajustes

local function Barra(pai, titulo, minimo, maximo, passo, texto, aoMudar)
    local q = CreateFrame("Frame", nil, pai)
    q:SetSize(220, 46)
    q.titulo = q:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    q.titulo:SetPoint("TOPLEFT", 0, 0)
    q.titulo:SetText(titulo)
    q.valor = q:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    q.valor:SetPoint("TOPRIGHT", 0, 0)

    local menos = BotaoTexto(q, "-", 22, 22)
    menos:SetPoint("BOTTOMLEFT", 0, 0)
    local mais = BotaoTexto(q, "+", 22, 22)
    mais:SetPoint("BOTTOMRIGHT", 0, 0)

    local s = CreateFrame("Slider", nil, q, "BackdropTemplate")
    s:SetOrientation("HORIZONTAL")
    s:SetPoint("LEFT", menos, "RIGHT", 8, 0)
    s:SetPoint("RIGHT", mais, "LEFT", -8, 0)
    s:SetHeight(16)
    Moldura(s)
    s:SetBackdrop({ bgFile = BRANCO, edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 10,
        insets = { left = 3, right = 3, top = 3, bottom = 3 } })
    Temar(s, "botao")
    s:SetThumbTexture("Interface\\Buttons\\UI-SliderBar-Button-Horizontal")
    s:SetMinMaxValues(minimo, maximo)
    s:SetValueStep(passo)
    s:SetObeyStepOnDrag(true)
    s:EnableMouseWheel(true)
    s:SetScript("OnMouseWheel", function(self, d) self:SetValue(self:GetValue() + d * passo) end)
    s:SetScript("OnValueChanged", function(self, v)
        v = math.floor(v / passo + 0.5) * passo
        q.valor:SetText(texto(v))
        BO.Seguro("Ajuste " .. titulo, aoMudar, v)
    end)
    menos:SetScript("OnClick", function() s:SetValue(s:GetValue() - passo) end)
    mais:SetScript("OnClick", function() s:SetValue(s:GetValue() + passo) end)
    q.barra = s
    return q
end

function J.AbrirAjustes()
    if not f then return end
    if not ajustes then
        ajustes = CreateFrame("Frame", "BolsaOrganizadaAjustes", UIParent, "BackdropTemplate")
        Moldura(ajustes)
        Temar(ajustes, "janela")
        ajustes:SetFrameStrata("DIALOG")
        ajustes:SetToplevel(true)
        ajustes:EnableMouse(true)
        ajustes:SetSize(250, 150)
        ajustes:SetClampedToScreen(true)

        ajustes.titulo = ajustes:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
        ajustes.titulo:SetPoint("TOPLEFT", 14, -12)
        ajustes.titulo:SetText("Ajustes")
        local x = CreateFrame("Button", nil, ajustes, "UIPanelCloseButton")
        x:SetPoint("TOPRIGHT", 1, 0)

        ajustes.tamanho = Barra(ajustes, "Tamanho da janela", 0.6, 2.0, 0.05,
            function(v) return math.floor(v * 100 + 0.5) .. "%" end,
            function(v) J.MudarEscala(v) end)
        ajustes.tamanho:SetPoint("TOPLEFT", 15, -40)

        ajustes.colunas = Barra(ajustes, "Itens por linha", 6, 24, 1,
            function(v) return tostring(v) end,
            function(v)
                if BO.db.colunas ~= v then
                    BO.db.colunas = v
                    J.Layout()
                    if BO.db.automatico then J.Posicionar() end
                end
            end)
        ajustes.colunas:SetPoint("TOPLEFT", ajustes.tamanho, "BOTTOMLEFT", 0, -14)
        tinsert(UISpecialFrames, "BolsaOrganizadaAjustes")
    end
    ajustes:ClearAllPoints()
    ajustes:SetPoint("TOPRIGHT", f, "TOPLEFT", -4, 0)
    ajustes.tamanho.barra:SetValue(BO.db.escala or 1)
    ajustes.colunas.barra:SetValue(BO.db.colunas or 10)
    ajustes.tamanho.valor:SetText(math.floor((BO.db.escala or 1) * 100 + 0.5) .. "%")
    ajustes.colunas.valor:SetText(tostring(BO.db.colunas or 10))
    ajustes:Show()
    ajustes:Raise()
end

-- Fecha também a bolsa do Bagnon (e a do jogo) quando a nossa fecha: pelo X, ESC, B ou ao sair do vendedor.
local function FecharOutrasBolsas()
    for _, nome in ipairs({ "BagBrother", "Bagnon" }) do
        local g = _G[nome]
        if type(g) == "table" and type(g.Frames) == "table" and g.Frames.Hide then
            pcall(g.Frames.Hide, g.Frames, "inventory")
        end
    end
    if ContainerFrameCombinedBags and ContainerFrameCombinedBags:IsShown() then
        pcall(ContainerFrameCombinedBags.Hide, ContainerFrameCombinedBags)
    end
    for i = 1, NUM_CONTAINER_FRAMES or 13 do
        local cf = _G["ContainerFrame" .. i]
        if cf and cf:IsShown() and cf.GetID and BO.EhBolsaDoInventario(cf:GetID()) then
            pcall(cf.Hide, cf)
        end
    end
end

function J.AoEsconder()
    if ajustes then ajustes:Hide() end
    J.bolsaFoco = nil
    FecharOutrasBolsas()
    PlaySound(SOUNDKIT.IG_BACKPACK_CLOSE or 863, "SFX")
    if f.buscaCaixa:HasFocus() then f.buscaCaixa:ClearFocus() end
end

function J.Mostrar()
    if not BO.db then return end
    J.Criar()
    if not f:IsShown() then f:Show() end
end

function J.Esconder()
    if f and f:IsShown() then f:Hide() end
end

function J.Alternar()
    if f and f:IsShown() then J.Esconder() else J.Mostrar() end
end

function J.Aberta()
    return f and f:IsShown()
end

function J.Agendar()
    if J.Aberta() then
        BO.Agendar("Layout", 0.05, J.Layout)
    else
        J.sujo = true
    end
end

--------------------------------------------------------------------------------
-- Eventos
--------------------------------------------------------------------------------
BO.Registrar("PLAYER_LOGIN", function()
    if InCombatLockdown() then
        J.faltaCriar = true
        return
    end
    J.Criar()
    J.Layout()   -- cria os botões já no login, fora de combate
end)

BO.Registrar("PLAYER_REGEN_ENABLED", function()
    if J.faltaCriar then
        J.faltaCriar = false
        J.Criar()
        J.Layout()
    end
end)

local function MissoesMudaram()
    BO.Agendar("Diario", 0.3, function()
        BO.LerDiario()
        J.Agendar()
    end)
end
BO.Registrar("PLAYER_ENTERING_WORLD", MissoesMudaram)
BO.Registrar("QUEST_ACCEPTED", MissoesMudaram)
BO.Registrar("QUEST_REMOVED", MissoesMudaram)
BO.Registrar("QUEST_TURNED_IN", MissoesMudaram)
-- o diário às vezes só fica pronto um pouco depois de entrar no jogo: lê uma vez no primeiro aviso dele
BO.Registrar("QUEST_LOG_UPDATE", function()
    if not J.diarioPronto and C_QuestLog and C_QuestLog.GetNumQuestLogEntries
        and (C_QuestLog.GetNumQuestLogEntries() or 0) > 0 then
        J.diarioPronto = true
        MissoesMudaram()
    end
end)

BO.Registrar("BAG_UPDATE_DELAYED", J.Agendar)
-- dados de item que faltavam chegaram (só importa com a bolsa aberta e algo esperando)
BO.Registrar("GET_ITEM_INFO_RECEIVED", function()
    if J.esperandoDados and J.Aberta() then
        J.esperandoDados = false
        BO.Agendar("LayoutDados", 0.5, J.Layout)
    end
end)
BO.Registrar("EQUIPMENT_SETS_CHANGED", J.Agendar)
BO.Registrar("BAG_CONTAINER_UPDATE", J.Agendar)

BO.Registrar("ITEM_LOCK_CHANGED", function(bag, slot)
    if not J.Aberta() then return end
    if not slot then
        -- trava de um item equipado (ex.: bolsa sendo trocada)
        for _, bb in pairs(botoesBolsa) do
            if bb.slotInv == bag then bb.icone:SetDesaturated(IsInventoryItemLocked(bag) and true or false) end
        end
        return
    end
    local b = botoes[bag] and botoes[bag][slot]
    if b and b:IsShown() then
        local info = C_Container.GetContainerItemInfo(bag, slot)
        SetItemButtonDesaturated(b, info and info.isLocked)
    end
end)

BO.Registrar("BAG_UPDATE_COOLDOWN", function()
    if not J.Aberta() then return end
    for _, b in ipairs(visiveis) do J.AtualizarCooldown(b) end
end)

BO.Registrar("PLAYER_MONEY", function()
    if J.Aberta() then J.AtualizarDinheiro() end
end)

BO.Registrar("MERCHANT_SHOW", function() C_Timer.After(0.1, function() BO.Seguro("Vender", J.AtualizarVender) end) end)
BO.Registrar("MERCHANT_CLOSED", function() J.vendendo = false; J.AtualizarVender() end)
