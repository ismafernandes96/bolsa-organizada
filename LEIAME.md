# Bolsa Organizada 1.7.0

Bolsa no visual do Bagnon, com as categorias do BetterBags e um botão Arrumar que organiza por categoria.

## Como usar
- **B** (ou clique na mochila) abre e fecha. `/bolsa` também.
- **Arrumar**: junta as pilhas e coloca tudo na ordem: No set, Equipamento, Consumíveis, Reagentes, Missão, Outros, Lixo. Clique de novo para parar. Não funciona em combate.
- **Ver: Grade / Ver: Seções**: grade igual ao Bagnon, ou seções separadas com título igual ao BetterBags.
- **Botões coloridos** (Tudo, Novos, No set...): clique para destacar só aquela categoria. Clique de novo para voltar.
- **Faixa colorida** em cima de cada item = categoria dele (mesma cor do botão).
- **Busca**: nome do item ou da categoria (ex.: "lixo").
- **Bolsas**: botão ao lado do "Ver". Mostra as bolsas equipadas (com espaços livres/total). Arraste uma bolsa para fora para tirar, arraste ou clique com uma bolsa na mão para equipar/trocar, clique numa bolsa para destacar só os espaços dela.
- **Setinha verde**: aparece no canto de cima do equipamento que é melhor do que o que você está vestindo (e que você já pode vestir). Usa o mesmo cálculo do OneForAll: atributos x pesos da sua especialização e do seu nível (Geared Forever), comparado com a peça vestida no mesmo espaço (anéis e berloques: o mais fraco; arma de duas mãos: as duas mãos). Opções > Comparar equipamento como: automático pelos talentos ou escolher a especialização. `/bolsa spec` mostra qual está sendo usada.
- **Dividir um monte**: Shift + clique no item abre a janelinha de divisão do jogo (setas ou digite o número, depois Okay). Com o chat aberto, Shift + clique põe o link no chat, como no jogo.
- **Vender lixo**: aparece no rodapé quando o vendedor está aberto.
- **Opções** (ou clique direito na janela): itens por linha, tamanho, vista, arrumar de trás para frente, arrumação do jogo.
- Abre sempre em cima da bolsa (a do Bagnon, se estiver ligado, ou o canto da bolsa do jogo), opaca e por cima de tudo. Se arrastar, a posição fica fixa; `/bolsa posicao` ou Opções > Abrir sempre em cima da bolsa volta ao automático.
- **Opções > Tema**: Clássico (Bagnon), Casa de Leilões, Aliança, Noite Azul, Forja, Floresta, Arcano, Pergaminho, Gelo.
- **Opções > Tamanho e itens por linha...**: painel com barras deslizantes (arraste, use a rodinha do mouse ou os botões - e +). Tamanho de 60% a 200%, de 6 a 24 itens por linha.

## Categorias
- **Sets**: cada set do Gerenciador de Equipamentos tem o seu botão e a sua seção; sigla do set no canto do item.
- **Equipamento**: armas e armaduras fora de set. Equipamento "BoE" ainda não vinculado mostra **BoE** no canto (dá para vender no leilão).
- **Consumíveis**: comida, bebida, poções, elixires, pergaminhos, bandagens, munição e reagentes de feitiço (Symbol of Kings, Ankh, Soul Shard...).
- **Usáveis**: Pedra de Regresso, saco de dormir, montarias e mascotes ainda não aprendidos, caixas, baús, bolsinhas e peixes inchados para abrir.
- **Profissão**: materiais, receitas, gemas, ferramentas (picareta, martelo de ferreiro, faca de esfolar, varetas rúnicas, varas de pesca) e tudo que alguma receita do Forever usa, mesmo quando o jogo diz outra coisa (ex.: Blue Power Crystal para Ferraria, escamas de dragão para Couraria, peixe cru para Culinária).
- **Missão**: só o que uma missão **do teu diário** pede agora, ou um item que inicia uma missão que tu ainda não fez (com "!").
- **Missão futura**: item de missão guardado para uma missão que ainda não está no diário e não foi feita (ex.: peças de attunement).
- **Fichas e entregas**: itens que só servem para entregar em missões repetíveis (reputação, buffs, trocas): Dark Iron Residue, Darkmoon (Evil Bat Eye, Soft Bushy Tail...), moedas de Zul'Gurub, Insignia of the Crusade, peças de tier da Naxxramas, Tarnished Undermine Real, caixas de Favor (Waylaid Crate).
- **Chaves**.
- **Outros**: o resto.
- **Sobras de missão**: itens de missão cujas missões tu já entregou. Dá para jogar fora.
- **Lixo**: itens cinza que valem dinheiro.

Os dados de qual missão pede cada item vêm do QuestieDB do Forever (4.035 itens, 411 que iniciam missão), embutidos no addon: funciona mesmo sem o Questie.

## Créditos e licença
- Licença GPL-3.0 (veja LICENSE.md).
- Dados de missões e de itens gerados do **QuestieDB** (Questie, GPL-3.0).
- Materiais das 2.003 receitas do Forever, ferramentas, Reais e caixas de Favor: dados do **OneForAll** (GPL-3.0).
- Pesos de atributos do **Geared Forever** 1.3.1 (fistedwaffles05, GPL-3.0), como o **OneForAll** (GPL-3.0) os publica; o método de comparação é o do Gear Value do OneForAll, reescrito.
- Ideias de visual e de arrumação do **Bagnon** (Jaliborc e Tuller) e de categorias do **BetterBags** (Cidan); nenhum código deles foi copiado.

## Comandos
`/bolsa`, `/bolsa arrumar`, `/bolsa posicao`, `/bolsa erros`, `/bolsa limpar`

## Novidades da 1.1.0
- Um botão e uma seção para cada set do Gerenciador de Equipamentos, na mesma ordem dele.
- Sigla do set no canto do item (Hea, Ret...).
- O Arrumar deixa as peças de cada set juntas.
- A busca também acha pelo nome do set.

## Novidades da 1.2.0
- Abre sempre em cima da bolsa (Bagnon ou do jogo) e cobre ela: fundo opaco, camada acima.
- Temas (os mesmos do Guia de Itens + Clássico).
- Tamanho de 80% a 150%; itens, botões e letras maiores.
- Grade/Seções saiu do menu de Opções (fica só o botão).

## Novidades da 1.3.0
- A janela nunca fica menor que a do Bagnon: cobre ela inteira, com uma sobra de 6 pontos em cada lado.
- Itens um pouco maiores.
- Tamanho e itens por linha com barras deslizantes (painel Ajustes), em vez de listas.

## Novidades da 1.3.1
- Fechar a bolsa (X, ESC ou B) fecha também a bolsa do Bagnon e a do jogo.

## Novidades da 1.4.0
- Categorias revistas item por item com o banco de missões do Forever: Missão agora é só o que o diário pede; novas categorias Missão futura, Sobras de missão, Usáveis e Chaves; Reagentes virou Profissão.
- A moldura dourada de missão só aparece em item de missão ativa.

## Novidades da 1.5.0
- Botão **Bolsas**: faixa com as bolsas equipadas para trocar ou equipar bolsas e ver os espaços de cada uma.

## Novidades da 1.6.0
- Setinha verde em equipamento melhor que o vestido, com o mesmo cálculo do OneForAll (conferido lado a lado em 3.300 itens de teste: nenhum resultado diferente).
- Opção para escolher a especialização da comparação e comando `/bolsa spec`.

## Novidades da 1.6.1
- Shift + clique para dividir monte: a janelinha de divisão abria escondida atrás da bolsa; agora aparece na frente.

## Novidades da 1.7.0
- Pente fino em todos os 23.978 itens do Forever (QuestieDB + receitas do OneForAll): ferramentas e varas de pesca vão para Profissão (não Equipamento), peixe cru e materiais que o jogo chama de "Diversos" ou "Missão" mas que alguma receita usa vão para Profissão, reagentes de feitiço vão para Consumíveis, montarias e mascotes para Usáveis.
- Categoria nova **Fichas e entregas**.
- Marca **BoE** em equipamento ainda não vinculado.
