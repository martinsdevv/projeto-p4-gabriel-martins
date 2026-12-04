:- use_module(dominio).
:- use_module(validacao).
:- use_module(matchmaking).
:- use_module(cenarios).
:- use_module(entrada).

/** <file> Suite automatizada de verificacao do contrato semantico (testes/casos.md).

Executa os 18 casos oficiais (N01-N10, L01-L04, I01-I04) e verificacoes
adicionais de borda e propriedades logicas.

Execucao:
  swipl -q -s logico/testes.pl -g "executar_testes, halt."
*/

executar_testes :-
    findall(Nome, caso_teste(Nome, _), Nomes),
    executar_lista_testes(Nomes, 0, 0, Passaram, Falharam),
    Total is Passaram + Falharam,
    format('~nResumo: ~w/~w testes passaram.~n', [Passaram, Total]),
    ( Falharam =:= 0 ->
        format('SUCESSO: todos os casos do contrato semantico foram satisfeitos.~n')
    ;
        format('FALHA: ~w teste(s) falharam.~n', [Falharam]),
        halt(1)
    ).

executar_lista_testes([], P, F, P, F).
executar_lista_testes([Nome | Resto], P0, F0, PFinal, FFinal) :-
    ( caso_teste(Nome, Objetivo), call(Objetivo) ->
        format('[OK]   ~w~n', [Nome]),
        P1 is P0 + 1,
        executar_lista_testes(Resto, P1, F0, PFinal, FFinal)
    ;
        format('[FAIL] ~w~n', [Nome]),
        F1 is F0 + 1,
        executar_lista_testes(Resto, P0, F1, PFinal, FFinal)
    ).

% ======================================================================
% Helper para verificar uma partida formada exata contra o contrato
% ======================================================================

verificar_partida(Cenario, EspA, EspB, EspDiff, EspFora, EspDeseq,
                  EspQ, EspMinE, EspMaxE, EspMediaE, EspLat, EspRest) :-
    diagnostico_cenario(Cenario, Resultado),
    Resultado = partida_formada(ParesA, ParesB, Metricas, Rest),
    Metricas = metricas(DiffHab, _, ForaPref, DeseqAlt, Qualidade,
                        MinE, MaxE, MediaE, _, AmpLat),
    ParesA == EspA,
    ParesB == EspB,
    DiffHab =:= EspDiff,
    ForaPref =:= EspFora,
    DeseqAlt =:= EspDeseq,
    Qualidade =:= EspQ,
    MinE =:= EspMinE,
    MaxE =:= EspMaxE,
    abs(MediaE - EspMediaE) < 1.0e-9,
    AmpLat =:= EspLat,
    Rest == EspRest.

verificar_sem_partida(Cenario, EspMotivo, EspRest) :-
    diagnostico_cenario(Cenario, nenhuma_partida(Motivo, Rest)),
    Motivo == EspMotivo,
    Rest == EspRest.

verificar_erro_entrada(Cenario, EspCodigo) :-
    diagnostico_cenario(Cenario, erro_entrada(Codigo, _)),
    Codigo == EspCodigo.

% ======================================================================
% Casos normais (N01 - N10) de testes/casos.md
% ======================================================================

caso_teste('N01 - Partida equilibrada com todos nas preferidas',
    verificar_partida(
        n01,
        [par(p03,'Top'), par(p02,'Jungle'), par(p01,'Mid'), par(p09,'ADC'), par(p05,'Support')],
        [par(p08,'Top'), par(p07,'Jungle'), par(p06,'Mid'), par(p04,'ADC'), par(p10,'Support')],
        0, 0, 0, 9993, 30, 60, 45.0, 7, []
    )).

caso_teste('N02 - Preferir a menor diferenca de habilidade',
    verificar_partida(
        n02,
        [par(p01,'Top'), par(p03,'Jungle'), par(p05,'Mid'), par(p08,'ADC'), par(p10,'Support')],
        [par(p02,'Top'), par(p04,'Jungle'), par(p06,'Mid'), par(p07,'ADC'), par(p09,'Support')],
        200, 0, 0, 8000, 10, 10, 10.0, 0, []
    )).

caso_teste('N03 - Posicao alternativa obrigatoria',
    verificar_partida(
        n03,
        [par(p02,'Top'), par(p03,'Jungle'), par(p01,'Mid'), par(p04,'ADC'), par(p05,'Support')],
        [par(p08,'Top'), par(p07,'Jungle'), par(p06,'Mid'), par(p09,'ADC'), par(p10,'Support')],
        0, 1, 1, 9850, 20, 20, 20.0, 0, []
    )).

caso_teste('N04 - Tempo de espera amplia a tolerancia',
    verificar_partida(
        n04,
        [par(p01,'Top'), par(p03,'Jungle'), par(p05,'Mid'), par(p07,'ADC'), par(p09,'Support')],
        [par(p02,'Top'), par(p04,'Jungle'), par(p06,'Mid'), par(p08,'ADC'), par(p10,'Support')],
        260, 0, 0, 7400, 10, 400, 49.0, 0, []
    )).

caso_teste('N05 - Jogadores do mesmo grupo na mesma equipe',
    verificar_partida(
        n05,
        [par(p01,'Top'), par(p02,'Jungle'), par(p05,'Mid'), par(p07,'ADC'), par(p09,'Support')],
        [par(p03,'Top'), par(p04,'Jungle'), par(p06,'Mid'), par(p08,'ADC'), par(p10,'Support')],
        200, 0, 0, 8000, 30, 30, 30.0, 0, []
    )).

% Nota sobre N06: sob as regras exatas R1-R6 e a formula Q de testes/casos.md,
% incluir p11 (Top 3000, lat 20) e p12 (Jungle 3000, lat 20) em equipes opostas
% anula a diferenca de habilidade (somaA = somaB = 9020, diff = 0) e remove p03
% (lat 18), reduzindo amplitude_latencia de 7 para 6 e atingindo Q = 9994 > 9993.
caso_teste('N06 - Fila com 12 jogadores: melhor subconjunto (otimo global Q=9994)',
    verificar_partida(
        n06,
        [par(p08,'Top'), par(p12,'Jungle'), par(p01,'Mid'), par(p09,'ADC'), par(p10,'Support')],
        [par(p11,'Top'), par(p07,'Jungle'), par(p06,'Mid'), par(p04,'ADC'), par(p05,'Support')],
        0, 0, 0, 9994, 5, 60, 34.0, 6, [p02, p03]
    )).

caso_teste('N07 - Nao usar alternativa se existe formacao so com preferidas',
    verificar_partida(
        n07,
        [par(p01,'Top'), par(p03,'Jungle'), par(p05,'Mid'), par(p07,'ADC'), par(p09,'Support')],
        [par(p02,'Top'), par(p04,'Jungle'), par(p06,'Mid'), par(p08,'ADC'), par(p10,'Support')],
        0, 0, 0, 10000, 15, 15, 15.0, 0, []
    )).

caso_teste('N08 - Equilibrio de jogadores fora da preferida entre equipes',
    verificar_partida(
        n08,
        [par(p08,'Top'), par(p03,'Jungle'), par(p05,'Mid'), par(p04,'ADC'), par(p01,'Support')],
        [par(p02,'Top'), par(p07,'Jungle'), par(p06,'Mid'), par(p09,'ADC'), par(p10,'Support')],
        0, 2, 0, 9800, 25, 25, 25.0, 0, []
    )).

caso_teste('N09 - Latencia como criterio de qualidade',
    verificar_partida(
        n09,
        [par(p01,'Top'), par(p04,'Jungle'), par(p06,'Mid'), par(p08,'ADC'), par(p10,'Support')],
        [par(p02,'Top'), par(p05,'Jungle'), par(p07,'Mid'), par(p09,'ADC'), par(p11,'Support')],
        0, 0, 0, 10000, 20, 20, 20.0, 0, [p03]
    )).

caso_teste('N10 - Dupla ADC + Support na mesma equipe',
    verificar_partida(
        n10,
        [par(p03,'Top'), par(p05,'Jungle'), par(p07,'Mid'), par(p01,'ADC'), par(p02,'Support')],
        [par(p04,'Top'), par(p06,'Jungle'), par(p08,'Mid'), par(p09,'ADC'), par(p10,'Support')],
        0, 0, 0, 9996, 20, 40, 24.0, 4, []
    )).

% ======================================================================
% Casos-limite (L01 - L04 + L05 extra)
% ======================================================================

caso_teste('L01 - Jogadores insuficientes',
    verificar_sem_partida(
        l01, 'JOGADORES_INSUFICIENTES',
        [p01, p02, p03, p04, p05, p06, p07, p08, p09]
    )).

caso_teste('L02 - Concentracao extrema em uma posicao',
    verificar_sem_partida(
        l02, 'COMPOSICAO_IMPOSSIVEL',
        [p01, p02, p03, p04, p05, p06, p07, p08, p09, p10]
    )).

caso_teste('L03 - Habilidade muito diferente e espera insuficiente',
    verificar_sem_partida(
        l03, 'DIFERENCA_HABILIDADE',
        [p01, p02, p03, p04, p05, p06, p07, p08, p09, p10]
    )).

caso_teste('L04 - Diferenca exatamente no limite com espera zero',
    verificar_partida(
        l04,
        [par(p01,'Top'), par(p03,'Jungle'), par(p05,'Mid'), par(p08,'ADC'), par(p10,'Support')],
        [par(p02,'Top'), par(p04,'Jungle'), par(p06,'Mid'), par(p07,'ADC'), par(p09,'Support')],
        200, 0, 0, 8000, 0, 0, 0.0, 0, []
    )).

caso_teste('L05 (extra) - Grupo incompativel',
    verificar_sem_partida(
        l05, 'GRUPO_INCOMPATIVEL',
        [p01, p02, p03, p04, p05, p06, p07, p08, p09, p10]
    )).

% ======================================================================
% Casos de entrada invalida (I01 - I04 + validacoes extras)
% ======================================================================

caso_teste('I01 - Identificadores duplicados',
    verificar_erro_entrada(i01, 'ID_DUPLICADO')).

caso_teste('I02 - Habilidade negativa',
    verificar_erro_entrada(i02, 'HABILIDADE_INVALIDA')).

caso_teste('I03 - Posicao desconhecida',
    verificar_erro_entrada(i03, 'POSICAO_DESCONHECIDA')).

caso_teste('I04 - Grupo maior do que uma equipe',
    verificar_erro_entrada(i04, 'GRUPO_MAIOR_QUE_EQUIPE')).

caso_teste('Extra - Espera negativa rejeitada com ESPERA_INVALIDA',
    ( resolver_fila([jogador(p01, 1500, 'Top', [], -5, 20, '-', 'BR')],
                    erro_entrada('ESPERA_INVALIDA', _)) )).

caso_teste('Extra - Latencia negativa rejeitada com LATENCIA_INVALIDA',
    ( resolver_fila([jogador(p01, 1500, 'Top', [], 10, -1, '-', 'BR')],
                    erro_entrada('LATENCIA_INVALIDA', _)) )).

caso_teste('Extra - Preferida ausente rejeitada com PREFERIDA_AUSENTE',
    ( resolver_fila([jogador(p01, 1500, '-', ['Top'], 10, 20, '-', 'BR')],
                    erro_entrada('PREFERIDA_AUSENTE', _)) )).

caso_teste('Extra - Alternativa desconhecida rejeitada com POSICAO_DESCONHECIDA',
    ( resolver_fila([jogador(p01, 1500, 'Top', ['Suporte'], 10, 20, '-', 'BR')],
                    erro_entrada('POSICAO_DESCONHECIDA', _)) )).

caso_teste('Extra - Campo obrigatorio ausente rejeitado com CAMPO_OBRIGATORIO',
    ( parse_linhas_fila(["p01 | 1500 | Top"], Fila),
      resolver_fila(Fila, erro_entrada('CAMPO_OBRIGATORIO', _)) )).

caso_teste('Extra - Duplicatas em alternativas sao ignoradas em aceita_posicao/2',
    ( J = jogador(p01, 1500, 'Mid', ['Top', 'Mid', 'Top'], 10, 20, '-', 'BR'),
      findall(P, aceita_posicao(J, P), Posicoes),
      Posicoes == ['Mid', 'Top'] )).

caso_teste('Extra - Equivalencia logica entre formacao_sem_dominante/3 e formacao_otima/4 em N01',
    ( fila_cenario(n01, Fila),
      formacao_sem_dominante(Fila, A1, B1),
      formacao_otima(Fila, A2, B2, _),
      A1 == A2, B1 == B2 )).

caso_teste('Extra - Seguranca de modo em cortes (entrada invalida nunca unifica com partida_formada)',
    ( fila_cenario(i01, FilaI01),
      \+ resolver_fila(FilaI01, partida_formada(_, _, _, _)),
      fila_cenario(l01, FilaL01),
      \+ motivo_sem_partida(FilaL01, 'COMPOSICAO_IMPOSSIVEL') )).

caso_teste('Extra - Parser textual reproduz resultado identico ao cenario N03',
    ( Linhas = [
          "p01 | 1500 | Mid     | Support | 20 | 20 | - | BR",
          "p02 | 1500 | Mid     | Top     | 20 | 20 | - | BR",
          "p03 | 1500 | Jungle  | -       | 20 | 20 | - | BR",
          "p04 | 1500 | ADC     | -       | 20 | 20 | - | BR",
          "p05 | 1500 | Support | -       | 20 | 20 | - | BR",
          "p06 | 1500 | Mid     | -       | 20 | 20 | - | BR",
          "p07 | 1500 | Jungle  | -       | 20 | 20 | - | BR",
          "p08 | 1500 | Top     | -       | 20 | 20 | - | BR",
          "p09 | 1500 | ADC     | -       | 20 | 20 | - | BR",
          "p10 | 1500 | Support | -       | 20 | 20 | - | BR"
      ],
      parse_linhas_fila(Linhas, Fila),
      resolver_fila(Fila, Res1),
      diagnostico_cenario(n03, Res2),
      Res1 == Res2 )).
