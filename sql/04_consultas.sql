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

SELECT DISTINCT pa.nome_assoc AS arbitro,
                psa.nome_pais AS pais_arbitro
  FROM jogo j
  JOIN participante pa  ON pa.num_assoc  = j.num_arbitro
  JOIN pais psa         ON psa.num_pais  = pa.num_pais
  JOIN joga g           ON g.cod_jogo    = j.cod_jogo
  JOIN participante pj  ON pj.num_assoc  = g.num_assoc
  JOIN pais psj         ON psj.num_pais  = pj.num_pais
 WHERE LOWER(psj.nome_pais) = LOWER('Brasil')
 ORDER BY arbitro;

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
 WHERE s.nome_hotel ILIKE '%' || '' || '%'
   AND make_date(j.ano, j.mes, j.dia) =
       COALESCE(CAST(NULL AS DATE),
                make_date(j.ano, j.mes, j.dia))
 ORDER BY s.nome_hotel, make_date(j.ano, j.mes, j.dia), s.nome_sal;
