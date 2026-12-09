-- Bolsa Organizada: botão Arrumar
-- Junta pilhas e depois coloca os itens na ordem das categorias (No set, Equipamento, Consumíveis,
-- Reagentes, Missão, Outros, Lixo), trocando de lugar aos poucos como o Bagnon faz.
local ADDON, BO = ...
local A = {}
BO.Arrumar = A

A.ativo = false
local MAX_PASSOS = 400
local INTERVALO = 0.1

local function Antes(a, b)
    local ca, cb = BO.OrdemCat[a.cat] or 99, BO.OrdemCat[b.cat] or 99
    if ca ~= cb then return ca < cb end
    if a.set ~= b.set then return a.set < b.set end
    if a.classe ~= b.classe then return a.classe < b.classe end
    if a.sub ~= b.sub then return a.sub < b.sub end
    if a.equip ~= b.equip then return a.equip < b.equip end
    if a.qual ~= b.qual then return a.qual > b.qual end
    if a.nivel ~= b.nivel then return a.nivel > b.nivel end
    if a.nome ~= b.nome then return a.nome < b.nome end
    if a.id ~= b.id then return a.id < b.id end
    if a.qtd ~= b.qtd then return a.qtd > b.qtd end
    return a.idx < b.idx
end
A.Antes = Antes

-- Itens de set ficam juntos por set, na ordem do Gerenciador de Equipamentos.
function A.ChaveSet(bag, slot, ordem)
    local l = BO.SetsDoItem(bag, slot)
    if not l then return "" end
    return string.format("%03d", ordem[l[1]] or 999) .. table.concat(l, "+")
end

-- Lê todos os slots das bolsas comuns.
function A.LerEspacos()
    BO.AtualizarSets()
    local ordemSets = BO.OrdemDosSets()
    local espacos = {}
    for _, bag in ipairs(BO.Bolsas()) do
        local n = C_Container.GetContainerNumSlots(bag) or 0
        if n > 0 and BO.BolsaComum(bag) then
            for slot = 1, n do
                local e = { bag = bag, slot = slot }
                local info = C_Container.GetContainerItemInfo(bag, slot)
                if info and info.itemID then
                    local nome, _, _, nivel, _, _, _, pilha = C_Item.GetItemInfo(info.itemID)
                    local _, _, _, equipLoc, _, classe, sub = C_Item.GetItemInfoInstant(info.itemID)
                    local qtd = info.stackCount or 1
                    e.item = {
                        id = info.itemID, qtd = qtd, travado = info.isLocked and true or false,
                        cat = BO.Classificar(bag, slot, info) or "outros",
                        set = A.ChaveSet(bag, slot, ordemSets),
                        classe = classe or 99, sub = sub or 99, equip = equipLoc or "",
                        qual = info.quality or 0, nivel = nivel or 0, nome = nome or "",
                        pilha = pilha or 1,
                        chave = tostring(info.hyperlink or info.itemID) .. "#" .. qtd,
                    }
                    e.chave = e.item.chave
                end
                espacos[#espacos + 1] = e
            end
        end
    end
    return espacos
end

local function Mover(de, para)
    ClearCursor()
    C_Container.PickupContainerItem(de.bag, de.slot)
    C_Container.PickupContainerItem(para.bag, para.slot)
    ClearCursor()
end

-- Um passo: devolve quantas trocas pediu e se ainda há itens travados (esperando o servidor).
function A.Passo(espacos)
    local usado, movidos, travados = {}, 0, false
    for i, e in ipairs(espacos) do
        if e.item and e.item.travado then usado[i] = true; travados = true end
    end

    -- 1) Juntar pilhas incompletas do mesmo item (a de trás vai para a da frente).
    if A.juntando then
        for i = #espacos, 2, -1 do
            local a = espacos[i].item
            if a and not usado[i] and a.qtd < a.pilha then
                for j = 1, i - 1 do
                    local b = espacos[j].item
                    local par = a.id .. ":" .. i .. ":" .. j
                    if b and not usado[j] and b.id == a.id and b.qtd < b.pilha and (A.falhas[par] or 0) < 2 then
                        A.falhas[par] = (A.falhas[par] or 0) + 1
                        Mover(espacos[i], espacos[j])
                        usado[i], usado[j] = true, true
                        movidos = movidos + 1
                        break
                    end
                end
            end
        end
        if movidos > 0 or travados then return movidos, travados end
        A.juntando = false
    end

    -- 2) Ordem final.
    local itens = {}
    for i, e in ipairs(espacos) do
        if e.item then
            e.item.idx = i
            itens[#itens + 1] = e.item
        end
    end
    table.sort(itens, Antes)

    local n = #espacos
    local desejo = {}
    for k, it in ipairs(itens) do
        local alvo = BO.db.invertido and (n - k + 1) or k
        desejo[alvo] = it.chave
    end

    local atual = {}
    for i, e in ipairs(espacos) do atual[i] = e.chave end

    for t = 1, n do
        local quero = desejo[t]
        if quero and atual[t] ~= quero and not usado[t] then
            -- procura o item que deveria estar aqui, de preferência um que também está fora do lugar
            local origem
            for s = 1, n do
                if s ~= t and not usado[s] and atual[s] == quero and atual[s] ~= desejo[s] then
                    origem = s
                    break
                end
            end
            if origem then
                Mover(espacos[origem], espacos[t])
                atual[t], atual[origem] = atual[origem], atual[t]
                usado[t], usado[origem] = true, true
                movidos = movidos + 1
            end
        end
    end
    return movidos, travados
end

function A.Executar()
    if not A.ativo then return end
    if InCombatLockdown() then return A.Parar("parei: você entrou em combate.") end
    if UnitIsDeadOrGhost and UnitIsDeadOrGhost("player") then return A.Parar("parei: personagem morto.") end

    A.passos = A.passos + 1
    if A.passos > MAX_PASSOS then return A.Parar("parei: não consegui terminar (tente de novo).") end

    local espacos = A.LerEspacos()
    local assinatura = {}
    for i, e in ipairs(espacos) do assinatura[i] = e.chave or "-" end
    assinatura = table.concat(assinatura, "|")
    if assinatura == A.ultimaAssinatura then
        A.parado = A.parado + 1
        if A.parado >= 30 then return A.Parar("parei: alguns itens não quiseram mudar de lugar.") end
    else
        A.parado, A.ultimaAssinatura = 0, assinatura
    end

    local movidos, travados = A.Passo(espacos)
    A.trocas = A.trocas + movidos
    if movidos == 0 and not travados then
        return A.Parar(A.trocas > 0 and "bolsa arrumada!" or "a bolsa já estava arrumada.")
    end
    C_Timer.After(INTERVALO, function() BO.Seguro("Arrumar", A.Executar) end)
end

function A.Iniciar()
    if A.ativo then return A.Parar("arrumação cancelada.") end
    if InCombatLockdown() then
        BO.Msg("não dá para arrumar em combate.")
        return
    end
    if BO.db.arrumarBlizzard and C_Container.SortBags then
        C_Container.SortBags()
        return
    end
    A.ativo, A.juntando, A.passos, A.trocas, A.falhas = true, true, 0, 0, {}
    A.parado, A.ultimaAssinatura = 0, nil
    if BO.Janela.AoMudarArrumacao then BO.Janela.AoMudarArrumacao(true) end
    BO.Seguro("Arrumar", A.Executar)
end

function A.Parar(msg)
    A.ativo = false
    if msg then BO.Msg(msg) end
    if BO.Janela.AoMudarArrumacao then BO.Janela.AoMudarArrumacao(false) end
end
