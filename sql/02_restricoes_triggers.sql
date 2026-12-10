-- ============================================================
-- EACH-USP | Bancos de Dados - Trabalho Semestral 2026
-- EP3 - Campeonato de Xadrez
-- Arquivo 02: restricoes de integridade (R1 a R7)
-- ============================================================
-- Para cada restricao do enunciado, este arquivo traz:
--   (a) a formulacao "ideal" em SQL padrao, com CREATE ASSERTION
--       (Elmasri & Navathe, secao 5.2.1). O PostgreSQL, assim como
--       Oracle e MySQL, NAO implementa CREATE ASSERTION, por isso ela
--       aparece apenas como comentario;
--   (b) a implementacao real no PostgreSQL.
--
-- Escolha do mecanismo, do mais simples para o mais complexo:
--   1. Restricao declarativa (PRIMARY KEY, UNIQUE, CHECK), quando a
--      regra se resolve olhando uma linha ou uma chave: R6, R7 e a
--      parte "no maximo 2" de R1.
--   2. Trigger comum (imediato), quando a regra compara linhas de
--      tabelas diferentes e pode ser verificada no proprio comando:
--      R2 e R4.
--   3. Trigger de restricao DEFERIDO (CREATE CONSTRAINT TRIGGER ...
--      DEFERRABLE INITIALLY DEFERRED), quando a regra exige a
--      EXISTENCIA de outras linhas que so podem ser inseridas depois
--      (cardinalidade minima): R1 ("no minimo 2"), R3 e R5. Nesses
--      casos a verificacao acontece no COMMIT, quando a transacao ja
--      inseriu o jogo, os jogadores e os movimentos.
--
-- Todas as mensagens de erro comecam com a etiqueta da regra ([R1],
-- [R2], ...), o que facilita identificar quem bloqueou a operacao.
-- ============================================================

BEGIN;

-- ============================================================
-- R1. Todo jogo deve ter EXATAMENTE dois jogadores.
-- ============================================================
-- (a) SQL padrao:
--   CREATE ASSERTION r1_dois_jogadores CHECK (NOT EXISTS (
--       SELECT * FROM jogo j
--       WHERE (SELECT COUNT(*) FROM joga g
--              WHERE g.cod_jogo = j.cod_jogo) <> 2));
--
-- (b) PostgreSQL. A regra tem duas metades:
--   * NO MAXIMO 2 -> ja garantido pela parte 2, de forma declarativa:
--       ck_joga_cor      : cor so pode ser 'brancas' ou 'pretas';
--       uq_joga_jogo_cor : cada cor aparece uma vez por jogo;
--     logo, cabem no maximo 2 linhas por jogo em JOGA.
--   * NO MINIMO 2 -> trigger deferido. Um jogo e inserido antes dos
--     seus jogadores (por causa da FK de JOGA), entao a contagem so
--     pode ser cobrada no fim da transacao.

CREATE OR REPLACE FUNCTION r1_verifica_jogo(p_cod_jogo INTEGER)
RETURNS void AS $$
DECLARE
    v_qtd INTEGER;
BEGIN
    -- Se o jogo foi removido na mesma transacao, nao ha o que verificar.
    IF NOT EXISTS (SELECT 1 FROM jogo WHERE cod_jogo = p_cod_jogo) THEN
        RETURN;
    END IF;

    SELECT COUNT(*) INTO v_qtd FROM joga WHERE cod_jogo = p_cod_jogo;

    IF v_qtd <> 2 THEN
        RAISE EXCEPTION '[R1] O jogo % tem % jogador(es); todo jogo deve ter exatamente 2.',
            p_cod_jogo, v_qtd;
    END IF;
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE FUNCTION tg_r1_dois_jogadores()
RETURNS trigger AS $$
BEGIN
    IF TG_TABLE_NAME = 'jogo' THEN
        PERFORM r1_verifica_jogo(NEW.cod_jogo);
    ELSE  -- tabela joga
        IF TG_OP IN ('UPDATE', 'DELETE') THEN
            PERFORM r1_verifica_jogo(OLD.cod_jogo);
        END IF;
        IF TG_OP IN ('INSERT', 'UPDATE') THEN
            PERFORM r1_verifica_jogo(NEW.cod_jogo);
        END IF;
    END IF;
    RETURN NULL;  -- trigger AFTER: o valor de retorno e ignorado
END;
$$ LANGUAGE plpgsql;

-- Novo jogo: no COMMIT ele precisa ter 2 jogadores.
CREATE CONSTRAINT TRIGGER tr_r1_jogo
    AFTER INSERT ON jogo
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tg_r1_dois_jogadores();

-- Remover ou trocar um jogador de jogo nao pode deixar o jogo com 1.
CREATE CONSTRAINT TRIGGER tr_r1_joga
    AFTER INSERT OR UPDATE OR DELETE ON joga
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tg_r1_dois_jogadores();


-- ============================================================
-- R2. Um arbitro nao pode arbitrar jogos de jogadores do mesmo pais.
-- ============================================================
-- (a) SQL padrao:
--   CREATE ASSERTION r2_arbitro_neutro CHECK (NOT EXISTS (
--       SELECT * FROM jogo j
--         JOIN participante a ON a.num_assoc = j.num_arbitro
--         JOIN joga g         ON g.cod_jogo  = j.cod_jogo
--         JOIN participante p ON p.num_assoc = g.num_assoc
--       WHERE a.num_pais = p.num_pais));
--
-- (b) PostgreSQL: triggers imediatos (AFTER ... FOR EACH ROW). A regra
--     envolve 3 tabelas, entao precisa ser verificada sempre que
--     qualquer uma delas mudar de um jeito que possa viola-la:
--       * JOGA: entra/troca um jogador no jogo;
--       * JOGO: troca o arbitro do jogo;
--       * PARTICIPANTE: muda o pais de um jogador ou arbitro.
--     Observacao: em Oracle, um trigger de linha em JOGA que consulta
--     JOGA geraria o erro de "tabela mutante" (ORA-04091). No
--     PostgreSQL, triggers AFTER podem consultar a propria tabela.

CREATE OR REPLACE FUNCTION r2_verifica_jogo(p_cod_jogo INTEGER)
RETURNS void AS $$
DECLARE
    v_jogador VARCHAR(150);
    v_arbitro VARCHAR(150);
    v_pais    VARCHAR(100);
BEGIN
    SELECT pj.nome_assoc, pa.nome_assoc, ps.nome_pais
      INTO v_jogador, v_arbitro, v_pais
      FROM jogo j
      JOIN participante pa ON pa.num_assoc = j.num_arbitro
      JOIN joga g          ON g.cod_jogo   = j.cod_jogo
      JOIN participante pj ON pj.num_assoc = g.num_assoc
      JOIN pais ps         ON ps.num_pais  = pa.num_pais
     WHERE j.cod_jogo = p_cod_jogo
       AND pj.num_pais = pa.num_pais
     LIMIT 1;

    IF FOUND THEN
        RAISE EXCEPTION '[R2] No jogo %, o arbitro % e o jogador % sao do mesmo pais (%).',
            p_cod_jogo, v_arbitro, v_jogador, v_pais;
    END IF;
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE FUNCTION tg_r2_arbitro_neutro()
RETURNS trigger AS $$
DECLARE
    v_cod INTEGER;
BEGIN
    IF TG_TABLE_NAME IN ('joga', 'jogo') THEN
        PERFORM r2_verifica_jogo(NEW.cod_jogo);
    ELSE  -- participante mudou de pais: reverifica todos os jogos dele
        FOR v_cod IN
            SELECT cod_jogo FROM jogo WHERE num_arbitro = NEW.num_assoc
            UNION
            SELECT cod_jogo FROM joga WHERE num_assoc = NEW.num_assoc
        LOOP
            PERFORM r2_verifica_jogo(v_cod);
        END LOOP;
    END IF;
    RETURN NULL;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER tr_r2_joga
    AFTER INSERT OR UPDATE ON joga
    FOR EACH ROW EXECUTE FUNCTION tg_r2_arbitro_neutro();

CREATE TRIGGER tr_r2_jogo
    AFTER UPDATE OF num_arbitro ON jogo
    FOR EACH ROW EXECUTE FUNCTION tg_r2_arbitro_neutro();

CREATE TRIGGER tr_r2_participante
    AFTER UPDATE OF num_pais ON participante
    FOR EACH ROW EXECUTE FUNCTION tg_r2_arbitro_neutro();


-- ============================================================
-- R3. Todo participante (arbitro ou jogador) participa de pelo menos
--     um jogo.
-- ============================================================
-- (a) SQL padrao:
--   CREATE ASSERTION r3_participa_de_jogo CHECK (NOT EXISTS (
--       SELECT * FROM participante p
--       WHERE NOT EXISTS (SELECT * FROM joga g
--                         WHERE g.num_assoc = p.num_assoc)
--         AND NOT EXISTS (SELECT * FROM jogo j
--                         WHERE j.num_arbitro = p.num_assoc)));
--
-- (b) PostgreSQL: trigger deferido. E uma cardinalidade minima, e ha
--     um "ovo e galinha": o participante precisa existir antes do jogo
--     (FKs de JOGO e JOGA), mas so e valido se tiver um jogo. Por isso
--     a verificacao fica para o COMMIT. Eventos que podem violar:
--       * inserir um participante novo;
--       * remover/trocar o jogador de uma linha de JOGA;
--       * remover um jogo ou trocar o seu arbitro.

CREATE OR REPLACE FUNCTION r3_verifica_participante(p_num_assoc INTEGER)
RETURNS void AS $$
DECLARE
    v_nome VARCHAR(150);
BEGIN
    SELECT nome_assoc INTO v_nome
      FROM participante WHERE num_assoc = p_num_assoc;

    IF NOT FOUND THEN
        RETURN;  -- participante removido na mesma transacao
    END IF;

    IF NOT EXISTS (SELECT 1 FROM joga WHERE num_assoc = p_num_assoc)
       AND NOT EXISTS (SELECT 1 FROM jogo WHERE num_arbitro = p_num_assoc) THEN
        RAISE EXCEPTION '[R3] O participante % (%) nao participa de nenhum jogo, nem como jogador nem como arbitro.',
            p_num_assoc, v_nome;
    END IF;
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE FUNCTION tg_r3_participa_de_jogo()
RETURNS trigger AS $$
BEGIN
    IF TG_TABLE_NAME = 'participante' THEN
        PERFORM r3_verifica_participante(NEW.num_assoc);
    ELSIF TG_TABLE_NAME = 'joga' THEN
        PERFORM r3_verifica_participante(OLD.num_assoc);
    ELSE  -- jogo
        PERFORM r3_verifica_participante(OLD.num_arbitro);
    END IF;
    RETURN NULL;
END;
$$ LANGUAGE plpgsql;

CREATE CONSTRAINT TRIGGER tr_r3_participante
    AFTER INSERT ON participante
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tg_r3_participa_de_jogo();

CREATE CONSTRAINT TRIGGER tr_r3_joga
    AFTER UPDATE OR DELETE ON joga
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tg_r3_participa_de_jogo();

CREATE CONSTRAINT TRIGGER tr_r3_jogo
    AFTER UPDATE OF num_arbitro OR DELETE ON jogo
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tg_r3_participa_de_jogo();


-- ============================================================
-- R4. O numero de entradas vendidas nao pode passar da capacidade do
--     salao onde o jogo acontece.
-- ============================================================
-- (a) SQL padrao:
--   CREATE ASSERTION r4_lotacao CHECK (NOT EXISTS (
--       SELECT * FROM jogo j JOIN salao s ON s.id_sal = j.id_sal
--       WHERE j.entr_vend > s.capacidade));
--
-- (b) PostgreSQL: um CHECK nao pode consultar outra tabela, entao usamos
--     triggers BEFORE (imediatos). Dois lados podem violar a regra:
--       * JOGO: vender mais entradas ou mudar o jogo de salao;
--       * SALAO: diminuir a capacidade abaixo do que ja foi vendido.

CREATE OR REPLACE FUNCTION tg_r4_lotacao_jogo()
RETURNS trigger AS $$
DECLARE
    v_capacidade INTEGER;
BEGIN
    SELECT capacidade INTO v_capacidade
      FROM salao WHERE id_sal = NEW.id_sal;

    -- Salao inexistente: deixa a FK de jogo.id_sal acusar o erro.
    IF FOUND AND NEW.entr_vend > v_capacidade THEN
        RAISE EXCEPTION '[R4] O jogo % vendeu % entradas, mas o salao % comporta apenas %.',
            NEW.cod_jogo, NEW.entr_vend, NEW.id_sal, v_capacidade;
    END IF;
    RETURN NEW;  -- trigger BEFORE: devolve a linha para seguir com o comando
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE FUNCTION tg_r4_lotacao_salao()
RETURNS trigger AS $$
DECLARE
    v_cod_jogo  INTEGER;
    v_entr_vend INTEGER;
BEGIN
    SELECT cod_jogo, entr_vend INTO v_cod_jogo, v_entr_vend
      FROM jogo
     WHERE id_sal = NEW.id_sal AND entr_vend > NEW.capacidade
     ORDER BY entr_vend DESC
     LIMIT 1;

    IF FOUND THEN
        RAISE EXCEPTION '[R4] O salao % nao pode ter capacidade %: o jogo % ja vendeu % entradas.',
            NEW.id_sal, NEW.capacidade, v_cod_jogo, v_entr_vend;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER tr_r4_jogo
    BEFORE INSERT OR UPDATE OF entr_vend, id_sal ON jogo
    FOR EACH ROW EXECUTE FUNCTION tg_r4_lotacao_jogo();

CREATE TRIGGER tr_r4_salao
    BEFORE UPDATE OF capacidade ON salao
    FOR EACH ROW EXECUTE FUNCTION tg_r4_lotacao_salao();


-- ============================================================
-- R5. Todo jogo deve ter pelo menos um movimento.
-- ============================================================
-- (a) SQL padrao:
--   CREATE ASSERTION r5_jogo_com_movimento CHECK (NOT EXISTS (
--       SELECT * FROM jogo j
--       WHERE NOT EXISTS (SELECT * FROM movimento m
--                         WHERE m.cod_jogo = j.cod_jogo)));
--
-- (b) PostgreSQL: mesma ideia de R1 (cardinalidade minima). MOVIMENTO e
--     entidade fraca de JOGO, entao o jogo sempre nasce antes dos seus
--     movimentos; a cobranca fica para o COMMIT.

CREATE OR REPLACE FUNCTION r5_verifica_jogo(p_cod_jogo INTEGER)
RETURNS void AS $$
BEGIN
    IF EXISTS (SELECT 1 FROM jogo WHERE cod_jogo = p_cod_jogo)
       AND NOT EXISTS (SELECT 1 FROM movimento WHERE cod_jogo = p_cod_jogo) THEN
        RAISE EXCEPTION '[R5] O jogo % nao tem nenhum movimento registrado.', p_cod_jogo;
    END IF;
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE FUNCTION tg_r5_jogo_com_movimento()
RETURNS trigger AS $$
BEGIN
    IF TG_TABLE_NAME = 'jogo' THEN
        PERFORM r5_verifica_jogo(NEW.cod_jogo);
    ELSE  -- movimento removido ou transferido para outro jogo
        PERFORM r5_verifica_jogo(OLD.cod_jogo);
    END IF;
    RETURN NULL;
END;
$$ LANGUAGE plpgsql;

CREATE CONSTRAINT TRIGGER tr_r5_jogo
    AFTER INSERT ON jogo
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tg_r5_jogo_com_movimento();

CREATE CONSTRAINT TRIGGER tr_r5_movimento
    AFTER UPDATE OR DELETE ON movimento
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tg_r5_jogo_com_movimento();


-- ============================================================
-- R6. Um jogador nao pode jogar contra si mesmo.
-- ============================================================
-- (a) SQL padrao:
--   CREATE ASSERTION r6_sem_autojogo CHECK (NOT EXISTS (
--       SELECT * FROM joga g1 JOIN joga g2
--         ON g1.cod_jogo = g2.cod_jogo
--        AND g1.num_assoc = g2.num_assoc
--        AND g1.cor <> g2.cor));
--
-- (b) PostgreSQL: JA GARANTIDO pela chave primaria de JOGA, criada na
--     parte 2: pk_joga = (cod_jogo, num_assoc). Para um jogador jogar
--     contra si mesmo, o par (jogo, jogador) teria de aparecer duas
--     vezes em JOGA (uma com brancas e outra com pretas), e a PK nao
--     deixa. Nao e preciso trigger: a restricao declarativa e mais
--     simples, mais rapida e nao pode ser "esquecida" por nenhum
--     caminho de escrita.


-- ============================================================
-- R7. Em um salao so pode acontecer um jogo por dia.
-- ============================================================
-- (a) SQL padrao:
--   CREATE ASSERTION r7_um_jogo_por_dia CHECK (NOT EXISTS (
--       SELECT id_sal, ano, mes, dia FROM jogo
--       GROUP BY id_sal, ano, mes, dia HAVING COUNT(*) > 1));
--
-- (b) PostgreSQL: restricao declarativa UNIQUE. A combinacao
--     (salao, data) passa a ser uma chave candidata de JOGO.
--     (O enunciado diz "sala"; no modelo, a sala e o SALAO.)

ALTER TABLE jogo
    ADD CONSTRAINT uq_jogo_salao_dia UNIQUE (id_sal, ano, mes, dia);

COMMIT;
