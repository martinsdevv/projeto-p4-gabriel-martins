:- module(main, [
    executar_cenario/1,
    executar_todos_cenarios/0,
    executar_arquivo/1,
    executar_relatorio/1,
    main_cli/0,
    ajuda_repl/0
]).

:- use_module(library(lists)).
:- reexport([
    dominio,
    validacao,
    matchmaking,
    cenarios,
    entrada
]).

/** <module> Ponto de entrada CLI e interativo da implementacao logica (Etapa 07).

Segue a mesma convencao de CLI das implementacoes imperativa, OO e funcional:
  - Arquivo unico:  .\rodar.bat ..\testes\n01.txt
  - Relatorio:      .\rodar.bat -relatorio ..\testes
  - Entrada invalida termina com codigo 1; partida formada ou nenhuma partida com codigo 0.

Tambem oferece atalhos para a apresentacao do paradigma logico:
  - Suite de testes:  .\rodar.bat testes
  - 12 consultas:     .\rodar.bat consultas
  - REPL interativo:  .\rodar.bat repl
*/

%! main_cli is det.
%  Trata argumentos de linha de comando recebidos via swipl -- <args>.
main_cli :-
    current_prolog_flag(argv, Args),
    tratar_args(Args).

tratar_args(['-relatorio']) :- !,
    executar_relatorio('../testes'),
    halt(0).

tratar_args(['-relatorio', Pasta]) :- !,
    executar_relatorio(Pasta),
    halt(0).

tratar_args(['-relatorio' | _]) :- !,
    format(user_error, 'uso: logico -relatorio [pasta]~n', []),
    halt(2).

tratar_args([Caminho]) :-
    exists_directory(Caminho), !,
    executar_relatorio(Caminho),
    halt(0).

tratar_args([Caminho]) :-
    exists_file(Caminho), !,
    ler_fila_arquivo(Caminho, Fila),
    resolver_fila(Fila, Resultado),
    imprimir_resultado(Resultado),
    ( Resultado = erro_entrada(_, _) -> halt(1) ; halt(0) ).

tratar_args([Outro]) :- !,
    format(user_error, 'arquivo ou pasta nao encontrado: ~w~n', [Outro]),
    halt(2).

tratar_args(_) :-
    format(user_error, 'uso: logico [arquivo.txt | -relatorio pasta]~n', []),
    halt(2).

%! executar_relatorio(+Pasta) is det.
%  Processa todos os arquivos *.txt da Pasta e imprime a tabela consolidada.
executar_relatorio(Pasta) :-
    ( exists_directory(Pasta) ->
        listar_arquivos_teste(Pasta, Casos),
        ( Casos == [] ->
            format(user_error, 'nenhum caso em ~w~n', [Pasta]),
            halt(2)
        ;
            resolver_lista_casos(Casos, Resultados),
            imprimir_relatorio(Resultados)
        )
    ;
        format(user_error, 'pasta nao encontrada: ~w~n', [Pasta]),
        halt(2)
    ).

resolver_lista_casos([], []).
resolver_lista_casos([caso(Nome, Caminho) | Resto], [Nome-Resultado | Outros]) :-
    ler_fila_arquivo(Caminho, Fila),
    resolver_fila(Fila, Resultado),
    resolver_lista_casos(Resto, Outros).

%! executar_arquivo(+Caminho) is det.
executar_arquivo(Caminho) :-
    ler_fila_arquivo(Caminho, Fila),
    resolver_fila(Fila, Resultado),
    imprimir_resultado(Resultado).

%! executar_cenario(+Cenario) is det.
executar_cenario(Cenario) :-
    cenario_disponivel(Cenario, Desc), !,
    format('=== Cenario ~w: ~w ===~n', [Cenario, Desc]),
    diagnostico_cenario(Cenario, Resultado),
    imprimir_resultado(Resultado).
executar_cenario(Cenario) :-
    format('Cenario desconhecido: ~w~n', [Cenario]).

%! executar_todos_cenarios is det.
executar_todos_cenarios :-
    forall(
        cenario_disponivel(Cenario, _),
        ( executar_cenario(Cenario), nl )
    ).

%! ajuda_repl is det.
%  Exibe um guia rapido de consultas ao abrir o modo interativo.
ajuda_repl :-
    format('~n============================================================~n'),
    format('  Matchmaking Competitivo - REPL Prolog [P4-ETAPA-07]~n'),
    format('  Fatos carregados automaticamente de ../testes/*.txt~n'),
    format('============================================================~n'),
    format('Exemplos de consultas (use ; para backtracking, halt. para sair):~n'),
    format('  ?- pode_jogar(n03, Id, ''Top'').~n'),
    format('  ?- pode_jogar(n10, p04, ''Top'').~n'),
    format('  ?- parceiros_de_grupo(C, J1, J2, G).~n'),
    format('  ?- cenario_com_erro(C, Codigo, Msg).~n'),
    format('  ?- cenario_sem_partida(C, Motivo).~n'),
    format('  ?- formacao_valida_cenario(n01, A, B).~n'),
    format('  ?- executar_relatorio(''../testes'').~n~n').
