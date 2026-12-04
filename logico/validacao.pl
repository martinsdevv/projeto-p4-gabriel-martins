:- module(validacao, [
    entrada_invalida/3,
    entrada_valida/1
]).

:- use_module(dominio).

/** <module> Validacao declarativa da fila de entrada segundo a Secao 7.1 do contrato.

Descreve logicamente o que torna uma fila invalida (por meio de unificacao,
backtracking, corte e negacao por falha) e define validade como a ausencia
de qualquer violacao provavel.
*/

%! entrada_valida(+Fila) is semidet.
%  Uma fila e valida se e somente se nao e possivel provar nenhuma violacao
%  (negacao por falha sobre entrada_invalida/3).
entrada_valida(Fila) :-
    \+ entrada_invalida(Fila, _, _).

%! entrada_invalida(+Fila, -Codigo, -Mensagem) is semidet.
%  Relaciona uma fila invalida ao codigo e mensagem descritiva do erro.
%  O corte (!) em cada clausula compromete com a violacao identificada.

entrada_invalida(Fila, 'CAMPO_OBRIGATORIO', Mensagem) :-
    \+ is_list(Fila),
    Mensagem = 'a fila deve ser uma lista de jogadores', !.

entrada_invalida(Fila, 'CAMPO_OBRIGATORIO', Mensagem) :-
    member(Item, Fila),
    campo_obrigatorio_ausente(Item, Mensagem), !.

entrada_invalida(Fila, 'ID_DUPLICADO', Mensagem) :-
    append(_, [J1 | Resto], Fila),
    jogador_id(J1, Id),
    member(J2, Resto),
    jogador_id(J2, Id),
    format(atom(Mensagem), 'identificador repetido na fila: ~w', [Id]), !.

entrada_invalida(Fila, 'HABILIDADE_INVALIDA', Mensagem) :-
    member(J, Fila),
    jogador_id(J, Id),
    jogador_habilidade(J, Hab),
    (\+ integer(Hab) ; Hab < 0),
    format(atom(Mensagem), 'habilidade deve ser maior ou igual a 0 (jogador ~w)', [Id]), !.

entrada_invalida(Fila, 'ESPERA_INVALIDA', Mensagem) :-
    member(J, Fila),
    jogador_id(J, Id),
    jogador_espera(J, Esp),
    (\+ integer(Esp) ; Esp < 0),
    format(atom(Mensagem), 'tempo de espera deve ser maior ou igual a 0 (jogador ~w)', [Id]), !.

entrada_invalida(Fila, 'LATENCIA_INVALIDA', Mensagem) :-
    member(J, Fila),
    jogador_id(J, Id),
    jogador_latencia(J, Lat),
    (\+ integer(Lat) ; Lat < 0),
    format(atom(Mensagem), 'latencia deve ser maior ou igual a 0 (jogador ~w)', [Id]), !.

entrada_invalida(Fila, 'PREFERIDA_AUSENTE', Mensagem) :-
    member(J, Fila),
    jogador_id(J, Id),
    jogador_preferida(J, Pref),
    campo_vazio(Pref),
    format(atom(Mensagem), 'posicao preferida ausente (jogador ~w)', [Id]), !.

entrada_invalida(Fila, 'POSICAO_DESCONHECIDA', Mensagem) :-
    member(J, Fila),
    jogador_id(J, Id),
    posicao_declarada(J, Pos),
    \+ posicao_valida(Pos),
    format(atom(Mensagem), 'posicao nao reconhecida: ~w (jogador ~w)', [Pos, Id]), !.

entrada_invalida(Fila, 'GRUPO_MAIOR_QUE_EQUIPE', Mensagem) :-
    parametro(jogadores_por_equipe, MaxEquipe),
    member(J, Fila),
    tem_grupo(J, Grupo),
    contar_membros_grupo(Fila, Grupo, Tam),
    Tam > MaxEquipe,
    format(
        atom(Mensagem),
        'grupo ~w possui ~w jogadores, acima do tamanho maximo de uma equipe (~w)',
        [Grupo, Tam, MaxEquipe]
    ), !.

% ----------------------------------------------------------------------
% Relacoes auxiliares de validacao
% ----------------------------------------------------------------------

campo_obrigatorio_ausente(Item, 'registro de jogador mal formado ou com campos faltando') :-
    \+ (Item = jogador(_, _, _, _, _, _, _, _)), !.

campo_obrigatorio_ausente(jogador(Id, _, _, _, _, _, _, _), 'identificador do jogador ausente') :-
    campo_vazio(Id), !.

campo_obrigatorio_ausente(jogador(Id, _, _, Alts, _, _, _, _), Mensagem) :-
    \+ is_list(Alts),
    format(atom(Mensagem), 'lista de alternativas invalida (jogador ~w)', [Id]), !.

campo_obrigatorio_ausente(jogador(Id, _, _, _, _, _, _, Regiao), Mensagem) :-
    campo_vazio(Regiao),
    format(atom(Mensagem), 'regiao ausente (jogador ~w)', [Id]), !.

campo_obrigatorio_ausente(jogador(Id, _, _, _, _, _, Grupo, _), Mensagem) :-
    \+ atom(Grupo),
    format(atom(Mensagem), 'campo grupo invalido (jogador ~w)', [Id]), !.

campo_vazio(Valor) :-
    var(Valor), !.
campo_vazio('').
campo_vazio('-').

% Contagem recursiva pura dos membros de um grupo na fila.
contar_membros_grupo([], _, 0).
contar_membros_grupo([J | Resto], Grupo, Total) :-
    tem_grupo(J, Grupo), !,
    contar_membros_grupo(Resto, Grupo, Sub),
    Total is Sub + 1.
contar_membros_grupo([_ | Resto], Grupo, Total) :-
    contar_membros_grupo(Resto, Grupo, Total).
