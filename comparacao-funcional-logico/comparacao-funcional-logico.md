# Comparação entre Funcional (Haskell) e Lógico (Prolog)

**[P4-ETAPA-08]**

Depois de implementar o mesmo sistema de matchmaking competitivo em Haskell (`funcional/`) e em SWI-Prolog (`logico/`), dá para perceber bem que os dois paradigmas fogem do modelo imperativo, mas cada um puxa o raciocínio para um lado diferente. Em Haskell, o programa é uma linha de montagem de funções puras que transformam valores; em Prolog, é um conjunto de regras e fatos onde a gente descreve o que precisa ser verdade e deixa o motor de inferência se virar para achar quem satisfaz aquilo.

Abaixo está a comparação ponto a ponto com base no que foi feito nos dois diretórios.

---

### 1. Representação

Em **Haskell**, a modelagem começa pelos tipos (`Tipos.hs`). Tudo é fortemente tipado e imutável: `Posicao` é um tipo soma fechado (`Top | Jungle | Mid | ADC | Support`), `Jogador` é um registro com campos nomeados, a ausência de grupo vira `Maybe String` (`Nothing` ou `Just "G1"`) em vez de string vazia ou `"-"` solto, e o próprio retorno do sistema é o tipo algébrico `Resultado` (`Erro`, `Nenhuma` ou `Formada`). O compilador garante em tempo de compilação que ninguém vai passar uma posição inventada ou esquecer de tratar um caso de erro.

Em **Prolog**, não existe sistema de tipos estático. O jogador é representado como um termo composto posicional `jogador(Id, Hab, Pref, Alts, Esp, Lat, Grupo, Regiao)` em `dominio.pl`, e uma alocação na equipe é o termo `alocacao(Jogador, Pos)`. As posições válidas não são um tipo, mas fatos no universo fechado (`posicao_valida('Top').`, etc.), e os limites do contrato viram fatos `parametro/2`. Além disso, em `cenarios.pl`, os casos de teste são carregados como fatos `jogador_cenario/9` na base de conhecimento, o que permite consultar jogadores e relações direto no REPL sem precisar rodar o pipeline inteiro.

---

### 2. Controle

Aqui está a maior diferença prática entre os dois códigos.

Na solução **funcional**, o controle está na minha mão: eu defino a ordem exata das transformações sobre os dados. Em `Saida.hs`, o núcleo do programa é literalmente uma composição de funções (`executarPuro = formatarResultado . processar`), onde `lerFila` devolve `Either ErroEntrada [Jogador]` e `buscarPartida` (`Busca.hs`) pega essa lista e vai aplicando estágios em sequência: gera subconjuntos de 10, atribui posições, gera formações, filtra grupos, calcula métricas, filtra habilidade e escolhe o mínimo. Não existe "motor" decidindo o que testar primeiro; o fluxo de dados é explícito.

Na solução **lógica**, eu abro mão de boa parte desse controle e passo a definir **relações** e **consultas**. Em `matchmaking.pl`, eu não escrevo um algoritmo que monta a lista de formações passo a passo na minha mão — eu defino o que é uma `equipe_valida/4`, o que é `grupos_respeitados/2` e o que é `formacao_valida/3`. Quando consulto `formacao_valida(Fila, EquipeA, EquipeB)`, é o motor SLD do Prolog que controla a execução: ele tenta unificar variáveis, escolhe jogadores com `select/3`, testa `aceita_posicao/2` e volta atrás sozinho quando bate em uma restrição que falha. Eu só retomo o controle manualmente quando preciso evitar trabalho inútil ou múltiplas respostas indesejadas, usando o corte (`!`) em `resolver_fila/2`, `motivo_sem_partida/2` e `entrada_invalida/3`.

---

### 3. Busca

O problema central do matchmaking é combinatório: escolher 10 jogadores da fila, encaixar cada um em uma das 5 posições e dividir em dois times respeitando grupos e habilidade.

Em **Haskell** (`Busca.hs`), a busca é tratada gerando o espaço de candidatos em listas (aproveitando a avaliação preguiçosa do Haskell) e filtrando:
1. `subconjuntos 10 fila` gera todas as combinações de 10 jogadores;
2. `atribuirPosicoes` (que ordena os 10 por `length . aceitas` para podar cedo quem tem menos opções) usa compreensão de listas para gerar as atribuições válidas de vagas;
3. `gerarFormacoes` divide os 5 pares entre Equipe A e Equipe B (32 combinações) e aplica `rotularCanonicamente`;
4. `filter gruposUnidos` e `filter respeitaHabilidade` descartam o que viola R5 e R6;
5. `minimumBy (comparing chaveEscolha)` escolhe a melhor.

Em **Prolog** (`matchmaking.pl`), a busca é nativa da linguagem. `equipe_valida/4` não constrói uma lista de todas as equipes possíveis de uma vez: ela escolhe um jogador por posição via `select/3` e `aceita_posicao/2`, e o **backtracking** do Prolog vai explorando os caminhos automaticamente. Na montagem da Equipe B (`equipe_valida_sem_grupos/5`), a verificação de grupos já entra no meio da busca com `\+ grupo_proibido(Jogador, GruposProibidos)`, evitando gerar formações que já nasceriam quebrando R5. Só na hora de achar a formação *ótima* (`formacao_otima/4`) é que o paradigma lógico puro não basta sozinho: como o Prolog entrega uma solução por vez no backtracking, precisei usar `findall/3` para materializar todas as soluções de `formacao_valida/3` em uma lista e depois achar a melhor com `melhor_candidato/3`.

---

### 4. Recursão

Nos dois paradigmas a recursão substitui os laços `for`/`while`, mas com funções diferentes:

- **Em Haskell**, a recursão aparece na transformação estrutural de listas e na geração de combinações: `separarPor` em `Entrada.hs`, `verificar` em `Validacao.hs` (acumulando IDs já vistos numa lista imutável), `subconjuntos` e `dividir` em `Busca.hs`. Mesmo assim, boa parte do código nem usa recursão explícita porque funções de alta ordem (`map`, `filter`, `concatMap`, `traverse`, `all`, `minimumBy`) já encapsulam a travessia.
- **Em Prolog**, a recursão é ainda mais presente porque não existem `map` ou `filter` como padrão no núcleo lógico puro (sem recorrer a meta-predicados o tempo todo). Praticamente tudo sobre listas vira predicado recursivo com caso base e passo indutivo: `equipe_valida/4`, `soma_habilidades/2`, `contar_fora_preferencia/2`, `contar_membros_grupo/3`, `min_max_lista/3`, `fila_restante/4` e `melhor_candidato/3`. Além disso, em `equipe_valida/4`, a recursão trabalha junto com o backtracking: cada chamada recursiva pode falhar lá na frente e fazer o Prolog voltar para tentar outra escolha do `select/3` no nível anterior.

---

### 5. Determinismo

Em **Haskell**, toda função pura é determinística no sentido clássico: para uma mesma entrada, `buscarPartida` sempre produz exatamente o mesmo `Resultado`. Quando o código precisa lidar com "várias possibilidades" durante a busca (`subconjuntos`, `atribuirPosicoes`, `gerarFormacoes`), ele simplesmente retorna uma lista (`[[Jogador]]`, `[Formacao]`), que ainda é um único valor determinístico. Não há execução não-determinística nem backtracking implícito da linguagem.

Em **Prolog**, os predicados se dividem claramente entre determinísticos/semideterminísticos e não-determinísticos:
- **Podem produzir múltiplas soluções (`nondet`):** `aceita_posicao/2` (enumera todas as posições que um jogador aceita), `equipe_valida/4`, `composicao_posicoes/3`, `composicao_com_grupos/3`, `formacao_valida/3` e consultas como `pode_jogar/3`. Se você consultar `formacao_valida(Fila, A, B)` no REPL e apertar `;`, o Prolog vai devolvendo cada formação válida uma a uma.
- **São determinísticos (`det` ou `semidet`):** cálculos de métricas (`metricas_formacao/3`), `chave_ordenacao/4`, `formacao_otima/4` (que colapsa o não-determinismo com `findall/3`) e os predicados de topo `entrada_invalida/3`, `motivo_sem_partida/2` e `resolver_fila/2`. Nesses últimos, o determinismo é garantido na marra com o corte (`!`), senão o Prolog tentaria dar múltiplos motivos de erro ou cair na cláusula de `motivo_sem_partida` depois de já ter formado partida.

---

### 6. Legibilidade

Cada implementação deixa mais claro um aspecto diferente do problema:

- **Haskell** expressa muito melhor o **fluxo de dados**, a **validação com erros tipados** e os **critérios de desempate**. Olhar para `buscarPartida` em `Busca.hs` deixa imediatamente visível a ordem das regras (R1–R4 -> R5 -> R6 -> desempate) e o porquê de cada `Motivo` de falha. `chaveEscolha` também é muito limpa: transforma uma formação numa tupla `(Down Int, Int, Int, ...)` e deixa a ordenação lexicográfica nativa resolver os 8 critérios de desempate sem um único `if`.
- **Prolog** expressa muito melhor as **regras e restrições do domínio em si**. Por exemplo, a regra R5 em `matchmaking.pl` (`grupos_respeitados(EquipeA, EquipeB) :- \+ (member(alocacao(JA, _), EquipeA), member(alocacao(JB, _), EquipeB), mesmo_grupo(JA, JB)).`) lê quase como lógica de primeira ordem: "não existe um jogador em A e outro em B no mesmo grupo". A definição teórica de otimalidade em `formacao_sem_dominante/3` também é super direta: uma formação é ótima se é válida e não existe outra válida melhor que ela. Por outro lado, calcular médias, diferenças absolutas e formatar saída (`entrada.pl` e `metricas_formacao/3`) fica bem mais verboso em Prolog do que em Haskell.

---

### 7. Manutenção

Para **mudar regras de negócio ou adicionar novas restrições combinatórias** (por exemplo, "jogadores da mesma região não podem ficar com latência acima de X" ou uma nova restrição de pareamento), o **Prolog** tende a ser mais fácil de mexer no núcleo da busca, porque basta acrescentar um predicado de restrição dentro de `formacao_valida/3` ou `equipe_valida_sem_grupos/5` que o backtracking já passa a respeitá-lo. Em Haskell, dependendo da restrição, você precisa decidir em qual estágio do pipeline de listas ela entra para não perder o motivo certo de `Nenhuma` nem explodir o número de combinações geradas.

Já para **refatorar estruturas de dados, mexer em métricas, parser ou evoluir o sistema com segurança**, o **Haskell** é bem mais tranquilo de manter. Se eu adicionar um campo novo em `Jogador` ou um novo `Motivo` em `Tipos.hs`, o compilador aponta todos os lugares do código que precisam ser atualizados. Em Prolog, o termo `jogador/8` tem 8 posições fixas: se precisar virar `jogador/9`, qualquer predicado que faça pattern matching direto (`jogador(_, _, Pref, _, _, _, _, _)`) sem usar as projeções pode quebrar silenciosamente falhando na unificação em tempo de execução, o que é bem mais chato de depurar.

---

### 8. Expressividade

A **programação funcional** foi mais expressiva quando o trabalho envolvia:
- **Pipelines e composição:** encadear leitura, validação (`Either`), transformação e formatação (`Saida.hs`).
- **Métricas e desempates:** `calcularMetricas` em `Avaliacao.hs` e `chaveEscolha` em `Busca.hs` são curtos, legíveis e sem ruído de variáveis intermediárias (`X is ...`).
- **Modelagem de erros e ausência:** `Maybe String` e `Either ErroEntrada` eliminam valores mágicos como `'-'` ou `''`, que no Prolog exigiram predicados extras (`sem_grupo/1`, `campo_vazio/1`).

A **programação lógica** foi mais expressiva quando o trabalho envolvia:
- **Relações bidirecionais e consultas:** `aceita_posicao/2` e `pode_jogar/3` funcionam tanto para perguntar "quais posições o jogador X aceita?" quanto "quais jogadores aceitam a posição Top?", sem escrever duas funções diferentes.
- **Restrições existenciais/universais com negação por falha:** `ID_DUPLICADO` (`append(_, [J1|Resto], Fila), jogador_id(J1, Id), member(J2, Resto), jogador_id(J2, Id)`), `grupos_respeitados/2` e `entrada_valida(Fila) :- \+ entrada_invalida(Fila, _, _)` são muito concisos.
- **Exploração combinatória:** `equipe_valida/4` em 5 linhas já resolve alocação de vagas únicas, posições aceitas e backtracking, coisa que em Haskell exigiu `atribuirPosicoes` + `gerarFormacoes` explícitos.

---

### 9. Conclusão

Não existe um vencedor absoluto entre os dois; eles brilham em partes diferentes do mesmo problema.

O **paradigma funcional (Haskell)** se mostrou mais adequado para construir a aplicação de ponta a ponta com segurança: sistema de tipos forte, separação clara entre núcleo puro e `IO`, cálculo numérico limpo e manutenção previsível conforme o projeto cresce. A desvantagem aparece quando o problema exige busca combinatória pesada com várias restrições acopladas - você acaba tendo que desenhar manualmente os geradores (`subconjuntos`, `atribuirPosicoes`, `gerarFormacoes`) e pensar na ordem de poda para não gerar lixo demais.

O **paradigma lógico (Prolog)** se mostrou superior para modelar as regras de matchmaking em si e fazer perguntas exploratórias sobre a fila (como as consultas do `cenarios.pl`). O backtracking e a unificação resolvem a busca de composição sem precisar escrever o algoritmo de geração na mão. Em contrapartida, ele perde força na hora de lidar com otimização global (onde foi preciso sair do puramente relacional e coletar tudo com `findall/3`), em contas/formatação de texto e na falta de verificação estática de tipos, onde um erro de aridade ou variável solta só aparece quando uma consulta falha em tempo de execução.

No fim, se o foco for **exploração de regras, prototipação de restrições e consultas ad-hoc** sobre uma base de jogadores, Prolog resolve com menos código e mais naturalidade. Se o foco for um **serviço robusto, com pipeline claro de validação, métricas e evolução contínua**, Haskell entrega garantias muito melhores.
