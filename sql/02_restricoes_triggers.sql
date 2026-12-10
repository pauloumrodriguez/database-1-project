BEGIN;

CREATE OR REPLACE FUNCTION r1_verifica_jogo(p_cod_jogo INTEGER)
RETURNS void AS $$
DECLARE
    v_qtd INTEGER;
BEGIN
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
    ELSE
        IF TG_OP IN ('UPDATE', 'DELETE') THEN
            PERFORM r1_verifica_jogo(OLD.cod_jogo);
        END IF;
        IF TG_OP IN ('INSERT', 'UPDATE') THEN
            PERFORM r1_verifica_jogo(NEW.cod_jogo);
        END IF;
    END IF;
    RETURN NULL;
END;
$$ LANGUAGE plpgsql;

CREATE CONSTRAINT TRIGGER tr_r1_jogo
    AFTER INSERT OR UPDATE OF cod_jogo ON jogo
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tg_r1_dois_jogadores();

CREATE CONSTRAINT TRIGGER tr_r1_joga
    AFTER INSERT OR UPDATE OR DELETE ON joga
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tg_r1_dois_jogadores();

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
    ELSE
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

CREATE OR REPLACE FUNCTION r3_verifica_participante(p_num_assoc INTEGER)
RETURNS void AS $$
DECLARE
    v_nome VARCHAR(150);
BEGIN
    SELECT nome_assoc INTO v_nome
      FROM participante WHERE num_assoc = p_num_assoc;

    IF NOT FOUND THEN
        RETURN;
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
    ELSE
        PERFORM r3_verifica_participante(OLD.num_arbitro);
    END IF;
    RETURN NULL;
END;
$$ LANGUAGE plpgsql;

CREATE CONSTRAINT TRIGGER tr_r3_participante
    AFTER INSERT OR UPDATE OF num_assoc ON participante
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

CREATE OR REPLACE FUNCTION tg_r4_lotacao_jogo()
RETURNS trigger AS $$
DECLARE
    v_capacidade INTEGER;
BEGIN
    SELECT capacidade INTO v_capacidade
      FROM salao WHERE id_sal = NEW.id_sal;

    IF FOUND AND NEW.entr_vend > v_capacidade THEN
        RAISE EXCEPTION '[R4] O jogo % vendeu % entradas, mas o salao % comporta apenas %.',
            NEW.cod_jogo, NEW.entr_vend, NEW.id_sal, v_capacidade;
    END IF;
    RETURN NEW;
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
    ELSE
        PERFORM r5_verifica_jogo(OLD.cod_jogo);
    END IF;
    RETURN NULL;
END;
$$ LANGUAGE plpgsql;

CREATE CONSTRAINT TRIGGER tr_r5_jogo
    AFTER INSERT OR UPDATE OF cod_jogo ON jogo
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tg_r5_jogo_com_movimento();

CREATE CONSTRAINT TRIGGER tr_r5_movimento
    AFTER UPDATE OR DELETE ON movimento
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tg_r5_jogo_com_movimento();

ALTER TABLE jogo
    ADD CONSTRAINT uq_jogo_salao_dia UNIQUE (id_sal, ano, mes, dia);

CREATE OR REPLACE FUNCTION tg_bloqueia_truncate()
RETURNS trigger AS $$
BEGIN
    RAISE EXCEPTION '[TRUNCATE] Nao e permitido usar TRUNCATE na tabela %: ele nao dispara os triggers de linha que garantem R1, R3 e R5. Use DELETE.',
        TG_TABLE_NAME;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER tr_sem_truncate_jogo
    BEFORE TRUNCATE ON jogo
    FOR EACH STATEMENT EXECUTE FUNCTION tg_bloqueia_truncate();

CREATE TRIGGER tr_sem_truncate_joga
    BEFORE TRUNCATE ON joga
    FOR EACH STATEMENT EXECUTE FUNCTION tg_bloqueia_truncate();

CREATE TRIGGER tr_sem_truncate_movimento
    BEFORE TRUNCATE ON movimento
    FOR EACH STATEMENT EXECUTE FUNCTION tg_bloqueia_truncate();

COMMIT;
