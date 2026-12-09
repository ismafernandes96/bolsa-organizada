-- Bolsa Organizada: troca as bolsas da Blizzard pela nossa (mesmo jeito do Bagnon, sem mexer em nada protegido)
local ADDON, BO = ...
local J = BO.Janela

local escondido = CreateFrame("Frame")
escondido:Hide()
local paiOriginal = ContainerFrameContainer or UIParent

local function Veio(pilha, ...)
    for i = 1, select("#", ...) do
        if pilha:find(select(i, ...), 1, true) then return true end
    end
    return false
end

local function Instalar()
    -- Esconde as janelas de bolsa da Blizzard (as do banco continuam normais).
    for i = 1, NUM_CONTAINER_FRAMES or 13 do
        local cf = _G["ContainerFrame" .. i]
        if cf then
            hooksecurefunc(cf, "SetID", function(quadro, bag)
                if BO.EhBolsaDoInventario(bag) then
                    quadro:SetParent(escondido)
                elseif quadro:GetParent() == escondido then
                    quadro:SetParent(paiOriginal)
                end
            end)
        end
    end
    if ContainerFrameCombinedBags then
        ContainerFrameCombinedBags:SetParent(escondido)
    end

    -- Tecla B, botão da mochila e bolsas da barra.
    hooksecurefunc("ToggleAllBags", function()
        if not Veio(debugstack(), "Manager") then
            BO.Seguro("ToggleAllBags", J.Alternar)
        end
    end)
    hooksecurefunc("ToggleBackpack", function()
        if not Veio(debugstack(), "ToggleAllBags", "Manager") then
            BO.Seguro("ToggleBackpack", J.Alternar)
        end
    end)
    if ToggleBag then
        hooksecurefunc("ToggleBag", function(bag)
            if BO.EhBolsaDoInventario(bag) and not Veio(debugstack(), "OpenBackpack", "ToggleBackpack", "ToggleAllBags", "Manager") then
                BO.Seguro("ToggleBag", J.Alternar)
            end
        end)
    end
end

-- Abrir e fechar sozinha no vendedor, correio, banco, troca e leilão.
local tipos = {}
do
    local T = Enum and Enum.PlayerInteractionType or {}
    for _, nome in ipairs({ "Merchant", "MailInfo", "Banker", "TradePartner", "Auctioneer", "GuildBanker" }) do
        if T[nome] then tipos[T[nome]] = true end
    end
end

BO.Registrar("PLAYER_INTERACTION_MANAGER_FRAME_SHOW", function(tipo)
    if tipos[tipo] and BO.db and BO.db.abrirSozinha then
        J.abertaSozinha = not J.Aberta()
        J.Mostrar()
    end
end)
BO.Registrar("PLAYER_INTERACTION_MANAGER_FRAME_HIDE", function(tipo)
    if tipos[tipo] and BO.db and BO.db.abrirSozinha and J.abertaSozinha then
        J.abertaSozinha = false
        J.Esconder()
    end
end)

-- Shift + clique num monte abre a janelinha de dividir do jogo (StackSplitFrame). Ela fica na camada "HIGH" e a nossa bolsa
-- na "DIALOG", então abria ESCONDIDA atrás da bolsa. Quando ela abre com a nossa bolsa na tela, sobe para a frente.
local function DivisaoNaFrente(quadro)
    if J.Aberta() then
        quadro:SetFrameStrata("FULLSCREEN_DIALOG")
        quadro:Raise()
    end
end

BO.Registrar("PLAYER_LOGIN", function()
    BO.Seguro("Instalar", Instalar)
    if StackSplitFrame then
        StackSplitFrame:HookScript("OnShow", function(self) BO.Seguro("Dividir", DivisaoNaFrente, self) end)
    end
end)
