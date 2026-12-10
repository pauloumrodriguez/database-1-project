SET client_min_messages = warning;

BEGIN;

DROP TABLE IF EXISTS participacao_campeonato, movimento, joga, acomoda,
                     jogo, salao_meio, salao, hotel, arbitro, jogador,
                     participante, pais CASCADE;

CREATE TABLE pais (
    num_pais INTEGER PRIMARY KEY CHECK (num_pais > 0),
    nome_pais VARCHAR(100) NOT NULL UNIQUE,
    num_clubes INTEGER NOT NULL CHECK (num_clubes >= 0)
);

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

CREATE TABLE jogador (
    num_assoc INTEGER PRIMARY KEY,
    nivel INTEGER NOT NULL CHECK (nivel BETWEEN 1 AND 10),
    tipo VARCHAR(10) NOT NULL DEFAULT 'jogador' CHECK (tipo = 'jogador'),
    FOREIGN KEY (num_assoc) REFERENCES participante(num_assoc),
    CONSTRAINT fk_jogador_tipo
        FOREIGN KEY (num_assoc, tipo)
        REFERENCES participante(num_assoc, tipo)
);

CREATE TABLE arbitro (
    num_assoc INTEGER PRIMARY KEY,
    tipo VARCHAR(10) NOT NULL DEFAULT 'arbitro' CHECK (tipo = 'arbitro'),
    FOREIGN KEY (num_assoc) REFERENCES participante(num_assoc),
    CONSTRAINT fk_arbitro_tipo
        FOREIGN KEY (num_assoc, tipo)
        REFERENCES participante(num_assoc, tipo)
);

CREATE TABLE hotel (
    nome_hotel VARCHAR(150) PRIMARY KEY,
    endereco VARCHAR(250) NOT NULL,
    telefone VARCHAR(30) NOT NULL
);

CREATE TABLE salao (
    id_sal INTEGER PRIMARY KEY,
    nome_sal VARCHAR(100) NOT NULL,
    capacidade INTEGER NOT NULL CHECK (capacidade > 0),
    nome_hotel VARCHAR(150) NOT NULL,
    FOREIGN KEY (nome_hotel) REFERENCES hotel(nome_hotel),
    CONSTRAINT uq_salao_nome_no_hotel UNIQUE (nome_hotel, nome_sal)
);

CREATE TABLE salao_meio (
    id_sal INTEGER NOT NULL,
    meio VARCHAR(80) NOT NULL,
    PRIMARY KEY (id_sal, meio),
    FOREIGN KEY (id_sal) REFERENCES salao(id_sal)
);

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

CREATE TABLE movimento (
    cod_jogo INTEGER NOT NULL,
    id_mov INTEGER NOT NULL,
    jogada VARCHAR(100) NOT NULL,
    comentario TEXT NOT NULL,
    PRIMARY KEY (cod_jogo, id_mov),
    FOREIGN KEY (cod_jogo) REFERENCES jogo(cod_jogo),
    CHECK (id_mov > 0)
);

CREATE TABLE participacao_campeonato (
    num_assoc INTEGER NOT NULL,
    nome_camp VARCHAR(150) NOT NULL,
    tipo_part VARCHAR(10) NOT NULL,
    PRIMARY KEY (num_assoc, nome_camp),
    FOREIGN KEY (num_assoc) REFERENCES participante(num_assoc),
    CHECK (tipo_part IN ('jogador', 'arbitro'))
);

COMMIT;
