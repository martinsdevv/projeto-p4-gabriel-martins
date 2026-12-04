:- module(entrada, [
    ler_fila_arquivo/2,
    parse_linhas_fila/2,
    listar_arquivos_teste/2,
    imprimir_resultado/1,
    imprimir_relatorio/1
]).

:- use_module(library(filesex), [directory_file_path/3]).

/** <module> Leitura de filas no formato textual do contrato e formatacao canonica da saida.

Suporta o formato tabular dos arquivos .txt da pasta testes:
  id | habilidade | preferida | alternativas | espera_s | latencia_ms | grupo | regiao
e imprime tanto a saida individual (Secao 7) quanto a tabela de -relatorio
no mesmo formato das implementacoes imperativa, OO e funcional.
*/

%! ler_fila_arquivo(+Caminho, -Fila) is det.
ler_fila_arquivo(Caminho, Fila) :-
    read_file_to_string(Caminho, Conteudo, []),
    split_string(Conteudo, "\n", "\r", LinhasBrutas),
    parse_linhas_fila(LinhasBrutas, Fila).

%! parse_linhas_fila(+Linhas, -Fila) is det.
parse_linhas_fila([], []).
parse_linhas_fila([Linha | Resto], Fila) :-
    normalize_space(string(Limpa), Linha),
    ( (Limpa == "" ; sub_string(Limpa, 0, 1, _, "#")) ->
        parse_linhas_fila(Resto, Fila)
    ;
        parse_linha_jogador(Limpa, Jogador),
        Fila = [Jogador | SubFila],
        parse_linhas_fila(Resto, SubFila)
    ).

parse_linha_jogador(Linha, Jogador) :-
    split_string(Linha, "|", " \t", Campos),
    ( Campos = [IdS, HabS, PrefS, AltsS, EspS, LatS, GrupoS, RegS] ->
        atom_string(Id, IdS),
        parse_inteiro_ou_atomo(HabS, Hab),
        atom_string(Pref, PrefS),
        parse_alternativas(AltsS, Alts),
        parse_inteiro_ou_atomo(EspS, Esp),
        parse_inteiro_ou_atomo(LatS, Lat),
        atom_string(Grupo, GrupoS),
        atom_string(Reg, RegS),
        Jogador = jogador(Id, Hab, Pref, Alts, Esp, Lat, Grupo, Reg)
    ;
        Jogador = registro_invalido(Linha)
    ).

parse_inteiro_ou_atomo(Str, Valor) :-
    ( number_string(Num, Str), integer(Num) ->
        Valor = Num
    ;
        atom_string(Valor, Str)
    ).

parse_alternativas("-", []) :- !.
parse_alternativas("",  []) :- !.
parse_alternativas(Str, Alts) :-
    split_string(Str, ",", " \t", Partes),
    converter_lista_atomos(Partes, Alts).

converter_lista_atomos([], []).
converter_lista_atomos(["" | Resto], Outros) :- !,
    converter_lista_atomos(Resto, Outros).
converter_lista_atomos([P | Resto], [A | Outros]) :-
    atom_string(A, P),
    converter_lista_atomos(Resto, Outros).

% ======================================================================
% Listagem ordenada dos arquivos testes/*.txt (ordem: n*, l*, i*)
% ======================================================================

%! listar_arquivos_teste(+Pasta, -ParesNomeCaminho) is det.
%  Retorna lista ordenada de caso(NomeAtom, CaminhoCompleto) para cada .txt.
listar_arquivos_teste(Pasta, Ordenados) :-
    directory_files(Pasta, Entradas),
    findall(
        Chave-caso(Nome, Caminho),
        ( member(Arq, Entradas),
          atom_concat(Nome, '.txt', Arq),
          chave_arquivo(Nome, Chave),
          directory_file_path(Pasta, Arq, Caminho)
        ),
        Pares
    ),
    keysort(Pares, ParesOrd),
    extrair_valores(ParesOrd, Ordenados).

chave_arquivo(Nome, faixa(Faixa, Nome)) :-
    atom_chars(Nome, [Primeiro | _]),
    ( Primeiro == 'n' -> Faixa = 0
    ; Primeiro == 'l' -> Faixa = 1
    ; Primeiro == 'i' -> Faixa = 2
    ; Faixa = 3
    ).

extrair_valores([], []).
extrair_valores([_-V | Resto], [V | Outros]) :-
    extrair_valores(Resto, Outros).

% ======================================================================
% Formatacao canonica da saida individual (Secao 7 de testes/casos.md)
% ======================================================================

%! imprimir_resultado(+Resultado) is det.
imprimir_resultado(erro_entrada(Codigo, Mensagem)) :-
    format('status: ERRO_ENTRADA~n'),
    format('codigo: ~w~n', [Codigo]),
    format('mensagem: ~w~n', [Mensagem]).

imprimir_resultado(nenhuma_partida(Motivo, FilaRestante)) :-
    format('status: NENHUMA_PARTIDA~n'),
    format('motivo: ~w~n', [Motivo]),
    formatar_lista_ids(FilaRestante, ListaStr),
    format('fila_restante: ~w~n', [ListaStr]).

imprimir_resultado(partida_formada(ParesA, ParesB, Metricas, FilaRestante)) :-
    Metricas = metricas(DiffHab, _, ForaPref, DeseqAlt, Qualidade,
                        EsperaMin, EsperaMax, EsperaMedia, _, AmpLat),
    formatar_equipe(ParesA, EquipeAStr),
    formatar_equipe(ParesB, EquipeBStr),
    formatar_lista_ids(FilaRestante, ListaStr),
    format('status: PARTIDA_FORMADA~n'),
    format('equipe_a: ~w~n', [EquipeAStr]),
    format('equipe_b: ~w~n', [EquipeBStr]),
    format('diferenca_habilidade: ~w~n', [DiffHab]),
    format('jogadores_fora_preferencia: ~w~n', [ForaPref]),
    format('desequilibrio_alternativas: ~w~n', [DeseqAlt]),
    format('qualidade: ~w~n', [Qualidade]),
    format('espera: {min: ~w, max: ~w, media: ~1f}~n', [EsperaMin, EsperaMax, EsperaMedia]),
    format('amplitude_latencia: ~w~n', [AmpLat]),
    format('fila_restante: ~w~n', [ListaStr]).

formatar_equipe([], '').
formatar_equipe([par(Id, Pos)], Str) :- !,
    format(atom(Str), '(~w, ~w)', [Id, Pos]).
formatar_equipe([par(Id, Pos) | Resto], Str) :-
    formatar_equipe(Resto, Sub),
    format(atom(Str), '(~w, ~w), ~w', [Id, Pos, Sub]).

formatar_lista_ids(Ids, Str) :-
    juntar_com_virgula(Ids, Corpo),
    format(atom(Str), '[~w]', [Corpo]).

juntar_com_virgula([], '').
juntar_com_virgula([X], Str) :- !,
    format(atom(Str), '~w', [X]).
juntar_com_virgula([X | Xs], Str) :-
    juntar_com_virgula(Xs, Sub),
    format(atom(Str), '~w, ~w', [X, Sub]).

% ======================================================================
% Formatacao do relatorio consolidado (-relatorio, igual a Go/Java/Haskell)
% ======================================================================

%! imprimir_relatorio(+CasosResultados) is det.
%  Recebe lista de Nome-Resultado e imprime a tabela consolidada.
imprimir_relatorio(Casos) :-
    imprimir_linha_tabela('caso', 'status', 'detalhe', 'espera'),
    imprimir_linhas_relatorio(Casos, 0, 0, 0, Partidas, SemPartida, Erros),
    Total is Partidas + SemPartida + Erros,
    format('~n~w casos: ~w partidas, ~w sem partida, ~w erros de entrada~n',
           [Total, Partidas, SemPartida, Erros]).

imprimir_linhas_relatorio([], P, N, E, P, N, E).
imprimir_linhas_relatorio([Nome-Res | Resto], P0, N0, E0, PF, NF, EF) :-
    imprimir_caso_relatorio(Nome, Res, DP, DN, DE),
    P1 is P0 + DP,
    N1 is N0 + DN,
    E1 is E0 + DE,
    imprimir_linhas_relatorio(Resto, P1, N1, E1, PF, NF, EF).

imprimir_caso_relatorio(Nome, partida_formada(_, _, Metricas, _), 1, 0, 0) :-
    Metricas = metricas(_, _, _, _, Qualidade, MinE, MaxE, MediaE, _, _),
    format(atom(Det), 'qualidade ~w', [Qualidade]),
    format(atom(Esp), '{min: ~w, max: ~w, media: ~1f}', [MinE, MaxE, MediaE]),
    imprimir_linha_tabela(Nome, 'PARTIDA_FORMADA', Det, Esp).

imprimir_caso_relatorio(Nome, nenhuma_partida(Motivo, _), 0, 1, 0) :-
    imprimir_linha_tabela(Nome, 'NENHUMA_PARTIDA', Motivo, '-').

imprimir_caso_relatorio(Nome, erro_entrada(Codigo, _), 0, 0, 1) :-
    imprimir_linha_tabela(Nome, 'ERRO_ENTRADA', Codigo, '-').

imprimir_linha_tabela(C1, C2, C3, C4) :-
    alinhar_esquerda(6, C1, S1),
    alinhar_esquerda(18, C2, S2),
    alinhar_esquerda(24, C3, S3),
    format('~w ~w ~w ~w~n', [S1, S2, S3, C4]).

alinhar_esquerda(Largura, Texto, Alinhado) :-
    atom_length(Texto, Len),
    Pad is max(0, Largura - Len),
    espacos(Pad, Espacos),
    atom_concat(Texto, Espacos, Alinhado).

espacos(0, '') :- !.
espacos(N, Str) :-
    N > 0,
    N1 is N - 1,
    espacos(N1, Sub),
    atom_concat(' ', Sub, Str).
