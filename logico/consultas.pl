:- use_module(dominio).
:- use_module(validacao).
:- use_module(matchmaking).
:- use_module(cenarios).
:- use_module(entrada).

/** <file> Demonstracao executavel das 12 consultas relevantes da Etapa 07.

Execucao:
  swipl -q -s logico/consultas.pl -g "executar_consultas, halt."
*/

executar_consultas :-
    format('============================================================~n'),
    format('  ETAPA 07 - CONSULTAS NA BASE DE CONHECIMENTO (PROLOG)~n'),
    format('============================================================~n~n'),

    % Consulta 01: Unificacao e backtracking - quem pode jogar Top em N03?
    format('--- Consulta 01: Quem pode jogar como Top no cenario n03? ---~n'),
    format('?- findall(Id, pode_jogar(n03, Id, ''Top''), Tops).~n'),
    findall(Id, pode_jogar(n03, Id, 'Top'), Tops),
    format('Resultado: Tops = ~w~n~n', [Tops]),

    % Consulta 02: Relacao bidirecional - quais posicoes p01 aceita em N07 e quais sao alternativas?
    format('--- Consulta 02: Posicoes aceitas vs. alternativas de p01 em n07 ---~n'),
    format('?- findall(P, pode_jogar(n07, p01, P), Aceitas), findall(A, jogaria_alternativa(n07, p01, A), Alts).~n'),
    findall(P, pode_jogar(n07, p01, P), Aceitas),
    findall(A, jogaria_alternativa(n07, p01, A), Alts),
    format('Resultado: Aceitas = ~w, Alts = ~w~n~n', [Aceitas, Alts]),

    % Consulta 03: Unificacao sobre grupos + negacao por falha - todos os pares de grupo nos cenarios validos
    format('--- Consulta 03: Pares de parceiros de grupo nos cenarios validos ---~n'),
    format('?- findall(C-G-(J1,J2), (cenario_disponivel(C,_), fila_cenario(C,F), entrada_valida(F), parceiros_de_grupo(C,J1,J2,G)), Pares).~n'),
    findall(C-G-(J1,J2),
            (cenario_disponivel(C,_), fila_cenario(C,F), entrada_valida(F), parceiros_de_grupo(C,J1,J2,G)),
            Pares),
    format('Resultado: Pares = ~w~n~n', [Pares]),

    % Consulta 04: Busca relacional por espera elevada em N04
    format('--- Consulta 04: Jogadores esperando ha mais de 60s em n04 ---~n'),
    format('?- findall(Id-Esp, jogadores_esperando_acima(n04, 60, Id, Esp), LongaEspera).~n'),
    findall(Id-Esp, jogadores_esperando_acima(n04, 60, Id, Esp), LongaEspera),
    format('Resultado: LongaEspera = ~w~n~n', [LongaEspera]),

    % Consulta 05: Validacao declarativa - listar todos os cenarios com entrada invalida e seus codigos
    format('--- Consulta 05: Todos os cenarios invalidos da base de conhecimento ---~n'),
    format('?- findall(C-Cod, cenario_com_erro(C, Cod, _), Erros).~n'),
    findall(C-Cod, cenario_com_erro(C, Cod, _), Erros),
    format('Resultado: Erros = ~w~n~n', [Erros]),

    % Consulta 06: Diagnostico por negacao por falha - todos os cenarios validos sem partida possivel
    format('--- Consulta 06: Cenarios validos sem partida possivel e seus motivos ---~n'),
    format('?- findall(C-Motivo, cenario_sem_partida(C, Motivo), Impossiveis).~n'),
    findall(C-Motivo, cenario_sem_partida(C, Motivo), Impossiveis),
    format('Resultado: Impossiveis = ~w~n~n', [Impossiveis]),

    % Consulta 07: Exploracao por backtracking - quantas formacoes validas existem em N01 e quantas tem diferenca 0?
    format('--- Consulta 07: Contagem de formacoes validas e perfeitamente equilibradas em n01 ---~n'),
    format('?- findall(1, formacao_valida_cenario(n01, _, _), Todas), length(Todas, TotalValidas), ...~n'),
    findall(1, formacao_valida_cenario(n01, _, _), TodasN01),
    length(TodasN01, TotalValidasN01),
    findall(1, (formacao_valida_cenario(n01, A, B), metricas_formacao(A, B, metricas(0,_,_,_,_,_,_,_,_,_))), EquilN01),
    length(EquilN01, TotalEquilN01),
    format('Resultado: TotalValidas = ~w, TotalDiferencaZero = ~w~n~n', [TotalValidasN01, TotalEquilN01]),

    % Consulta 08: Restricao R5 na pratica - diferenca entre composicoes de posicoes vs. formacoes com grupos em N05
    format('--- Consulta 08: Efeito da restricao R5 (grupos) no espaco de solucoes de n05 ---~n'),
    format('?- fila_cenario(n05, F), findall(1, composicao_posicoes(F,_,_), L1), length(L1, SemGrupo), findall(1, formacao_valida(F,_,_), L2), length(L2, ComGrupo).~n'),
    fila_cenario(n05, FN05),
    findall(1, composicao_posicoes(FN05, _, _), L1N05),
    length(L1N05, SemGrupoN05),
    findall(1, formacao_valida(FN05, _, _), L2N05),
    length(L2N05, ComGrupoN05),
    format('Resultado: SemRestricaoGrupo = ~w, ComRestricaoGrupoER6 = ~w~n~n', [SemGrupoN05, ComGrupoN05]),

    % Consulta 09: Restricao R6 (tempo de espera) - comparacao direta entre n04 (espera 400s) e l03 (espera 10s)
    format('--- Consulta 09: Comparacao do limite R6 entre n04 (espera 400s) e l03 (espera 10s) ---~n'),
    format('?- fila_cenario(n04, F4), composicao_com_grupos(F4, A4, B4), limite_diferenca_habilidade(A4, B4, E4, Lim4), !, fila_cenario(l03, F3), composicao_com_grupos(F3, A3, B3), limite_diferenca_habilidade(A3, B3, E3, Lim3), !.~n'),
    fila_cenario(n04, F4), composicao_com_grupos(F4, A4, B4), limite_diferenca_habilidade(A4, B4, E4, Lim4), !,
    fila_cenario(l03, F3), composicao_com_grupos(F3, A3, B3), limite_diferenca_habilidade(A3, B3, E3, Lim3), !,
    format('Resultado: n04(max_espera=~w, limite=~w) vs l03(max_espera=~w, limite=~w)~n~n', [E4, Lim4, E3, Lim3]),

    % Consulta 10: Otimalidade logica pura via negacao por falha (formacao_sem_dominante/3) em N08
    format('--- Consulta 10: Formacao sem dominante (negacao por falha) em n08 ---~n'),
    format('?- fila_cenario(n08, F), formacao_sem_dominante(F, A, B), equipe_pares(A, PA), equipe_pares(B, PB), metricas_formacao(A, B, M).~n'),
    fila_cenario(n08, FN08),
    formacao_sem_dominante(FN08, AN08, BN08),
    equipe_pares(AN08, PAN08),
    equipe_pares(BN08, PBN08),
    metricas_formacao(AN08, BN08, metricas(Diff8, _, Fora8, Deseq8, Q8, _, _, _, _, _)),
    format('Resultado: A = ~w~n           B = ~w~n           Q = ~w, fora_pref = ~w, desequilibrio_alt = ~w, diff = ~w~n~n',
           [PAN08, PBN08, Q8, Fora8, Deseq8, Diff8]),

    % Consulta 11: Selecao de subconjunto e fila restante em N06 (12 jogadores) e N09 (11 jogadores)
    format('--- Consulta 11: Jogadores mantidos na fila restante em n06 e n09 ---~n'),
    format('?- diagnostico_cenario(n06, partida_formada(_, _, M6, Rest6)), diagnostico_cenario(n09, partida_formada(_, _, M9, Rest9)).~n'),
    diagnostico_cenario(n06, partida_formada(_, _, metricas(_,_,_,_,Q6,_,_,_,_,Lat6), Rest6)),
    diagnostico_cenario(n09, partida_formada(_, _, metricas(_,_,_,_,Q9,_,_,_,_,Lat9), Rest9)),
    format('Resultado: n06 -> Q=~w, amp_lat=~w, fila_restante=~w~n           n09 -> Q=~w, amp_lat=~w, fila_restante=~w~n~n',
           [Q6, Lat6, Rest6, Q9, Lat9, Rest9]),

    % Consulta 12: Cenarios que formam partida com qualidade >= 9800 e nenhum jogador fora da preferida
    format('--- Consulta 12: Cenarios com partida otima de qualidade >= 9800 e 0 fora da preferida ---~n'),
    format('?- findall(C-Q, (cenario_com_partida_otima(C, Q, _, 0), Q >= 9800), Bons).~n'),
    findall(C-Q, (cenario_com_partida_otima(C, Q, _, 0), Q >= 9800), Bons),
    format('Resultado: Bons = ~w~n~n', [Bons]).
