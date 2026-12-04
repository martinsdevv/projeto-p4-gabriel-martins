:- module(cenarios, [
    cenario_disponivel/2,
    jogador_cenario/9,
    carregar_cenarios_padrao/0,
    carregar_pasta_cenarios/1,
    fila_cenario/2,
    pode_jogar/3,
    jogaria_alternativa/3,
    parceiros_de_grupo/4,
    jogadores_na_faixa_habilidade/5,
    jogadores_esperando_acima/4,
    composicao_possivel_cenario/3,
    formacao_valida_cenario/3,
    diagnostico_cenario/2,
    cenario_com_erro/3,
    cenario_sem_partida/2,
    cenario_com_partida_otima/4
]).

:- use_module(library(filesex), [directory_file_path/3]).
:- use_module(dominio).
:- use_module(validacao).
:- use_module(matchmaking).
:- use_module(entrada).

:- dynamic cenario_disponivel/2.
:- dynamic jogador_cenario/9.

/** <module> Base de conhecimento carregada dinamicamente a partir dos arquivos .txt em ../testes.

Em vez de duplicar manualmente os 18 casos de teste do contrato, este modulo le
os arquivos oficiais em ../testes/ (n01.txt..n10.txt, l01.txt..l04.txt,
i01.txt..i04.txt) na inicializacao e carrega cada jogador como fato Prolog
jogador_cenario/9 na base de conhecimento, mantendo a pasta testes/ como fonte
unica de verdade.

Tambem registra o cenario sintetico extra l05 (GRUPO_INCOMPATIVEL) para permitir
consultas diretas sobre todos os 4 motivos de NENHUMA_PARTIDA.
*/

% ======================================================================
% Carregamento dinamico dos fatos a partir de ../testes/*.txt
% ======================================================================

:- initialization(carregar_cenarios_padrao).

%! carregar_cenarios_padrao is det.
%  Localiza ../testes relativo a este arquivo e popula a base de fatos.
carregar_cenarios_padrao :-
    pasta_testes_padrao(PastaTestes),
    carregar_pasta_cenarios(PastaTestes),
    registrar_cenario_extra_l05.

pasta_testes_padrao(PastaTestes) :-
    source_file(cenarios:carregar_cenarios_padrao, EsteArquivo),
    file_directory_name(EsteArquivo, DirLogico),
    file_directory_name(DirLogico, RaizRepo),
    directory_file_path(RaizRepo, 'testes', PastaTestes).

%! carregar_pasta_cenarios(+Pasta) is det.
%  Limpa fatos anteriores e carrega todos os arquivos *.txt da Pasta
%  como fatos cenario_disponivel/2 e jogador_cenario/9.
carregar_pasta_cenarios(Pasta) :-
    retractall(cenario_disponivel(_, _)),
    retractall(jogador_cenario(_, _, _, _, _, _, _, _, _)),
    ( exists_directory(Pasta) ->
        listar_arquivos_teste(Pasta, Casos),
        carregar_lista_casos(Casos)
    ;
        true
    ).

carregar_lista_casos([]).
carregar_lista_casos([caso(Nome, Caminho) | Resto]) :-
    descricao_cenario(Nome, Desc),
    assertz(cenario_disponivel(Nome, Desc)),
    ler_fila_arquivo(Caminho, Fila),
    assert_jogadores_cenario(Nome, Fila),
    carregar_lista_casos(Resto).

assert_jogadores_cenario(_, []).
assert_jogadores_cenario(Nome, [jogador(Id, Hab, Pref, Alts, Esp, Lat, Grupo, Reg) | Resto]) :- !,
    assertz(jogador_cenario(Nome, Id, Hab, Pref, Alts, Esp, Lat, Grupo, Reg)),
    assert_jogadores_cenario(Nome, Resto).
assert_jogadores_cenario(Nome, [_ | Resto]) :-
    assert_jogadores_cenario(Nome, Resto).

% Cenario sintetico extra (nao existe em testes/*.txt) para demonstrar o 4o motivo
% de NENHUMA_PARTIDA (GRUPO_INCOMPATIVEL: dois Tops exclusivos no mesmo grupo G3).
registrar_cenario_extra_l05 :-
    ( cenario_disponivel(l05, _) ->
        true
    ;
        assertz(cenario_disponivel(l05, 'Limite extra: restricao de grupo torna composicao impossivel')),
        forall(
            member(
                jogador(Id, Hab, Pref, Alts, Esp, Lat, Grupo, Reg),
                [ jogador(p01, 1500, 'Top',     [], 20, 20, 'G3', 'BR'),
                  jogador(p02, 1500, 'Top',     [], 20, 20, 'G3', 'BR'),
                  jogador(p03, 1500, 'Jungle',  [], 20, 20, '-',  'BR'),
                  jogador(p04, 1500, 'Jungle',  [], 20, 20, '-',  'BR'),
                  jogador(p05, 1500, 'Mid',     [], 20, 20, '-',  'BR'),
                  jogador(p06, 1500, 'Mid',     [], 20, 20, '-',  'BR'),
                  jogador(p07, 1500, 'ADC',     [], 20, 20, '-',  'BR'),
                  jogador(p08, 1500, 'ADC',     [], 20, 20, '-',  'BR'),
                  jogador(p09, 1500, 'Support', [], 20, 20, '-',  'BR'),
                  jogador(p10, 1500, 'Support', [], 20, 20, '-',  'BR')
                ]
            ),
            assertz(jogador_cenario(l05, Id, Hab, Pref, Alts, Esp, Lat, Grupo, Reg))
        )
    ).

descricao_cenario(n01, 'Partida equilibrada com todos nas preferidas') :- !.
descricao_cenario(n02, 'Escolher o menor desequilibrio de habilidade') :- !.
descricao_cenario(n03, 'Uso obrigatorio de uma posicao alternativa') :- !.
descricao_cenario(n04, 'Tempo de espera amplia a tolerancia de habilidade') :- !.
descricao_cenario(n05, 'Grupo permanece na mesma equipe') :- !.
descricao_cenario(n06, 'Fila com 12 jogadores: selecionar o melhor subconjunto') :- !.
descricao_cenario(n07, 'Nao usar alternativa se existe formacao so com preferidas') :- !.
descricao_cenario(n08, 'Distribuir jogadores deslocados entre as duas equipes') :- !.
descricao_cenario(n09, 'Latencia como criterio de qualidade na selecao') :- !.
descricao_cenario(n10, 'Dupla ADC + Support na mesma equipe') :- !.
descricao_cenario(l01, 'Limite: menos de 10 jogadores') :- !.
descricao_cenario(l02, 'Limite: todos aceitam apenas Mid') :- !.
descricao_cenario(l03, 'Limite: diferenca de habilidade acima da tolerancia, espera baixa') :- !.
descricao_cenario(l04, 'Limite: diferenca exatamente igual ao limite, com espera zero') :- !.
descricao_cenario(i01, 'Entrada invalida: identificadores duplicados') :- !.
descricao_cenario(i02, 'Entrada invalida: habilidade negativa') :- !.
descricao_cenario(i03, 'Entrada invalida: posicao desconhecida') :- !.
descricao_cenario(i04, 'Entrada invalida: grupo com mais de 5 jogadores') :- !.
descricao_cenario(Nome, Desc) :-
    format(atom(Desc), 'Cenario carregado de ~w.txt', [Nome]).

% ======================================================================
% Regras relacionais de consulta sobre a base de conhecimento
% ======================================================================

%! fila_cenario(+Cenario, -Fila) is semidet.
%  Constroi a fila ordenada de jogadores a partir dos fatos jogador_cenario/9.
fila_cenario(Cenario, Fila) :-
    cenario_disponivel(Cenario, _),
    findall(
        jogador(Id, Hab, Pref, Alts, Esp, Lat, Grupo, Reg),
        jogador_cenario(Cenario, Id, Hab, Pref, Alts, Esp, Lat, Grupo, Reg),
        Fila
    ).

%! pode_jogar(?Cenario, ?Id, ?Posicao) is nondet.
pode_jogar(Cenario, Id, Posicao) :-
    jogador_cenario(Cenario, Id, Hab, Pref, Alts, Esp, Lat, Grupo, Reg),
    aceita_posicao(jogador(Id, Hab, Pref, Alts, Esp, Lat, Grupo, Reg), Posicao).

%! jogaria_alternativa(?Cenario, ?Id, ?Posicao) is nondet.
jogaria_alternativa(Cenario, Id, Posicao) :-
    jogador_cenario(Cenario, Id, Hab, Pref, Alts, Esp, Lat, Grupo, Reg),
    usa_alternativa(jogador(Id, Hab, Pref, Alts, Esp, Lat, Grupo, Reg), Posicao).

%! parceiros_de_grupo(?Cenario, ?Id1, ?Id2, ?Grupo) is nondet.
parceiros_de_grupo(Cenario, Id1, Id2, Grupo) :-
    jogador_cenario(Cenario, Id1, _, _, _, _, _, Grupo, _),
    \+ sem_grupo(Grupo),
    jogador_cenario(Cenario, Id2, _, _, _, _, _, Grupo, _),
    Id1 @< Id2.

%! jogadores_na_faixa_habilidade(?Cenario, +Min, +Max, -Id, -Hab) is nondet.
jogadores_na_faixa_habilidade(Cenario, Min, Max, Id, Hab) :-
    jogador_cenario(Cenario, Id, Hab, _, _, _, _, _, _),
    Hab >= Min,
    Hab =< Max.

%! jogadores_esperando_acima(?Cenario, +Limiar, -Id, -Espera) is nondet.
jogadores_esperando_acima(Cenario, Limiar, Id, Espera) :-
    jogador_cenario(Cenario, Id, _, _, _, Espera, _, _, _),
    Espera > Limiar.

%! composicao_possivel_cenario(+Cenario, -EquipeA, -EquipeB) is nondet.
composicao_possivel_cenario(Cenario, EquipeA, EquipeB) :-
    fila_cenario(Cenario, Fila),
    entrada_valida(Fila),
    composicao_posicoes(Fila, EquipeA, EquipeB).

%! formacao_valida_cenario(+Cenario, -EquipeA, -EquipeB) is nondet.
formacao_valida_cenario(Cenario, EquipeA, EquipeB) :-
    fila_cenario(Cenario, Fila),
    entrada_valida(Fila),
    formacao_valida(Fila, EquipeA, EquipeB).

%! diagnostico_cenario(+Cenario, -Resultado) is det.
diagnostico_cenario(Cenario, Resultado) :-
    fila_cenario(Cenario, Fila),
    resolver_fila(Fila, Resultado).

%! cenario_com_erro(?Cenario, -Codigo, -Mensagem) is nondet.
cenario_com_erro(Cenario, Codigo, Mensagem) :-
    cenario_disponivel(Cenario, _),
    fila_cenario(Cenario, Fila),
    entrada_invalida(Fila, Codigo, Mensagem).

%! cenario_sem_partida(?Cenario, -Motivo) is nondet.
cenario_sem_partida(Cenario, Motivo) :-
    cenario_disponivel(Cenario, _),
    fila_cenario(Cenario, Fila),
    entrada_valida(Fila),
    motivo_sem_partida(Fila, Motivo).

%! cenario_com_partida_otima(?Cenario, -Qualidade, -DiffHab, -ForaPref) is nondet.
cenario_com_partida_otima(Cenario, Qualidade, DiffHab, ForaPref) :-
    cenario_disponivel(Cenario, _),
    diagnostico_cenario(Cenario, partida_formada(_, _, Metricas, _)),
    Metricas = metricas(DiffHab, _, ForaPref, _, Qualidade, _, _, _, _, _).
