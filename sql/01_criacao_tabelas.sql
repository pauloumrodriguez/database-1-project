-- ============================================================
-- EACH-USP | Bancos de Dados - Trabalho Semestral 2026
-- EP3 - Campeonato de Xadrez
-- Arquivo 01: criacao das tabelas (PostgreSQL)
-- ============================================================
-- Base: script da parte 2 (XadrezEP2.sql). As mudancas feitas
-- para a parte 3 estao marcadas com [EP3]:
--   * salao ganhou o atributo nome_sal, pedido pela consulta 5
--     ("ordenados por data e nome do salao");
--   * algumas restricoes ganharam nome explicito (pk_joga,
--     uq_joga_jogo_cor), para que as mensagens de erro e os
--     testes indiquem qual regra bloqueou a operacao.
-- As demais restricoes da parte 3 estao no arquivo 02.
-- ============================================================

SET client_min_messages = warning;  -- esconde avisos do DROP IF EXISTS

BEGIN;

-- Permite rodar o script mais de uma vez no mesmo banco.
DROP TABLE IF EXISTS participacao_campeonato, movimento, joga, acomoda,
                     jogo, salao_meio, salao, hotel, arbitro, jogador,
                     participante, pais CASCADE;

-- 1. Entidade PAIS
CREATE TABLE pais (
    num_pais INTEGER PRIMARY KEY CHECK (num_pais > 0),
    nome_pais VARCHAR(100) NOT NULL UNIQUE,
    num_clubes INTEGER NOT NULL CHECK (num_clubes >= 0)
);

-- 2. Entidade PARTICIPANTE (superclasse)
CREATE TABLE participante (
    num_assoc INTEGER PRIMARY KEY,
    nome_assoc VARCHAR(150) NOT NULL,
    endereco VARCHAR(250) NOT NULL,
    tel_contato VARCHAR(30) NOT NULL,
    num_pais INTEGER NOT NULL,
    tipo VARCHAR(10) NOT NULL CHECK (tipo IN ('jogador', 'arbitro')),
    FOREIGN KEY (num_pais) REFERENCES pais(num_pais),
    CONSTRAINT uq_participante_tipo UNIQUE (num_assoc, tipo)
);

-- 3. Subclasse JOGADOR
CREATE TABLE jogador (
    num_assoc INTEGER PRIMARY KEY,
    nivel INTEGER NOT NULL CHECK (nivel BETWEEN 1 AND 10),
    tipo VARCHAR(10) NOT NULL DEFAULT 'jogador' CHECK (tipo = 'jogador'),
    FOREIGN KEY (num_assoc) REFERENCES participante(num_assoc),
    CONSTRAINT fk_jogador_tipo
        FOREIGN KEY (num_assoc, tipo)
        REFERENCES participante(num_assoc, tipo)
);

-- 4. Subclasse ARBITRO
CREATE TABLE arbitro (
    num_assoc INTEGER PRIMARY KEY,
    tipo VARCHAR(10) NOT NULL DEFAULT 'arbitro' CHECK (tipo = 'arbitro'),
    FOREIGN KEY (num_assoc) REFERENCES participante(num_assoc),
    CONSTRAINT fk_arbitro_tipo
        FOREIGN KEY (num_assoc, tipo)
        REFERENCES participante(num_assoc, tipo)
);

-- 5. Entidade HOTEL
CREATE TABLE hotel (
    nome_hotel VARCHAR(150) PRIMARY KEY,
    endereco VARCHAR(250) NOT NULL,
    telefone VARCHAR(30) NOT NULL
);

-- 6. Entidade SALAO e relacionamento 1:N com HOTEL
--    [EP3] nome_sal: nome do salao, usado na consulta 5.
--    Dois saloes do mesmo hotel nao podem ter o mesmo nome.
CREATE TABLE salao (
    id_sal INTEGER PRIMARY KEY,
    nome_sal VARCHAR(100) NOT NULL,
    capacidade INTEGER NOT NULL CHECK (capacidade > 0),
    nome_hotel VARCHAR(150) NOT NULL,
    FOREIGN KEY (nome_hotel) REFERENCES hotel(nome_hotel),
    CONSTRAINT uq_salao_nome_no_hotel UNIQUE (nome_hotel, nome_sal)
);

-- 7. Atributo multivalorado MEIOS de SALAO
CREATE TABLE salao_meio (
    id_sal INTEGER NOT NULL,
    meio VARCHAR(80) NOT NULL,
    PRIMARY KEY (id_sal, meio),
    FOREIGN KEY (id_sal) REFERENCES salao(id_sal)
);

-- 8. Entidade JOGO; JORNADA e atributo composto (ano, mes, dia)
--    e ENTR_VEND foi transferido do relacionamento ACONTECE.
CREATE TABLE jogo (
    cod_jogo INTEGER PRIMARY KEY CHECK (cod_jogo > 0),
    ano INTEGER NOT NULL CHECK (ano BETWEEN 1 AND 9999),
    mes INTEGER NOT NULL CHECK (mes BETWEEN 1 AND 12),
    dia INTEGER NOT NULL CHECK (dia BETWEEN 1 AND 31),
    CONSTRAINT ck_jogo_data_calendario CHECK (
        dia <= CASE
            WHEN mes = 2 AND
                 (ano % 400 = 0 OR (ano % 4 = 0 AND ano % 100 <> 0)) THEN 29
            WHEN mes = 2 THEN 28
            WHEN mes IN (4, 6, 9, 11) THEN 30
            ELSE 31
        END
    ),
    id_sal INTEGER NOT NULL,
    num_arbitro INTEGER NOT NULL,
    entr_vend INTEGER NOT NULL CHECK (entr_vend >= 0),
    FOREIGN KEY (id_sal) REFERENCES salao(id_sal),
    FOREIGN KEY (num_arbitro) REFERENCES arbitro(num_assoc)
);

-- 9. Relacionamento N:N ACOMODA
--    DATA_ENTRADA diferencia estadias do mesmo participante no mesmo hotel.
CREATE TABLE acomoda (
    num_assoc INTEGER NOT NULL,
    nome_hotel VARCHAR(150) NOT NULL,
    data_entrada DATE NOT NULL,
    data_saida DATE NOT NULL,
    PRIMARY KEY (num_assoc, nome_hotel, data_entrada),
    FOREIGN KEY (num_assoc) REFERENCES participante(num_assoc),
    FOREIGN KEY (nome_hotel) REFERENCES hotel(nome_hotel),
    CHECK (data_saida >= data_entrada)
);

-- 10. Relacionamento N:N JOGA e seu atributo COR
--     [EP3] restricoes nomeadas. Elas ja respondem a parte declarativa
--     das restricoes R1 (no maximo 2 jogadores) e R6 (jogador nao joga
--     contra si mesmo); ver arquivo 02.
CREATE TABLE joga (
    cod_jogo INTEGER NOT NULL,
    num_assoc INTEGER NOT NULL,
    cor VARCHAR(10) NOT NULL,
    CONSTRAINT pk_joga PRIMARY KEY (cod_jogo, num_assoc),
    FOREIGN KEY (cod_jogo) REFERENCES jogo(cod_jogo),
    FOREIGN KEY (num_assoc) REFERENCES jogador(num_assoc),
    CONSTRAINT ck_joga_cor CHECK (cor IN ('brancas', 'pretas')),
    CONSTRAINT uq_joga_jogo_cor UNIQUE (cod_jogo, cor)
);

-- 11. Entidade fraca MOVIMENTO, identificada dentro de JOGO
CREATE TABLE movimento (
    cod_jogo INTEGER NOT NULL,
    id_mov INTEGER NOT NULL,
    jogada VARCHAR(100) NOT NULL,
    comentario TEXT NOT NULL,
    PRIMARY KEY (cod_jogo, id_mov),
    FOREIGN KEY (cod_jogo) REFERENCES jogo(cod_jogo),
    CHECK (id_mov > 0)
);

-- 12. Atributo composto multivalorado CAMPEONATO de PARTICIPANTE
CREATE TABLE participacao_campeonato (
    num_assoc INTEGER NOT NULL,
    nome_camp VARCHAR(150) NOT NULL,
    tipo_part VARCHAR(10) NOT NULL,
    PRIMARY KEY (num_assoc, nome_camp),
    FOREIGN KEY (num_assoc) REFERENCES participante(num_assoc),
    CHECK (tipo_part IN ('jogador', 'arbitro'))
);

COMMIT;
