# Implementação Lógica — Matchmaking Competitivo

**[P4-ETAPA-07]**

Reimplementação do problema de **matchmaking competitivo** em **SWI-Prolog**, modelando o domínio de forma declarativa por meio de **fatos**, **regras**, **relações**, **variáveis lógicas** e **consultas**, com participação direta do motor de inferência do Prolog (**unificação**, **recursão**, **busca**, **backtracking**, **corte** e **negação por falha**).

---

## 1. Mudança de modelo de programação

Em vez de descrever *“quais passos o computador deve executar”* (laços, contadores mutáveis, matrizes temporárias e desvios explícitos), esta solução foi estruturada em torno da pergunta:

> **“Quais relações precisam ser verdadeiras para que uma consulta seja satisfeita?”**

Alguns contrastes concretos dessa modelagem declarativa:

| Aspecto do problema | Visão imperativa | Modelagem lógica em `/logico/` |
| --- | --- | --- |
| Posições aceitas (R3) | Laço verificando se posição está em array | Relação bidirecional `aceita_posicao(Jogador, Pos)`: dado o jogador encontra posições; dada a posição encontra jogadores; com ambos livres enumera pares via *backtracking* |
| Equipe válida (R1, R2, R4) | Geração explícita de combinações e permutações | Definição recursiva `equipe_valida([Pos\|RestoPos], Disp, [alocacao(J, Pos)\|RestoEq], Rest)`: o motor SLD busca atribuições via `select/3` + `aceita_posicao/2` |
| Integridade de grupos (R5) | Mapas de contagem e flags booleanas | Negação por falha em lógica de 1ª ordem: `grupos_respeitados(A, B) :- \+ (member(alocacao(JA,_), A), member(alocacao(JB,_), B), mesmo_grupo(JA, JB)).` |
| Validade da entrada | Encadeamento de `if/else` retornando erros | `entrada_valida(Fila) :- \+ entrada_invalida(Fila, _, _).` (validez definida como ausência provável de violação) |
| Diagnóstico sem partida | Variáveis de controle rastreando causa da falha | Hierarquia declarativa por negação por falha em `motivo_sem_partida/2`: `\+ composicao_posicoes`, `\+ composicao_com_grupos`, `\+ formacao_valida` |
| Otimalidade | Variável global `melhor` mutada em loop | Relação de maximalidade `formacao_sem_dominante(Fila, A, B)` (`\+` existir formação estritamente melhor) e seleção recursiva da menor chave canônica em `formacao_otima/4` |

---

## 2. Organização dos arquivos em `/logico/`

- [`dominio.pl`](dominio.pl): fatos do universo fechado de posições (`posicao_valida/1`), parâmetros do contrato (`parametro/2`) e relações básicas sobre jogadores, posições e grupos (`aceita_posicao/2`, `usa_alternativa/2`, `tem_grupo/2`, `mesmo_grupo/2`).
- [`validacao.pl`](validacao.pl): regras declarativas de validação da fila (`entrada_invalida/3` e `entrada_valida/1`) cobrindo os 8 códigos de erro da Seção 7.1 do contrato (`testes/casos.md`).
- [`matchmaking.pl`](matchmaking.pl): definição declarativa de R1–R6 (`equipe_valida/4`, `composicao_posicoes/3`, `grupos_respeitados/2`, `composicao_com_grupos/3`, `dentro_limite_habilidade/2`, `formacao_valida/3`), cálculo recursivo de métricas e qualidade `Q` (`metricas_formacao/3`), ordem total de desempate (`chave_ordenacao/4`), seleção ótima (`formacao_otima/4`, `formacao_sem_dominante/3`), diagnóstico por negação por falha (`motivo_sem_partida/2`) e relação de topo (`resolver_fila/2`).
- [`cenarios.pl`](cenarios.pl): base de conhecimento carregada dinamicamente a partir de [`../testes/*.txt`](../testes/) na inicialização (`assertz/1` de fatos `jogador_cenario/9`, mantendo `testes/*.txt` como fonte única de verdade, mais o cenário sintético extra `l05` para demonstrar `GRUPO_INCOMPATIVEL`), acompanhada de predicados relacionais de consulta de alto nível.
- [`entrada.pl`](entrada.pl): leitura de filas no formato textual do contrato (`testes/*.txt`), listagem ordenada de casos e formatação canônica tanto da saída individual quanto do `-relatorio` consolidado.
- [`main.pl`](main.pl): ponto de entrada CLI (`..\testes\n01.txt`, `-relatorio ..\testes`) e modo interativo (`reexport/1` de todos os módulos para consultas diretas no REPL sem prefixo de módulo).
- [`testes.pl`](testes.pl): suíte automatizada com **28 verificações** (todos os 18 casos de `testes/*.txt` + validações extras e propriedades lógicas).
- [`consultas.pl`](consultas.pl): script executável que reproduz as **12 consultas relevantes** documentadas abaixo.
- [`rodar.bat`](rodar.bat) e [`rodar.sh`](rodar.sh): scripts facilitadores para Windows e Linux (mesma convenção de CLI das etapas anteriores + menu interativo, testes, consultas e REPL).

---

## 3. Conceitos de Programação Lógica aplicados

1. **Fatos**: `posicao_valida/1`, `ordem_posicoes/1`, `parametro/2`, `sem_grupo/1`, `cenario_disponivel/2` e `jogador_cenario/9`.
2. **Regras e relações**: todas as regras do domínio (R1–R6, métricas, validação e diagnóstico) expressas como cláusulas de Horn.
3. **Variáveis lógicas e unificação**: extração de atributos do termo composto `jogador/8`, emparelhamento de jogadores no mesmo grupo (`mesmo_grupo/2`), detecção de identificadores duplicados (`append(_, [J1|Resto], Fila), jogador_id(J1, Id), member(J2, Resto), jogador_id(J2, Id)`) e consultas em múltiplos modos em `pode_jogar/3`.
4. **Recursão**: construção estrutural de equipes sobre a lista de posições (`equipe_valida/4`, `equipe_valida_sem_grupos/5`), somas e contagens (`soma_habilidades/2`, `contar_fora_preferencia/2`, `contar_membros_grupo/3`), mínimos/máximos (`min_max_lista/3`), seleção do ótimo (`melhor_candidato/3`) e preservação da fila restante (`fila_restante/4`).
5. **Busca e backtracking**: o motor SLD do Prolog explora automaticamente atribuições de jogadores às posições via `select/3` + `aceita_posicao/2` em `composicao_posicoes/3` e `formacao_valida/3`, retrocedendo sempre que uma posição, grupo (R5) ou tolerância de habilidade (R6) não é satisfeita.
6. **Corte (`!`)**: utilizado de forma controlada e segura quanto ao modo (com unificação do argumento de saída após o corte) em `entrada_invalida/3`, `motivo_sem_partida/2`, `resolver_fila/2` e `grupos_da_equipe/2`, evitando backtracking espúrio após confirmação determinística de um caso.
7. **Negação por falha (`\+`)**: utilizada em `tem_grupo/2`, `entrada_valida/1`, `POSICAO_DESCONHECIDA` (`\+ posicao_valida(Pos)`), `grupos_respeitados/2`, `equipe_valida_sem_grupos/5` (`\+ grupo_proibido`), `motivo_sem_partida/2` e na definição declarativa de otimalidade `formacao_sem_dominante/3`.

---

## 4. Como executar

Requisito: **SWI-Prolog** (`swipl`).

### Forma rápida (scripts para Windows e Linux, rodando de dentro de `logico/`)

**Windows (PowerShell ou CMD):**

```powershell
.\rodar.bat ..\testes\n01.txt      # executa um arquivo de teste (mesmo padrão de Go/Java/Haskell)
.\rodar.bat -relatorio ..\testes   # relatório consolidado dos 18 casos
.\rodar.bat testes                 # roda as 28 verificações automatizadas
.\rodar.bat consultas              # executa as 12 consultas documentadas
.\rodar.bat repl                   # abre o REPL do Prolog com dicas de consulta
.\rodar.bat                        # abre o menu interativo
```

**Linux / macOS / WSL:**

```bash
chmod +x rodar.sh                  # apenas na primeira vez
./rodar.sh ../testes/n01.txt       # executa um arquivo de teste
./rodar.sh -relatorio ../testes    # relatório consolidado dos 18 casos
./rodar.sh testes                  # roda as 28 verificações automatizadas
./rodar.sh consultas               # executa as 12 consultas documentadas
./rodar.sh repl                    # abre o REPL do Prolog com dicas de consulta
./rodar.sh                         # abre o menu interativo
```

Entrada inválida termina com código `1`. Partida formada ou nenhuma partida termina com código `0`.

### Comandos diretos com `swipl`

### Rodar a suíte de testes do contrato (28/28 verificações)

```bash
swipl -q -s logico/testes.pl -g "executar_testes, halt."
```

### Rodar o script com as 12 consultas documentadas

```bash
swipl -q -s logico/consultas.pl -g "executar_consultas, halt."
```

### Executar um cenário específico ou todos os cenários

```bash
swipl -q -s logico/main.pl -g "executar_cenario(n01), halt."
swipl -q -s logico/main.pl -g "executar_todos_cenarios, halt."
```

### Executar a partir de um arquivo de fila no formato textual

```bash
swipl -q -s logico/main.pl -g "executar_arquivo('caminho/para/fila.txt'), halt."
```

### Modo interativo (REPL do Prolog)

```bash
swipl -s logico/main.pl
```

No prompt `?-`, qualquer uma das consultas da Seção 5 pode ser executada diretamente.

---

## 5. Consultas relevantes à base de conhecimento (12 consultas)

Todas as 12 consultas abaixo foram executadas e verificadas diretamente no SWI-Prolog por meio de [`consultas.pl`](consultas.pl).

### Consulta 01 — Quem pode jogar como `Top` no cenário `n03`?

- **Consulta realizada:**
  ```prolog
  ?- findall(Id, pode_jogar(n03, Id, 'Top'), Tops).
  ```
- **Resultado esperado:**
  ```prolog
  Tops = [p02, p08].
  ```
- **Breve explicação:** Usa **unificação** com a constante `'Top'` no terceiro argumento de `pode_jogar/3` e **backtracking** sobre os fatos `jogador_cenario/9` de `n03`. Identifica tanto quem prefere `Top` (`p08`) quanto quem aceita `Top` como alternativa (`p02`), explicando por que `p02` precisa ser deslocado para `Top`.

---

### Consulta 02 — Quais posições `p01` aceita em `n07` e quais delas são alternativas?

- **Consulta realizada:**
  ```prolog
  ?- findall(P, pode_jogar(n07, p01, P), Aceitas),
     findall(A, jogaria_alternativa(n07, p01, A), Alts).
  ```
- **Resultado esperado:**
  ```prolog
  Aceitas = ['Top', 'Jungle', 'Mid'],
  Alts = ['Jungle', 'Mid'].
  ```
- **Breve explicação:** Demonstra o uso **bidirecional** da relação `aceita_posicao/2`: agora o jogador é fixado (`p01`) e a variável lógica livre `P` recupera todas as posições aceitas sem duplicatas, enquanto `jogaria_alternativa/3` filtra aquelas distintas da preferida (`'Top'`).

---

### Consulta 03 — Quais pares de jogadores formam grupos nos cenários válidos?

- **Consulta realizada:**
  ```prolog
  ?- findall(C-G-(J1,J2),
       ( cenario_disponivel(C, _),
         fila_cenario(C, F),
         entrada_valida(F),
         parceiros_de_grupo(C, J1, J2, G)
       ), Pares).
  ```
- **Resultado esperado:**
  ```prolog
  Pares = [n05-'G1'-(p01, p02), n10-'G2'-(p01, p02), l05-'G3'-(p01, p02)].
  ```
- **Breve explicação:** Combina **negação por falha** (`entrada_valida/1`, excluindo `i04` cujo grupo `G9` tem 6 jogadores, e `\+ sem_grupo(G)`) com **unificação** da variável lógica `G` entre dois fatos distintos `jogador_cenario/9` do mesmo cenário.

---

### Consulta 04 — Quais jogadores estão aguardando há mais de 60 segundos em `n04`?

- **Consulta realizada:**
  ```prolog
  ?- findall(Id-Esp, jogadores_esperando_acima(n04, 60, Id, Esp), LongaEspera).
  ```
- **Resultado esperado:**
  ```prolog
  LongaEspera = [p01-400].
  ```
- **Breve explicação:** Consulta relacional sobre os fatos do cenário `n04`, identificando o único jogador cuja espera elevada (`400s`) é responsável por relaxar a restrição R6 de tolerância de habilidade.

---

### Consulta 05 — Quais cenários da base de conhecimento possuem entrada inválida e qual o código de cada erro?

- **Consulta realizada:**
  ```prolog
  ?- findall(C-Cod, cenario_com_erro(C, Cod, _), Erros).
  ```
- **Resultado esperado:**
  ```prolog
  Erros = [i01-'ID_DUPLICADO', i02-'HABILIDADE_INVALIDA',
           i03-'POSICAO_DESCONHECIDA', i04-'GRUPO_MAIOR_QUE_EQUIPE'].
  ```
- **Breve explicação:** Aciona o motor de validação declarativa (`entrada_invalida/3`) sobre todos os cenários da base de conhecimento via **backtracking**, utilizando unificação (`ID_DUPLICADO`), negação por falha (`POSICAO_DESCONHECIDA`), contagem recursiva (`GRUPO_MAIOR_QUE_EQUIPE`) e **corte** para reportar exatamente um código por cenário inválido.

---

### Consulta 06 — Quais cenários válidos não admitem nenhuma partida e por qual motivo?

- **Consulta realizada:**
  ```prolog
  ?- findall(C-Motivo, cenario_sem_partida(C, Motivo), Impossiveis).
  ```
- **Resultado esperado:**
  ```prolog
  Impossiveis = [l01-'JOGADORES_INSUFICIENTES',
                 l02-'COMPOSICAO_IMPOSSIVEL',
                 l03-'DIFERENCA_HABILIDADE',
                 l05-'GRUPO_INCOMPATIVEL'].
  ```
- **Breve explicação:** Demonstra a hierarquia de diagnóstico via **negação por falha (`\+`)** e **corte (`!`)** em `motivo_sem_partida/2`: diferencia falta de jogadores (`l01`), impossibilidade de posições (`l02`), incompatibilidade causada por grupo (`l05`, dois `Top` exclusivos no mesmo grupo `G3`) e violação exclusiva da tolerância de habilidade (`l03`).

---

### Consulta 07 — Quantas formações válidas existem em `n01` e quantas atingem diferença de habilidade zero?

- **Consulta realizada:**
  ```prolog
  ?- findall(1, formacao_valida_cenario(n01, _, _), Todas),
     length(Todas, TotalValidas),
     findall(1, ( formacao_valida_cenario(n01, A, B),
                  metricas_formacao(A, B, metricas(0,_,_,_,_,_,_,_,_,_))
                ), Equil),
     length(Equil, TotalDiferencaZero).
  ```
- **Resultado esperado:**
  ```prolog
  TotalValidas = 16,
  TotalDiferencaZero = 2.
  ```
- **Breve explicação:** Explora o espaço de busca de `n01` por **recursão e backtracking** com quebra de simetria canônica (`rotulacao_canonica/2`). Confirma a análise do contrato: entre 16 formações válidas, exatamente 2 alcançam diferença zero (desempatadas lexicograficamente pela tupla canônica).

---

### Consulta 08 — Qual o impacto da restrição R5 (grupos) no espaço de soluções de `n05`?

- **Consulta realizada:**
  ```prolog
  ?- fila_cenario(n05, F),
     findall(1, composicao_posicoes(F, _, _), L1), length(L1, SemGrupo),
     findall(1, formacao_valida(F, _, _), L2),     length(L2, ComGrupo).
  ```
- **Resultado esperado:**
  ```prolog
  SemGrupo = 16,
  ComGrupo = 8.
  ```
- **Breve explicação:** Compara diretamente a relação `composicao_posicoes/3` (R1–R4) com `formacao_valida/3` (R1–R6). Em `n05`, a exigência de manter `p01` e `p02` (`G1`) na mesma equipe corta exatamente metade do espaço de composições (de 16 para 8), eliminando as formações que os separavam.

---

### Consulta 09 — Como o tempo de espera altera o limite de diferença de habilidade (R6) entre `n04` e `l03`?

- **Consulta realizada:**
  ```prolog
  ?- fila_cenario(n04, F4), composicao_com_grupos(F4, A4, B4),
     limite_diferenca_habilidade(A4, B4, E4, Lim4), !,
     fila_cenario(l03, F3), composicao_com_grupos(F3, A3, B3),
     limite_diferenca_habilidade(A3, B3, E3, Lim3), !.
  ```
- **Resultado esperado:**
  ```prolog
  E4 = 400, Lim4 = 300,
  E3 = 10,  Lim3 = 202.
  ```
- **Breve explicação:** Usa o **corte (`!`)** para obter uma testemunha de composição em cada cenário e compara a relação `limite_diferenca_habilidade/4`. Ambos têm diferença real `260`: em `n04` ela é aceita (`260 =< 300`), enquanto em `l03` é rejeitada (`260 > 202`).

---

### Consulta 10 — Qual é a formação ótima de `n08` segundo a definição lógica pura de não-dominância (`formacao_sem_dominante/3`)?

- **Consulta realizada:**
  ```prolog
  ?- fila_cenario(n08, F),
     formacao_sem_dominante(F, A, B),
     equipe_pares(A, PA), equipe_pares(B, PB),
     metricas_formacao(A, B, M).
  ```
- **Resultado esperado:**
  ```prolog
  PA = [par(p08,'Top'), par(p03,'Jungle'), par(p05,'Mid'), par(p04,'ADC'), par(p01,'Support')],
  PB = [par(p02,'Top'), par(p07,'Jungle'), par(p06,'Mid'), par(p09,'ADC'), par(p10,'Support')],
  M  = metricas(0, 0, 2, 0, 9800, 25, 25, 25.0, 250, 0).
  ```
- **Breve explicação:** Aplica a definição de otimalidade em lógica de 1ª ordem com **negação por falha** (`\+` existir formação válida estritamente melhor). O motor de inferência deduz automaticamente que os dois jogadores deslocados (`p01` em `Support` e `p02` em `Top`) devem ficar em equipes opostas (`desequilibrio_alt = 0`, `Q = 9800`).

---

### Consulta 11 — Quais jogadores permanecem na fila restante nos cenários com mais de 10 jogadores (`n06` e `n09`)?

- **Consulta realizada:**
  ```prolog
  ?- diagnostico_cenario(n06, partida_formada(_, _, metricas(_,_,_,_,Q6,_,_,_,_,Lat6), Rest6)),
     diagnostico_cenario(n09, partida_formada(_, _, metricas(_,_,_,_,Q9,_,_,_,_,Lat9), Rest9)).
  ```
- **Resultado esperado:**
  ```prolog
  Q6 = 9994, Lat6 = 6, Rest6 = [p02, p03],
  Q9 = 10000, Lat9 = 0, Rest9 = [p03].
  ```
- **Breve explicação:** Em `n09` (11 jogadores), a busca exclui `p03` (latência 200 ms) para zerar `amplitude_latencia` (`Q = 10000`). Em `n06` (12 jogadores), a busca exaustiva descobre o ótimo global `Q = 9994` deixando `[p02, p03]` na fila (ver nota técnica na Seção 6).

---

### Consulta 12 — Quais cenários da base de conhecimento formam partida com qualidade `>= 9800` e zero jogadores fora da posição preferida?

- **Consulta realizada:**
  ```prolog
  ?- findall(C-Q, (cenario_com_partida_otima(C, Q, _, 0), Q >= 9800), Bons).
  ```
- **Resultado esperado:**
  ```prolog
  Bons = [n01-9993, n06-9994, n07-10000, n09-10000, n10-9996].
  ```
- **Breve explicação:** Realiza uma **consulta agregada sobre toda a base de conhecimento**, combinando validação (cenários inválidos como `i01` falham com segurança de modo), inferência da partida ótima e filtragem lógica por unificação (`ForaPref = 0`) e restrição aritmética (`Q >= 9800`).

---

## 6. Nota técnica sobre o caso `N06`

A busca lógica exaustiva em Prolog sobre os 12 jogadores de `N06` (`testes/casos.md`) revelou um ótimo global **estritamente superior** (`Q = 9994`) ao subconjunto `{p01..p10}` (`Q = 9993`) calculado manualmente na Etapa 02:

- Ao incluir **ambos** `p11` (`3000 | Top | lat 20`) e `p12` (`3000 | Jungle | lat 20`) em **equipes opostas**, seus valores de habilidade se cancelam exatamente:
  - **Equipe A**: `p08 (Top, 1510)`, `p12 (Jungle, 3000)`, `p01 (Mid, 1500)`, `p09 (ADC, 1515)`, `p10 (Support, 1495)` → `somaA = 9020`.
  - **Equipe B**: `p11 (Top, 3000)`, `p07 (Jungle, 1495)`, `p06 (Mid, 1500)`, `p04 (ADC, 1520)`, `p05 (Support, 1505)` → `somaB = 9020`.
- Todas as restrições R1–R6 são satisfeitas (`diferenca_habilidade = 0`, `fora_preferencia = 0`, `desequilibrio_alt = 0`), e a exclusão de `p03` (que possuía a menor latência da fila, `18 ms`) reduz `amplitude_latencia` de `25 - 18 = 7` para `25 - 19 = 6`, resultando em **`Q = 9994 > 9993`** com `fila_restante = [p02, p03]`.

Como o contrato (Seção 13 de `testes/casos.md`) determina que o sistema deve devolver a **formação ótima** segundo as regras das Seções 2–6, a implementação em `/logico/` preserva integralmente a semântica do contrato sem introduzir exceções artificiais, e registra o achado em [`testes.pl`](testes.pl).
