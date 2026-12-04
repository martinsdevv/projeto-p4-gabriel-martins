:- module(matchmaking, [
    equipe_valida/4,
    composicao_posicoes/3,
    grupos_respeitados/2,
    composicao_com_grupos/3,
    limite_diferenca_habilidade/4,
    dentro_limite_habilidade/2,
    formacao_valida/3,
    metricas_formacao/3,
    chave_ordenacao/4,
    formacao_melhor/2,
    formacao_sem_dominante/3,
    formacao_otima/4,
    motivo_sem_partida/2,
    fila_restante/4,
    equipe_pares/2,
    resolver_fila/2
]).

:- use_module(dominio).
:- use_module(validacao).

/** <module> Motor logico de matchmaking competitivo (R1-R6, qualidade Q e selecao otima).

Em vez de descrever passos imperativos de manipulacao de estado mutavel, este
modulo define declarativamente as relacoes que devem ser verdadeiras para que
uma formacao de partida seja valida, mensuravel e otima. O mecanismo de inferencia
do Prolog (unificacao, recursao, busca com backtracking, corte e negacao por falha)
e responsavel por explorar o espaco de atribuicoes e comprovar propriedades.
*/

% ======================================================================
% 1. Restricoes estruturais: R1, R2, R3, R4 e rotulacao canonica
% ======================================================================

%! equipe_valida(+Posicoes, +Disponiveis, -Equipe, -Restantes) is nondet.
%  Relacao recursiva que define uma equipe valida para uma lista de posicoes:
%  para cada posicao Pos, seleciona-se (via backtracking em select/3) um jogador
%  disponivel que aceite jogar em Pos (R3), garantindo posicoes unicas (R4)
%  e jogadores distintos (R1/R2).
equipe_valida([], Disponiveis, [], Disponiveis).
equipe_valida([Pos | OutrasPos], Disponiveis, [alocacao(Jogador, Pos) | RestoEquipe], Restantes) :-
    select(Jogador, Disponiveis, DispRestantes),
    aceita_posicao(Jogador, Pos),
    equipe_valida(OutrasPos, DispRestantes, RestoEquipe, Restantes).

%! equipe_valida_sem_grupos(+Posicoes, +GruposProibidos, +Disponiveis, -Equipe, -Restantes) is nondet.
%  Versao com poda logica de R5 durante a construcao da segunda equipe:
%  nenhum jogador selecionado pode pertencer a um grupo ja presente na Equipe A.
equipe_valida_sem_grupos([], _, Disponiveis, [], Disponiveis).
equipe_valida_sem_grupos([Pos | OutrasPos], GruposProibidos, Disponiveis,
                         [alocacao(Jogador, Pos) | RestoEquipe], Restantes) :-
    select(Jogador, Disponiveis, DispRestantes),
    \+ grupo_proibido(Jogador, GruposProibidos),
    aceita_posicao(Jogador, Pos),
    equipe_valida_sem_grupos(OutrasPos, GruposProibidos, DispRestantes, RestoEquipe, Restantes).

grupo_proibido(Jogador, GruposProibidos) :-
    tem_grupo(Jogador, Grupo),
    member(Grupo, GruposProibidos).

%! composicao_posicoes(+Fila, -EquipeA, -EquipeB) is nondet.
%  Satisfaz R1 (10 jogadores distintos), R2 (duas equipes de 5), R3 (posicao aceita),
%  R4 (Top, Jungle, Mid, ADC, Support em cada equipe) e rotulacao canonica
%  (Equipe A contem o menor id lexicografico entre os 10 selecionados).
composicao_posicoes(Fila, EquipeA, EquipeB) :-
    ordem_posicoes(Posicoes),
    equipe_valida(Posicoes, Fila, EquipeA, AposA),
    equipe_valida(Posicoes, AposA, EquipeB, _),
    rotulacao_canonica(EquipeA, EquipeB).

%! rotulacao_canonica(+EquipeA, +EquipeB) is semidet.
%  Verdadeiro se o menor identificador da Equipe A precede lexicograficamente
%  o menor identificador da Equipe B (quebra de simetria da Secao 3).
rotulacao_canonica(EquipeA, EquipeB) :-
    menor_id_equipe(EquipeA, MinA),
    menor_id_equipe(EquipeB, MinB),
    MinA @< MinB.

menor_id_equipe([alocacao(J, _) | Resto], Menor) :-
    jogador_id(J, Id),
    menor_id_acum(Resto, Id, Menor).

menor_id_acum([], Menor, Menor).
menor_id_acum([alocacao(J, _) | Resto], Atual, Menor) :-
    jogador_id(J, Id),
    ( Id @< Atual -> Novo = Id ; Novo = Atual ),
    menor_id_acum(Resto, Novo, Menor).

% ======================================================================
% 2. Restricao R5: integridade de grupos (negacao por falha)
% ======================================================================

%! grupos_respeitados(+EquipeA, +EquipeB) is semidet.
%  Formula direta em logica de primeira ordem com negacao por falha:
%  nao existe par de jogadores (JA em EquipeA, JB em EquipeB) no mesmo grupo.
grupos_respeitados(EquipeA, EquipeB) :-
    \+ ( member(alocacao(JA, _), EquipeA),
         member(alocacao(JB, _), EquipeB),
         mesmo_grupo(JA, JB) ).

%! composicao_com_grupos(+Fila, -EquipeA, -EquipeB) is nondet.
%  Satisfaz R1, R2, R3, R4, rotulacao canonica e R5 (grupos unidos).
composicao_com_grupos(Fila, EquipeA, EquipeB) :-
    ordem_posicoes(Posicoes),
    equipe_valida(Posicoes, Fila, EquipeA, AposA),
    grupos_da_equipe(EquipeA, GruposA),
    equipe_valida_sem_grupos(Posicoes, GruposA, AposA, EquipeB, _),
    rotulacao_canonica(EquipeA, EquipeB).

grupos_da_equipe([], []).
grupos_da_equipe([alocacao(J, _) | Resto], Grupos) :-
    tem_grupo(J, G), !,
    Grupos = [G | GruposResto],
    grupos_da_equipe(Resto, GruposResto).
grupos_da_equipe([_ | Resto], GruposResto) :-
    grupos_da_equipe(Resto, GruposResto).

% ======================================================================
% 3. Restricao R6: tolerancia de habilidade relaxada pelo tempo de espera
% ======================================================================

%! limite_diferenca_habilidade(+EquipeA, +EquipeB, -MaxEspera, -Limite) is det.
%  Relaciona a formacao a espera maxima entre os 10 selecionados e ao limite
%  permitido de diferenca de habilidade: min(400, 200 + (max_espera // 4)).
limite_diferenca_habilidade(EquipeA, EquipeB, MaxEspera, Limite) :-
    append(EquipeA, EquipeB, Todos),
    esperas_alocacoes(Todos, Esperas),
    min_max_lista(Esperas, _, MaxEspera),
    parametro(limite_base_diferenca, Base),
    parametro(bonus_espera_divisor, Div),
    parametro(limite_absoluto_diferenca, AbsMax),
    Bruto is Base + (MaxEspera // Div),
    Limite is min(AbsMax, Bruto).

%! dentro_limite_habilidade(+EquipeA, +EquipeB) is semidet.
%  Verifica R6 em aritmetica inteira exata:
%  |somaA - somaB| / 5 =< Limite  <==>  |somaA - somaB| =< 5 * Limite.
dentro_limite_habilidade(EquipeA, EquipeB) :-
    soma_habilidades(EquipeA, SomaA),
    soma_habilidades(EquipeB, SomaB),
    DiffSoma is abs(SomaA - SomaB),
    limite_diferenca_habilidade(EquipeA, EquipeB, _, Limite),
    parametro(jogadores_por_equipe, TamEquipe),
    DiffSoma =< TamEquipe * Limite.

%! formacao_valida(+Fila, -EquipeA, -EquipeB) is nondet.
%  Relacao central do dominio: verdadeira se e somente se (EquipeA, EquipeB)
%  satisfaz simultaneamente R1, R2, R3, R4, R5, R6 e a rotulacao canonica.
%  Consultar este predicado enumera por backtracking todas as formacoes validas.
formacao_valida(Fila, EquipeA, EquipeB) :-
    composicao_com_grupos(Fila, EquipeA, EquipeB),
    dentro_limite_habilidade(EquipeA, EquipeB).

% ======================================================================
% 4. Avaliacao de qualidade (Secao 5) e ordem total (Secao 6)
% ======================================================================

%! metricas_formacao(+EquipeA, +EquipeB, -Metricas) is det.
%  Calcula todas as metricas de uma formacao valida em termo estruturado:
%  metricas(DiffHab, DiffSoma, ForaPref, DeseqAlt, Qualidade,
%           EsperaMin, EsperaMax, EsperaMedia, SomaEspera, AmpLat).
metricas_formacao(EquipeA, EquipeB,
                  metricas(DiffHab, DiffSoma, ForaPref, DeseqAlt, Qualidade,
                           EsperaMin, EsperaMax, EsperaMedia, SomaEspera, AmpLat)) :-
    soma_habilidades(EquipeA, SomaA),
    soma_habilidades(EquipeB, SomaB),
    DiffSoma is abs(SomaA - SomaB),
    diferenca_habilidade_valor(DiffSoma, DiffHab),
    contar_fora_preferencia(EquipeA, ForaA),
    contar_fora_preferencia(EquipeB, ForaB),
    ForaPref is ForaA + ForaB,
    DeseqAlt is abs(ForaA - ForaB),
    append(EquipeA, EquipeB, Todos),
    latencias_alocacoes(Todos, Latencias),
    min_max_lista(Latencias, MinLat, MaxLat),
    AmpLat is MaxLat - MinLat,
    esperas_alocacoes(Todos, Esperas),
    min_max_lista(Esperas, EsperaMin, EsperaMax),
    soma_lista(Esperas, SomaEspera),
    parametro(jogadores_por_partida, TotalJogadores),
    EsperaMedia is SomaEspera / TotalJogadores,
    Qualidade is 10000 - 2 * DiffSoma - 100 * ForaPref - 50 * DeseqAlt - AmpLat.

diferenca_habilidade_valor(DiffSoma, DiffHab) :-
    parametro(jogadores_por_equipe, TamEquipe),
    ( DiffSoma mod TamEquipe =:= 0 ->
        DiffHab is DiffSoma // TamEquipe
    ;
        DiffHab is DiffSoma / TamEquipe
    ).

%! chave_ordenacao(+EquipeA, +EquipeB, +Metricas, -Chave) is det.
%  Constroi a tupla comparavel na ordem padrao de termos do Prolog (@<)
%  correspondente aos 8 criterios de desempate da Secao 6 do contrato.
chave_ordenacao(EquipeA, EquipeB,
                metricas(_, DiffSoma, ForaPref, DeseqAlt, Qualidade,
                         _, _, _, SomaEspera, AmpLat),
                chave(NegQ, DiffSoma, ForaPref, DeseqAlt, AmpLat,
                      NegSomaEspera, IdsOrdenados, TuplaCanonica)) :-
    NegQ is -Qualidade,
    NegSomaEspera is -SomaEspera,
    ids_equipe(EquipeA, IdsA),
    ids_equipe(EquipeB, IdsB),
    append(IdsA, IdsB, TuplaCanonica),
    sort(TuplaCanonica, IdsOrdenados).

%! formacao_melhor(+Form1, +Form2) is semidet.
%  Relacao de superioridade estrita entre duas formacoes validas
%  formacao(EquipeA, EquipeB).
formacao_melhor(formacao(A1, B1), formacao(A2, B2)) :-
    metricas_formacao(A1, B1, M1),
    metricas_formacao(A2, B2, M2),
    chave_ordenacao(A1, B1, M1, C1),
    chave_ordenacao(A2, B2, M2, C2),
    C1 @< C2.

%! formacao_sem_dominante(+Fila, -EquipeA, -EquipeB) is nondet.
%  Definicao logica pura de otimalidade (primeira ordem com negacao por falha):
%  uma formacao e otima se e valida e NAO existe outra formacao valida
%  estritamente melhor que ela.
formacao_sem_dominante(Fila, EquipeA, EquipeB) :-
    formacao_valida(Fila, EquipeA, EquipeB),
    \+ ( formacao_valida(Fila, OutraA, OutraB),
         formacao_melhor(formacao(OutraA, OutraB), formacao(EquipeA, EquipeB)) ).

%! formacao_otima(+Fila, -EquipeA, -EquipeB, -Metricas) is semidet.
%  Encontra a formacao otima unica segundo a ordem total da Secao 6.
%  Coleta as solucoes deduzidas por formacao_valida/3 e seleciona o minimo
%  segundo chave_ordenacao/4 de maneira recursiva.
formacao_otima(Fila, EquipeA, EquipeB, Metricas) :-
    findall(
        Chave-candidato(A, B, M),
        ( formacao_valida(Fila, A, B),
          metricas_formacao(A, B, M),
          chave_ordenacao(A, B, M, Chave)
        ),
        Candidatos
    ),
    Candidatos = [Primeiro | Resto],
    melhor_candidato(Resto, Primeiro, _-candidato(EquipeA, EquipeB, Metricas)).

melhor_candidato([], Melhor, Melhor).
melhor_candidato([Chave-Cand | Resto], MelhorChave-MelhorCand, Resultado) :-
    ( Chave @< MelhorChave ->
        melhor_candidato(Resto, Chave-Cand, Resultado)
    ;
        melhor_candidato(Resto, MelhorChave-MelhorCand, Resultado)
    ).

% ======================================================================
% 5. Diagnostico de impossibilidade (Secao 7.2) via negacao por falha
% ======================================================================

%! motivo_sem_partida(+Fila, -Motivo) is semidet.
%  Hierarquia declarativa de diagnostico quando nenhuma partida valida existe:
%    1. JOGADORES_INSUFICIENTES (menos de 10 jogadores);
%    2. COMPOSICAO_IMPOSSIVEL   (nenhuma composicao satisfaz R1-R4);
%    3. GRUPO_INCOMPATIVEL      (existe R1-R4, mas nenhuma satisfaz R5);
%    4. DIFERENCA_HABILIDADE    (existe R1-R5, mas nenhuma satisfaz R6).
motivo_sem_partida(Fila, Motivo) :-
    parametro(jogadores_por_partida, MinJogadores),
    length(Fila, Tam),
    Tam < MinJogadores, !,
    Motivo = 'JOGADORES_INSUFICIENTES'.

motivo_sem_partida(Fila, Motivo) :-
    \+ composicao_posicoes(Fila, _, _), !,
    Motivo = 'COMPOSICAO_IMPOSSIVEL'.

motivo_sem_partida(Fila, Motivo) :-
    \+ composicao_com_grupos(Fila, _, _), !,
    Motivo = 'GRUPO_INCOMPATIVEL'.

motivo_sem_partida(Fila, Motivo) :-
    \+ formacao_valida(Fila, _, _), !,
    Motivo = 'DIFERENCA_HABILIDADE'.

% ======================================================================
% 6. Relacao de nivel superior do contrato semantico (Secao 7)
% ======================================================================

%! resolver_fila(+Fila, -Resultado) is det.
%  Relaciona uma fila de entrada a uma das tres classes de resultado do contrato:
%    - erro_entrada(Codigo, Mensagem)
%    - partida_formada(ParesA, ParesB, Metricas, FilaRestanteIds)
%    - nenhuma_partida(Motivo, FilaRestanteIds)
%  Nota: a unificacao de Resultado ocorre apos o corte (!) para garantir
%  seguranca de modo mesmo quando Resultado e passado parcialmente instanciado.
resolver_fila(Fila, Resultado) :-
    entrada_invalida(Fila, Codigo, Mensagem), !,
    Resultado = erro_entrada(Codigo, Mensagem).

resolver_fila(Fila, Resultado) :-
    formacao_otima(Fila, EquipeA, EquipeB, Metricas), !,
    equipe_pares(EquipeA, ParesA),
    equipe_pares(EquipeB, ParesB),
    fila_restante(Fila, EquipeA, EquipeB, RestanteIds),
    Resultado = partida_formada(ParesA, ParesB, Metricas, RestanteIds).

resolver_fila(Fila, Resultado) :-
    motivo_sem_partida(Fila, Motivo), !,
    ids_fila(Fila, TodosIds),
    Resultado = nenhuma_partida(Motivo, TodosIds).

%! fila_restante(+Fila, +EquipeA, +EquipeB, -RestanteIds) is det.
%  Preserva exatamente a ordem original da fila para os jogadores nao selecionados.
fila_restante([], _, _, []).
fila_restante([J | Resto], EquipeA, EquipeB, RestanteIds) :-
    jogador_id(J, Id),
    ( jogador_selecionado(Id, EquipeA, EquipeB) ->
        fila_restante(Resto, EquipeA, EquipeB, RestanteIds)
    ;
        RestanteIds = [Id | SubRestante],
        fila_restante(Resto, EquipeA, EquipeB, SubRestante)
    ).

jogador_selecionado(Id, EquipeA, EquipeB) :-
    ( member(alocacao(J, _), EquipeA) ; member(alocacao(J, _), EquipeB) ),
    jogador_id(J, Id), !.

%! equipe_pares(+Equipe, -Pares) is det.
%  Converte alocacao(Jogador, Pos) em par(Id, Pos) na ordem canonica das posicoes.
equipe_pares([], []).
equipe_pares([alocacao(J, Pos) | Resto], [par(Id, Pos) | ParesResto]) :-
    jogador_id(J, Id),
    equipe_pares(Resto, ParesResto).

% ======================================================================
% 7. Relacoes recursivas auxiliares sobre listas e metricas
% ======================================================================

soma_habilidades([], 0).
soma_habilidades([alocacao(J, _) | Resto], Soma) :-
    jogador_habilidade(J, Hab),
    soma_habilidades(Resto, Sub),
    Soma is Hab + Sub.

contar_fora_preferencia([], 0).
contar_fora_preferencia([alocacao(J, Pos) | Resto], Total) :-
    usa_alternativa(J, Pos), !,
    contar_fora_preferencia(Resto, Sub),
    Total is Sub + 1.
contar_fora_preferencia([_ | Resto], Total) :-
    contar_fora_preferencia(Resto, Total).

esperas_alocacoes([], []).
esperas_alocacoes([alocacao(J, _) | Resto], [Esp | Outras]) :-
    jogador_espera(J, Esp),
    esperas_alocacoes(Resto, Outras).

latencias_alocacoes([], []).
latencias_alocacoes([alocacao(J, _) | Resto], [Lat | Outras]) :-
    jogador_latencia(J, Lat),
    latencias_alocacoes(Resto, Outras).

ids_equipe([], []).
ids_equipe([alocacao(J, _) | Resto], [Id | Outros]) :-
    jogador_id(J, Id),
    ids_equipe(Resto, Outros).

ids_fila([], []).
ids_fila([J | Resto], [Id | Outros]) :-
    jogador_id(J, Id),
    ids_fila(Resto, Outros).

soma_lista([], 0).
soma_lista([X | Xs], Soma) :-
    soma_lista(Xs, Sub),
    Soma is X + Sub.

min_max_lista([X], X, X) :- !.
min_max_lista([X | Xs], Min, Max) :-
    min_max_lista(Xs, SubMin, SubMax),
    Min is min(X, SubMin),
    Max is max(X, SubMax).
