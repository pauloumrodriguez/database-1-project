-- ============================================================
-- EACH-USP | Bancos de Dados - Trabalho Semestral 2026
-- EP3 - Campeonato de Xadrez
-- Arquivo 04: consultas
-- ============================================================
-- Parametros de entrada (o programa Java pede esses valores no menu;
-- aqui eles aparecem como literais marcados com "<- X" e "<- Y", para
-- o arquivo rodar igual no psql e no Query Tool do pgAdmin):
--   X = pais dos jogadores na consulta 2 (aqui: 'Brasil')
--   Y = trecho do nome do hotel na consulta 5 (aqui: '' = todos)
-- As consultas 1, 3 e 4 nao dependem de parametro.
--
-- Os resultados esperados com os dados do arquivo 03 estao
-- anotados antes de cada consulta.
-- ============================================================

-- ------------------------------------------------------------
-- CONSULTA 1. Qual foi o hotel onde mais jogos foram realizados e
-- quantos foram?
-- ------------------------------------------------------------
-- O jogo nao guarda o hotel diretamente: o caminho e
-- JOGO -> SALAO -> HOTEL. Agrupa por hotel e fica com o(s) de maior
-- contagem. Comparar com o MAX (em vez de usar LIMIT 1) devolve
-- todos os hoteis em caso de empate.
-- Esperado: Hotel Paulista Palace, 5 jogos.
WITH jogos_por_hotel AS (
    SELECT s.nome_hotel, COUNT(*) AS qtd_jogos
      FROM jogo j
      JOIN salao s ON s.id_sal = j.id_sal
     GROUP BY s.nome_hotel
)
SELECT nome_hotel AS hotel, qtd_jogos
  FROM jogos_por_hotel
 WHERE qtd_jogos = (SELECT MAX(qtd_jogos) FROM jogos_por_hotel)
 ORDER BY hotel;

-- ------------------------------------------------------------
-- CONSULTA 2. Quais arbitros (nome e pais) arbitraram jogos para
-- jogadores do pais X (Brasil)?
-- ------------------------------------------------------------
-- PARTICIPANTE aparece duas vezes, com papeis diferentes: uma como
-- arbitro (via jogo.num_arbitro) e outra como jogador (via joga).
-- DISTINCT porque o mesmo arbitro pode ter apitado varios jogos
-- de brasileiros.
-- Esperado: Elena Petrova (Rússia), Javier Ortega (Espanha),
-- Mei Lin (China). Carlos Pereira e brasileiro e, por R2, nunca
-- arbitra brasileiros.
SELECT DISTINCT pa.nome_assoc AS arbitro,
                psa.nome_pais AS pais_arbitro
  FROM jogo j
  JOIN participante pa  ON pa.num_assoc  = j.num_arbitro
  JOIN pais psa         ON psa.num_pais  = pa.num_pais
  JOIN joga g           ON g.cod_jogo    = j.cod_jogo
  JOIN participante pj  ON pj.num_assoc  = g.num_assoc
  JOIN pais psj         ON psj.num_pais  = pj.num_pais
 WHERE LOWER(psj.nome_pais) = LOWER('Brasil')   -- <- X
 ORDER BY arbitro;

-- ------------------------------------------------------------
-- CONSULTA 3. Quais jogadores jogaram SOMENTE em jogos localizados
-- em hoteis onde estavam acomodados?
-- ------------------------------------------------------------
-- E uma DIVISAO relacional, escrita com NOT EXISTS duplo:
--   "jogadores para os quais NAO EXISTE jogo deles que NAO esteja
--    num hotel onde estavam hospedados na data do jogo".
-- "Estavam acomodados" foi interpretado com a data: o jogo precisa
-- cair entre data_entrada e data_saida de uma estadia naquele hotel.
-- O primeiro EXISTS exige pelo menos um jogo (sem ele, quem nunca
-- jogou entraria "por vacuidade").
-- Esperado: Arjun Mehta, Hans Becker, Ingrid Solberg, Pierre Lefèvre,
-- Rafael Moreira, Sofía Herrera.
SELECT p.nome_assoc AS jogador,
       ps.nome_pais AS pais
  FROM jogador jd
  JOIN participante p ON p.num_assoc = jd.num_assoc
  JOIN pais ps        ON ps.num_pais = p.num_pais
 WHERE EXISTS (SELECT 1 FROM joga g WHERE g.num_assoc = jd.num_assoc)
   AND NOT EXISTS (
        SELECT 1
          FROM joga g
          JOIN jogo j  ON j.cod_jogo = g.cod_jogo
          JOIN salao s ON s.id_sal   = j.id_sal
         WHERE g.num_assoc = jd.num_assoc
           AND NOT EXISTS (
                SELECT 1
                  FROM acomoda a
                 WHERE a.num_assoc  = jd.num_assoc
                   AND a.nome_hotel = s.nome_hotel
                   AND make_date(j.ano, j.mes, j.dia)
                       BETWEEN a.data_entrada AND a.data_saida))
 ORDER BY jogador;

-- ------------------------------------------------------------
-- CONSULTA 4. Nomes dos participantes que ja foram jogadores E
-- arbitros, analisando todos os campeonatos.
-- ------------------------------------------------------------
-- Os papeis de cada pessoa vem de duas fontes: o historico
-- (participacao_campeonato) e o papel no campeonato atual
-- (participante.tipo). INTERSECT fica com quem aparece nos dois
-- conjuntos.
-- Esperado: Arjun Mehta, Carlos Pereira, Elena Petrova.
WITH papeis AS (
    SELECT num_assoc, tipo_part AS papel FROM participacao_campeonato
    UNION
    SELECT num_assoc, tipo FROM participante
)
SELECT p.nome_assoc AS participante,
       ps.nome_pais AS pais,
       p.tipo       AS papel_no_campeonato_atual
  FROM participante p
  JOIN pais ps ON ps.num_pais = p.num_pais
 WHERE p.num_assoc IN (
        SELECT num_assoc FROM papeis WHERE papel = 'jogador'
        INTERSECT
        SELECT num_assoc FROM papeis WHERE papel = 'arbitro')
 ORDER BY participante;

-- ------------------------------------------------------------
-- CONSULTA 5. Programacao dos jogos por hotel, ordenada por data e
-- nome do salao, com jogadores (nome, pais, cor) e arbitro (nome,
-- pais). Filtro opcional Y: trecho do nome do hotel.
-- ------------------------------------------------------------
-- JOGA entra duas vezes: uma filtrando a cor 'brancas' e outra
-- 'pretas'. Assim cada jogo vira UMA linha, com a cor indicada pela
-- coluna. R1 garante que as duas linhas existem.
-- Esperado (sem filtro): 12 linhas; Ibirapuera (3 jogos), Jardins
-- (4 jogos) e Paulista (5 jogos), cada bloco em ordem de data e
-- depois de nome do salao (ex.: em 11/11 no Paulista, Diamante vem
-- antes de Esmeralda).
SELECT s.nome_hotel                                      AS hotel,
       to_char(make_date(j.ano, j.mes, j.dia), 'DD/MM/YYYY') AS data,
       s.nome_sal                                        AS salao,
       j.cod_jogo                                        AS jogo,
       pb.nome_assoc || ' (' || psb.nome_pais || ')'     AS jogador_brancas,
       pp.nome_assoc || ' (' || psp.nome_pais || ')'     AS jogador_pretas,
       pa.nome_assoc || ' (' || psa.nome_pais || ')'     AS arbitro
  FROM jogo j
  JOIN salao s         ON s.id_sal    = j.id_sal
  JOIN joga gb         ON gb.cod_jogo = j.cod_jogo AND gb.cor = 'brancas'
  JOIN participante pb ON pb.num_assoc = gb.num_assoc
  JOIN pais psb        ON psb.num_pais = pb.num_pais
  JOIN joga gp         ON gp.cod_jogo = j.cod_jogo AND gp.cor = 'pretas'
  JOIN participante pp ON pp.num_assoc = gp.num_assoc
  JOIN pais psp        ON psp.num_pais = pp.num_pais
  JOIN participante pa ON pa.num_assoc = j.num_arbitro
  JOIN pais psa        ON psa.num_pais = pa.num_pais
 WHERE s.nome_hotel ILIKE '%' || '' || '%'      -- <- Y ('' = todos)
 ORDER BY s.nome_hotel, make_date(j.ano, j.mes, j.dia), s.nome_sal;
