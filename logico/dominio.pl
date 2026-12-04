:- module(dominio, [
    posicao_valida/1,
    ordem_posicoes/1,
    parametro/2,
    jogador_id/2,
    jogador_habilidade/2,
    jogador_preferida/2,
    jogador_alternativas/2,
    jogador_espera/2,
    jogador_latencia/2,
    jogador_grupo/2,
    jogador_regiao/2,
    sem_grupo/1,
    tem_grupo/2,
    mesmo_grupo/2,
    posicao_preferida/2,
    aceita_posicao/2,
    usa_alternativa/2,
    posicao_declarada/2
]).

/** <module> Fatos e relacoes fundamentais do dominio de matchmaking competitivo.

Modela o universo fechado de posicoes, os parametros do contrato semantico
e as relacoes basicas entre jogadores, posicoes e grupos por meio de fatos,
unificacao e negacao por falha.
*/

% ----------------------------------------------------------------------
% Fatos: conjunto fechado de posicoes validas (case-sensitive)
% ----------------------------------------------------------------------

posicao_valida('Top').
posicao_valida('Jungle').
posicao_valida('Mid').
posicao_valida('ADC').
posicao_valida('Support').

% Ordem canonica de apresentacao das posicoes em uma equipe.
ordem_posicoes(['Top', 'Jungle', 'Mid', 'ADC', 'Support']).

% ----------------------------------------------------------------------
% Fatos: parametros fixos do contrato semantico (Secao 2 de testes/casos.md)
% ----------------------------------------------------------------------

parametro(jogadores_por_partida, 10).
parametro(jogadores_por_equipe, 5).
parametro(equipes_por_partida, 2).
parametro(limite_base_diferenca, 200).
parametro(bonus_espera_divisor, 4).
parametro(limite_absoluto_diferenca, 400).

% ----------------------------------------------------------------------
% Relacoes projetoras sobre o termo composto jogador/8:
%   jogador(Id, Habilidade, Preferida, Alternativas, Espera, Latencia, Grupo, Regiao)
% ----------------------------------------------------------------------

jogador_id(jogador(Id, _, _, _, _, _, _, _), Id).
jogador_habilidade(jogador(_, Hab, _, _, _, _, _, _), Hab).
jogador_preferida(jogador(_, _, Pref, _, _, _, _, _), Pref).
jogador_alternativas(jogador(_, _, _, Alts, _, _, _, _), Alts).
jogador_espera(jogador(_, _, _, _, Esp, _, _, _), Esp).
jogador_latencia(jogador(_, _, _, _, _, Lat, _, _), Lat).
jogador_grupo(jogador(_, _, _, _, _, _, Grupo, _), Grupo).
jogador_regiao(jogador(_, _, _, _, _, _, _, Regiao), Regiao).

% ----------------------------------------------------------------------
% Relacoes sobre grupos (unificacao + negacao por falha)
% ----------------------------------------------------------------------

sem_grupo('-').
sem_grupo('').

%! tem_grupo(+Jogador, -Grupo) is semidet.
%  Verdadeiro quando Jogador pertence a um grupo nao vazio.
tem_grupo(Jogador, Grupo) :-
    jogador_grupo(Jogador, Grupo),
    \+ sem_grupo(Grupo).

%! mesmo_grupo(+J1, +J2) is semidet.
%  Verdadeiro quando J1 e J2 sao jogadores distintos que compartilham
%  o mesmo identificador de grupo nao vazio (unificacao de Grupo).
mesmo_grupo(J1, J2) :-
    tem_grupo(J1, Grupo),
    tem_grupo(J2, Grupo),
    jogador_id(J1, Id1),
    jogador_id(J2, Id2),
    Id1 \== Id2.

% ----------------------------------------------------------------------
% Relacoes sobre posicoes aceitas, preferidas e alternativas
% ----------------------------------------------------------------------

%! posicao_preferida(?Jogador, ?Posicao) is semidet.
posicao_preferida(Jogador, Posicao) :-
    jogador_preferida(Jogador, Posicao).

%! aceita_posicao(+Jogador, ?Posicao) is nondet.
%  Relacao bidirecional entre um jogador e cada posicao distinta que ele
%  aceita desempenhar (preferida uniao alternativas, sem duplicatas).
aceita_posicao(jogador(_, _, Pref, _, _, _, _, _), Pref).
aceita_posicao(jogador(_, _, Pref, Alts, _, _, _, _), Pos) :-
    sort(Alts, AltsUnicas),
    member(Pos, AltsUnicas),
    Pos \== Pref.

%! usa_alternativa(+Jogador, ?Posicao) is nondet.
%  Verdadeiro quando Jogador aceita Posicao, mas ela nao e sua preferida.
usa_alternativa(Jogador, Pos) :-
    aceita_posicao(Jogador, Pos),
    jogador_preferida(Jogador, Pref),
    Pos \== Pref.

%! posicao_declarada(+Jogador, -Posicao) is nondet.
%  Enumera todas as posicoes declaradas no registro do jogador (usado na
%  validacao de entrada para detectar posicoes desconhecidas).
posicao_declarada(jogador(_, _, Pref, _, _, _, _, _), Pref).
posicao_declarada(jogador(_, _, _, Alts, _, _, _, _), Pos) :-
    member(Pos, Alts).
