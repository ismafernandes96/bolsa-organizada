-- Bolsa Organizada: núcleo (configurações, eventos, erros, comandos)
local ADDON, BO = ...
_G.BolsaOrganizada = BO

BO.versao = (C_AddOns and C_AddOns.GetAddOnMetadata and C_AddOns.GetAddOnMetadata(ADDON, "Version")) or "1.0.0"

BO.padrao = {
    colunas = 10,          -- itens por linha
    escala = 1,            -- tamanho da janela
    vista = "grade",       -- "grade" (Bagnon) ou "secoes" (BetterBags)
    marcadores = true,     -- faixa colorida da categoria em cima de cada item
    invertido = false,     -- arrumar de trás para frente
    arrumarBlizzard = false, -- usar a arrumação do próprio jogo (rápida, sem categorias)
    abrirSozinha = true,   -- abrir no vendedor, correio, banco, troca e leilão
    automatico = true,     -- abrir sempre em cima da bolsa (do Bagnon ou do jogo)
    tema = "classico",
    mostrarBolsas = false, -- faixa com as bolsas equipadas
    setinhas = true,       -- setinha verde em equipamento melhor
}

function BO.Msg(txt)
    print("|cffd4a017Bolsa Organizada:|r " .. tostring(txt))
end

-- Erros: tudo que roda sozinho passa por aqui e fica anotado no SavedVariables.
function BO.AnotarErro(onde, err)
    local db = BolsaOrganizadaDB
    if type(db) ~= "table" then return end
    db.erros = db.erros or {}
    local e = db.erros
    local txt = tostring(onde) .. ": " .. tostring(err)
    local ultimo = e[#e]
    if ultimo and ultimo.txt == txt then
        ultimo.n = (ultimo.n or 1) + 1
        return
    end
    e[#e + 1] = { txt = txt, quando = date("%d/%m %H:%M:%S"), versao = BO.versao, n = 1 }
    while #e > 30 do table.remove(e, 1) end
    if not BO.avisouErro then
        BO.avisouErro = true
        BO.Msg("aconteceu um erro e ele foi anotado. Digite /bolsa erros para ver.")
    end
end

function BO.Seguro(onde, fn, ...)
    local ok, err = pcall(fn, ...)
    if not ok then BO.AnotarErro(onde, err) end
    return ok
end

-- Junta pedidos repetidos numa execução só.
local pendentes = {}
function BO.Agendar(nome, atraso, fn)
    if pendentes[nome] then return end
    pendentes[nome] = true
    C_Timer.After(atraso or 0.05, function()
        pendentes[nome] = nil
        BO.Seguro(nome, fn)
    end)
end

-- Eventos
local quadro = CreateFrame("Frame")
local tratadores = {}
function BO.Registrar(evento, fn)
    if not tratadores[evento] then
        tratadores[evento] = {}
        if not pcall(quadro.RegisterEvent, quadro, evento) then
            tratadores[evento] = nil
            return false
        end
    end
    local l = tratadores[evento]
    l[#l + 1] = fn
    return true
end
quadro:SetScript("OnEvent", function(_, evento, ...)
    local l = tratadores[evento]
    if not l then return end
    for i = 1, #l do BO.Seguro(evento, l[i], ...) end
end)

-- Bolsas do inventário (0 = mochila). A bolsa de reagentes, se existir, entra na tela mas não no Arrumar.
function BO.Bolsas()
    if not BO._bolsas then
        local ultima = NUM_TOTAL_EQUIPPED_BAG_SLOTS or NUM_BAG_SLOTS or 4
        local t = {}
        for b = 0, ultima do t[#t + 1] = b end
        BO._bolsas = t
        BO.ultimaBolsa = ultima
    end
    return BO._bolsas
end

function BO.EhBolsaDoInventario(bag)
    BO.Bolsas()
    return type(bag) == "number" and bag >= 0 and bag <= BO.ultimaBolsa
end

-- Bolsa comum (onde cabe qualquer item)?
function BO.BolsaComum(bag)
    if Enum and Enum.BagIndex and Enum.BagIndex.ReagentBag and bag == Enum.BagIndex.ReagentBag then
        return false
    end
    local _, familia = C_Container.GetContainerNumFreeSlots(bag)
    return (familia or 0) == 0
end

BO.Registrar("ADDON_LOADED", function(nome)
    if nome ~= ADDON then return end
    if type(BolsaOrganizadaDB) ~= "table" then BolsaOrganizadaDB = {} end
    local db = BolsaOrganizadaDB
    for k, v in pairs(BO.padrao) do
        if db[k] == nil then db[k] = v end
    end
    db.erros = db.erros or {}
    BO.db = db
end)

BO.Registrar("PLAYER_LOGIN", function()
    local outros = {}
    for _, nome in ipairs({ "Bagnon", "BetterBags" }) do
        if C_AddOns and C_AddOns.IsAddOnLoaded and C_AddOns.IsAddOnLoaded(nome) then
            outros[#outros + 1] = nome
        end
    end
    if #outros > 0 then
        BO.Msg("o " .. table.concat(outros, " e o ") .. " também está ligado: a Bolsa Organizada abre por cima dele.")
    end
end)

-- Comandos
SLASH_BOLSAORGANIZADA1 = "/bolsa"
SLASH_BOLSAORGANIZADA2 = "/bo"
SlashCmdList.BOLSAORGANIZADA = function(msg)
    msg = (msg or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
    if msg == "arrumar" then
        BO.Arrumar.Iniciar()
    elseif msg == "spec" then
        local C = BO.Comparar
        BO.Msg("setinha compara como |cffffd100" .. tostring(C.Spec()) .. "|r. Detectado pelos talentos: " .. tostring(C.SpecAuto()) .. ".")
        if BO.db then BO.db.diagSpec = { usando = C.Spec(), auto = C.SpecAuto(), quando = date("%d/%m %H:%M") } end
    elseif msg == "erros" then
        local e = BO.db and BO.db.erros or {}
        if #e == 0 then BO.Msg("nenhum erro anotado.") return end
        for i = math.max(1, #e - 4), #e do
            BO.Msg(e[i].quando .. " (x" .. (e[i].n or 1) .. ") " .. e[i].txt)
        end
    elseif msg == "limpar" then
        if BO.db then BO.db.erros = {} end
        BO.Msg("erros apagados.")
    elseif msg == "posicao" or msg == "posição" then
        BO.Janela.PosicaoPadrao()
    elseif msg == "ajuda" then
        BO.Msg("/bolsa abre e fecha. /bolsa arrumar, /bolsa posicao, /bolsa spec, /bolsa erros, /bolsa limpar.")
    else
        BO.Janela.Alternar()
    end
end

function BolsaOrganizada_Alternar()
    BO.Janela.Alternar()
end
