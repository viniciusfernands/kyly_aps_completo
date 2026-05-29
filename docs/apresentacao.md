# Roteiro da Apresentação — Kyly Picking

**APS — Fundamentos de Sistemas de Informação · UNIFEBE**
**Cliente fictício na encenação:** Grupo Kyly
**Equipe:** estudantes da UNIFEBE, sob supervisão técnica de um profissional da Glatzon (parceira do Grupo Kyly desde 2024)
**Duração total:** 4 min de pitch + 12 min de demo

> Tela de fundo durante toda a apresentação: **dashboard** aberto no projetor em `kyly-picking-backend.vercel.app`. Não há bloco dedicado a ele — reflete em tempo real as bipagens da demo.

---

## PARTE 1 — PITCH (4 min)

> **Quem fala:** o vendedor da equipe.
> **Tom:** equipe de estudantes da UNIFEBE, sob supervisão técnica de um profissional da Glatzon (parceira do Grupo Kyly desde 2024), apresentando uma proposta para a Kyly. A banca está no papel de "cliente".

### Bloco 1 · Abertura e contexto (30 s)

> *"Bom dia, Kyly. Somos uma equipe de estudantes de Fundamentos de Sistemas de Informação da UNIFEBE, trabalhando sob supervisão técnica de um profissional da Glatzon — empresa que já é parceira de vocês desde 2024. Pegamos uma dor real, contada por quem está dentro da operação de vocês, e construímos uma proposta concreta para resolvê-la: a **modernização do picking**, a operação que decide se as 18 milhões de peças que vocês produzem por ano chegam ao cliente com precisão ou com retrabalho."*

### Bloco 2 · O problema do coletor legado (45 s)

- Hardware antigo, mensagens limitadas, sem rastreabilidade por sessão
- Operador depende de papeleta física + memória + boa-fé
- Erros de SKU só são identificados na conferência final ou pelo cliente
- Sem visibilidade gerencial em tempo real do que está acontecendo no galpão

> *"Cada peça errada em uma caixa custa: retrabalho, frete reverso, satisfação do cliente."*

### Bloco 3 · A solução que construímos (1 min)

- App nativo para **Datalogic Memor 11** (o hardware que vocês mesmos definiram como alvo)
- Implementa **fielmente** o POP-EXP-009 e a Especificação do Coletor que recebemos como referência
- **4 cenários de feedback** distintos (verde 1 bipe, verde 2 bipes, vermelho 2 s SKU errada, vermelho 2 s peça sem saldo) — o operador nunca tem dúvida do que aconteceu
- **Offline-first**: o galpão pode ter Wi-Fi instável que a coleta não para
- Backend já **deployado em produção** (Vercel + Supabase), com sincronização real validada — não é mockup
- Dashboard gerencial ao vivo (gesto para o projetor)

### Bloco 4 · Mais do que vocês pediram — o gap multi-caixa (45 s)

> **Esse é o diferencial que mostra leitura crítica dos documentos.**

> *"Lendo o POP de vocês com atenção, identificamos uma lacuna que nenhum dos documentos endereça: a etapa 2 do POP autoriza levar **até 2 caixas no carrinho** — mas o fluxo digital trata sempre **uma caixa por vez**. Quando duas caixas no mesmo carrinho compartilham SKUs, o operador percorre o mesmo corredor duas vezes. Documentamos isso em uma análise dedicada com três soluções de evolução — alerta simples, wave picking simplificado e otimização de rota. Não está no MVP por questão de escopo, mas fica como roadmap claro para a próxima fase."*

### Bloco 5 · Por que essa proposta merece avançar (1 min)

- **Já está funcionando**, não é promessa: MVP em produção, sincronização validada com chamada real ao backend
- **Aderência total à especificação** que recebemos — mensagens literais, feedbacks distintos, todos os fluxos exigidos cobertos
- **Documentação completa** entregue: MER, UML, Dicionário de Dados, Infraestrutura e Manual do Usuário
- **Roadmap visível** (gap multi-caixa documentado) — sabemos o que evoluir depois do MVP

> *Encerramento:* *"A demonstração começa agora."*

---

## PARTE 2 — DEMO (12 min)

> **Caixa principal da demo:** `CX06772401` (5 SKUs).
> **Caixa secundária:** `CX06772402` (3 SKUs) — opcional, para o salvar-como-multi.
> **Caixa pré-parcial:** deixar uma já com status `parcial` no SQLite para o bloco de retomada.

### Bloco 1 · Acesso ao coletor (1 min) — *APS item 1*

- Mostrar o Datalogic Memor 11 ligado
- Bipar **crachá do supervisor** (`SUP001`)
- Bipar **crachá do operador** (`OP001` — Lucas Silva)
- Tela do menu aparece: módulo **1. Montar Pedido** em destaque

### Bloco 2 · Abertura da caixa + primeiro endereço (1 min) — *APS itens 1 e 2*

- Tocar **Montar Pedido**
- Bipar a papeleta **CX06772401**
- Tela de coleta abre mostrando: **endereço C37.09.6B**, ref **2000183**, cor **8532**, tamanho **4**, qtd **2 peças**

> *"Endereço, referência, cor, tamanho e quantidade — exatamente como na especificação."*

### Bloco 3 · Os 4 cenários de bipagem (3 min) — *APS itens 3.1 a 3.4*

| Cenário | Bipar | Resultado esperado | Cobre item |
|---|---|---|---|
| **3.1 válida (qtd parcial)** | `2000183-8532-4-0001` | Verde + 1 bipe simples + tela continua no mesmo endereço | 3.1 |
| **3.2 válida (qtd completa)** | `2000183-8532-4-0002` | Verde + 2 bipes simples + **atualização imediata** para o próximo endereço (C37.09.6B do produto 2) | 3.2 |
| **3.3 SKU errada** | `2000310-1200-10-0001` (peça de outro produto) | Vermelho + bipe contínuo 2 s + **"SKU não pertence à caixa"** | 3.3 |
| **3.4 peça sem saldo** | repetir `2000183-8532-4-0001` (já bipada) | Vermelho + bipe contínuo 2 s + **"peça sem saldo"** | 3.4 |

> Enquanto demonstra: *"Quatro feedbacks distintos, exatamente como a especificação pede. O operador nunca fica em dúvida."*

### Bloco 4 · Ver outros endereços (1,5 min) — *APS item 4.2*

- Avançar até o item do produto **4** (endereço **A01.02.1B**)

> *"Cheguei no endereço e a peça acabou — desabastecimento. Em vez de marcar em falta direto, o sistema **me oferece outros endereços que têm essa SKU em estoque**."*

- Tocar **"Retirar item em falta"**
- Modal **"Outros endereços disponíveis"** abre mostrando `C03.05.3A — 6 peças disponíveis`
- Tocar **"Ir"** → endereço do item atualiza para C03.05.3A
- Bipar a peça normalmente nesse novo endereço

### Bloco 5 · Retirar item em falta + caixa parcial (1,5 min) — *APS itens 4.1 e 5.2*

- Avançar até o último item (produto **7** @ C03.05.3A)
- Tocar **"Retirar item em falta"** → como não há alternativos, abre modal de confirmação
- Confirmar
- Tela final: **"Caixa com picking parcial"** + mensagem *"Coloque a caixa nas prateleiras de Caixas Abertas"*

> *"Mensagem literal da especificação: caixa com picking parcial."*

### Bloco 6 · Reabrir caixa (1,5 min) — *APS item 6.1*

- Voltar ao menu
- Tocar **"Retomar Pedido"** → lista mostra a caixa parcial e qualquer multiSalva
- Tocar na caixa → **RetomadaCaixaScreen** abre com:
  - Resumo de peças coletadas / planejadas
  - Itens **completos** no fim da lista
  - Item **em falta** destacado em amarelo como "próximo"

> *"O sistema lembra exatamente onde a coleta parou e mostra para qualquer operador o que ainda precisa de atenção."*

### Bloco 7 · Salvar como Multi (1 min) — *APS item 5.3*

- Abrir **CX06772402**
- Bipar 1 peça do primeiro item
- Tocar **"Salvar como Multi (outro andar)"** → diálogo de confirmação → confirmar
- Tela: **"Caixa salva como Multi"** com *"A coleta continuará em outro andar"*
- Voltar ao menu → mostrar que a caixa aparece no badge de Retomar Pedido com tag MULTI SALVA roxa

### Bloco 8 · Diferencial — registro de divergência (1 min)

- Abrir uma caixa nova
- Em qualquer item, tocar **"Peça com defeito → cestinho"**
- Selecionar motivo (ex.: **Peça amassada**)
- Confirmar → registro salvo, vai para sync

> *"O POP fala em cestinho físico. Nós digitalizamos esse rastro: agora o gerencial sabe qual operador encontrou qual defeito, quando, e em qual peça."*

### Bloco 9 · Fechamento + dashboard ao vivo (1 min)

- Apontar para o dashboard (que esteve de fundo a apresentação inteira)

> *"Cada bipagem que vocês acabaram de ver no celular já está aqui — em tempo real. Coletas, divergências, caixas finalizadas. O gerencial não espera mais o fim do turno para saber o que aconteceu."*

> *"Datalogic Memor 11 + a solução que entregamos = picking auditável, ininterrupto e com roadmap claro para os próximos gaps. Estamos prontos para escalar essa proposta com vocês."*

---

## Onde encaixar a menção ao gap durante a demo (opcional)

Se preferir reforçar o gap também dentro da demo (além do pitch), encaixar entre o Bloco 5 (caixa parcial) e o Bloco 6 (retomar pedido) com uma frase só:

> *"Antes de mostrar a retomada — vale lembrar: durante o desenvolvimento identificamos uma lacuna no POP envolvendo coleta com duas caixas simultâneas no mesmo carrinho. Documentamos em uma análise dedicada e propusemos três soluções. Está no nosso roadmap para a versão seguinte."*

---

## Checklist de preparação

- [ ] APK na versão atualizada instalado no Datalogic Memor 11
- [ ] Banco SQLite no estado correto (migration v5 aplicada — estoque alternativo presente)
- [ ] Caixa `CX06772401` em status `aguardando` para a demo principal
- [ ] Uma caixa pré-marcada como `parcial` no SQLite para o bloco 6 (ou aceitar que será gerada no fluxo)
- [ ] `CX06772402` em status `aguardando` para o bloco Multi
- [ ] Projetor com aba aberta em `kyly-picking-backend.vercel.app` (dashboard)
- [ ] Wi-Fi do celular **ligado** para o dashboard atualizar em tempo real durante a demo
- [ ] Crachás físicos impressos: SUP001 e OP001
- [ ] Análise de gap (`docs/gaps/analise-multi-caixa.html`) impressa ou no AVA, caso a banca peça para ver
- [ ] Papeletas físicas das caixas usadas na demo (CX06772401 e CX06772402)
- [ ] Peças físicas (etiquetas/códigos) para os cenários 3.1, 3.2, 3.3 e 3.4

---

## Cobertura dos requisitos da Especificação do Coletor

| Item APS | O que pede | Bloco da demo |
|---|---|---|
| 1 | Bipar supervisor + operador | Bloco 1 |
| Picking 1 | Abrir caixa via papeleta | Bloco 2 |
| Picking 2 | Mostrar 1º endereço da caixa | Bloco 2 |
| Picking 3.1 | Verde + 1 bipe (qtd não completa) | Bloco 3 |
| Picking 3.2 | Verde + 2 bipes + atualizar endereço | Bloco 3 |
| Picking 3.3 | Vermelho 2 s + "SKU não pertence à caixa" | Bloco 3 |
| Picking 3.4 | Vermelho 2 s + "peça sem saldo" | Bloco 3 |
| Picking 4.1 | Pular coleta de SKU desabastecida | Bloco 5 |
| Picking 4.2 | Ver localizações alternativas da SKU | Bloco 4 |
| Picking 5.1 | "caixa finalizada" ao concluir | (cobrir se sobrar tempo, fluxo completo) |
| Picking 5.2 | "caixa com picking parcial" | Bloco 5 |
| Picking 5.3 | Comando SALVAR (multi-andar) | Bloco 7 |
| Picking 6.1 | Reabrir caixa via papeleta | Bloco 6 |
