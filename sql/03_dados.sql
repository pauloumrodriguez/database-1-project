-- ============================================================
-- EACH-USP | Bancos de Dados - Trabalho Semestral 2026
-- EP3 - Campeonato de Xadrez
-- Arquivo 03: dados de teste
-- ============================================================
-- Tudo e inserido em UMA transacao. Motivo: as restricoes R1, R3 e
-- R5 sao deferidas e so sao conferidas no COMMIT. Se cada INSERT
-- fosse confirmado sozinho, o primeiro participante seria rejeitado
-- por ainda nao ter jogo (R3), e o primeiro jogo por ainda nao ter
-- jogadores (R1) nem movimentos (R5).
--
-- Os dados foram montados para que cada consulta tenha casos que
-- entram e casos que ficam de fora (ver resultados esperados no
-- arquivo 04). Nomes de pessoas e hoteis sao ficticios.
-- ============================================================

SET client_encoding = 'UTF8';

BEGIN;

-- ------------------------------------------------------------
-- PAISES: numero consecutivo em ordem alfabetica.
-- Todos enviam participantes, exceto o Japao, que esta cadastrado mas
-- nao enviou ninguem (o enunciado permite isso).
-- ------------------------------------------------------------
INSERT INTO pais (num_pais, nome_pais, num_clubes) VALUES
    (1,  'Alemanha',       420),
    (2,  'Argentina',      150),
    (3,  'Brasil',         230),
    (4,  'China',          310),
    (5,  'Espanha',        280),
    (6,  'Estados Unidos', 520),
    (7,  'França',         260),
    (8,  'Índia',          400),
    (9,  'Japão',          120),
    (10, 'Noruega',         90),
    (11, 'Rússia',         610);

-- ------------------------------------------------------------
-- HOTEIS, SALOES e MEIOS
-- ------------------------------------------------------------
INSERT INTO hotel (nome_hotel, endereco, telefone) VALUES
    ('Hotel Paulista Palace',   'Av. Paulista, 1500 - Bela Vista, São Paulo', '(11) 3100-1000'),
    ('Hotel Jardins Plaza',     'Rua Oscar Freire, 820 - Jardins, São Paulo', '(11) 3200-2000'),
    ('Hotel Ibirapuera Garden', 'Av. República do Líbano, 300 - Ibirapuera, São Paulo', '(11) 3300-3000');

INSERT INTO salao (id_sal, nome_sal, capacidade, nome_hotel) VALUES
    (1, 'Salão Diamante',  300, 'Hotel Paulista Palace'),
    (2, 'Salão Esmeralda', 150, 'Hotel Paulista Palace'),
    (3, 'Salão Ipê',       200, 'Hotel Jardins Plaza'),
    (4, 'Salão Jacarandá', 120, 'Hotel Jardins Plaza'),
    (5, 'Salão Tarsila',   250, 'Hotel Ibirapuera Garden'),
    (6, 'Salão Portinari', 100, 'Hotel Ibirapuera Garden');

INSERT INTO salao_meio (id_sal, meio) VALUES
    (1, 'televisão'), (1, 'rádio'), (1, 'internet'),
    (2, 'internet'),
    (3, 'televisão'), (3, 'vídeo'),
    (4, 'rádio'),
    (5, 'televisão'), (5, 'internet'), (5, 'vídeo'),
    (6, 'internet');

-- ------------------------------------------------------------
-- PARTICIPANTES (superclasse) + JOGADORES e ARBITROS (subclasses)
-- 101-110: jogadores | 201-204: arbitros
-- ------------------------------------------------------------
INSERT INTO participante (num_assoc, nome_assoc, endereco, tel_contato, num_pais, tipo) VALUES
    (101, 'Rafael Moreira',  'Rua das Flores, 12 - Curitiba',     '+55 41 99876-1001', 3,  'jogador'),
    (102, 'Lucas Andrade',   'Av. Atlântica, 450 - Rio de Janeiro', '+55 21 99876-1002', 3,  'jogador'),
    (103, 'Sofía Herrera',   'Calle Corrientes, 900 - Buenos Aires', '+54 11 4000-1003', 2,  'jogador'),
    (104, 'Diego Navarro',   'Calle Mayor, 33 - Madrid',            '+34 91 500-1004',  5,  'jogador'),
    (105, 'Emily Carter',    '742 Pine St - Boston',                '+1 617 555-1005',  6,  'jogador'),
    (106, 'Pierre Lefèvre',  '18 Rue Victor Hugo - Lyon',           '+33 4 7200-1006',  7,  'jogador'),
    (107, 'Arjun Mehta',     '21 MG Road - Bangalore',              '+91 80 4100-1007', 8,  'jogador'),
    (108, 'Ingrid Solberg',  'Storgata 5 - Oslo',                   '+47 22 10-1008',   10, 'jogador'),
    (109, 'Dmitri Volkov',   'Ulitsa Lenina, 77 - Kazan',           '+7 843 200-1009',  11, 'jogador'),
    (110, 'Hans Becker',     'Hauptstraße 9 - Hamburg',             '+49 40 300-1010',  1,  'jogador'),
    (201, 'Carlos Pereira',  'Rua Augusta, 1200 - São Paulo',       '+55 11 98765-2001', 3, 'arbitro'),
    (202, 'Elena Petrova',   'Nevsky Prospekt, 40 - São Petersburgo', '+7 812 300-2002', 11, 'arbitro'),
    (203, 'Mei Lin',         '88 Nanjing Road - Xangai',            '+86 21 5000-2003', 4,  'arbitro'),
    (204, 'Javier Ortega',   'Gran Vía, 15 - Bilbao',               '+34 94 400-2004',  5,  'arbitro');

INSERT INTO jogador (num_assoc, nivel) VALUES
    (101, 8), (102, 7), (103, 9), (104, 8), (105, 9),
    (106, 7), (107, 10), (108, 9), (109, 10), (110, 6);

INSERT INTO arbitro (num_assoc) VALUES
    (201), (202), (203), (204);

-- ------------------------------------------------------------
-- CAMPEONATOS em que cada participante ja esteve (historico)
-- Inclui o campeonato atual, com o mesmo papel de participante.tipo.
-- Casos para a consulta 4 (jogador E arbitro em algum campeonato):
--   Carlos Pereira e Elena Petrova: arbitros hoje, ja foram jogadores;
--   Arjun Mehta: jogador hoje, ja foi arbitro.
-- ------------------------------------------------------------
INSERT INTO participacao_campeonato (num_assoc, nome_camp, tipo_part) VALUES
    -- campeonato atual
    (101, 'Mundial São Paulo 2026', 'jogador'),
    (102, 'Mundial São Paulo 2026', 'jogador'),
    (103, 'Mundial São Paulo 2026', 'jogador'),
    (104, 'Mundial São Paulo 2026', 'jogador'),
    (105, 'Mundial São Paulo 2026', 'jogador'),
    (106, 'Mundial São Paulo 2026', 'jogador'),
    (107, 'Mundial São Paulo 2026', 'jogador'),
    (108, 'Mundial São Paulo 2026', 'jogador'),
    (109, 'Mundial São Paulo 2026', 'jogador'),
    (110, 'Mundial São Paulo 2026', 'jogador'),
    (201, 'Mundial São Paulo 2026', 'arbitro'),
    (202, 'Mundial São Paulo 2026', 'arbitro'),
    (203, 'Mundial São Paulo 2026', 'arbitro'),
    (204, 'Mundial São Paulo 2026', 'arbitro'),
    -- campeonatos anteriores
    (101, 'Mundial Madri 2022',     'jogador'),
    (105, 'Mundial Madri 2022',     'jogador'),
    (109, 'Mundial Moscou 2018',    'jogador'),
    (109, 'Mundial Madri 2022',     'jogador'),
    (107, 'Aberto de Chennai 2020', 'arbitro'),
    (107, 'Mundial Madri 2022',     'jogador'),
    (201, 'Mundial Moscou 2018',    'jogador'),
    (201, 'Mundial Madri 2022',     'arbitro'),
    (202, 'Mundial Berlim 2014',    'jogador'),
    (202, 'Mundial Moscou 2018',    'jogador'),
    (203, 'Mundial Madri 2022',     'arbitro');

-- ------------------------------------------------------------
-- JOGOS (jornadas de 10 a 14/11/2026)
-- Cada jogo: arbitro de pais diferente dos dois jogadores (R2),
-- entradas <= capacidade do salao (R4), 1 jogo por salao/dia (R7).
-- Jogos por hotel: Paulista Palace 5 | Jardins Plaza 4 | Ibirapuera 3.
-- ------------------------------------------------------------
INSERT INTO jogo (cod_jogo, ano, mes, dia, id_sal, num_arbitro, entr_vend) VALUES
    (1,  2026, 11, 10, 1, 202, 280),
    (2,  2026, 11, 10, 3, 201, 180),
    (3,  2026, 11, 10, 5, 203, 240),
    (4,  2026, 11, 11, 1, 204, 250),
    (5,  2026, 11, 11, 2, 203, 140),
    (6,  2026, 11, 11, 4, 202, 115),
    (7,  2026, 11, 12, 1, 203, 300),  -- lotacao maxima do salao 1
    (8,  2026, 11, 12, 6, 201,  95),
    (9,  2026, 11, 13, 2, 201, 150),  -- lotacao maxima do salao 2
    (10, 2026, 11, 13, 3, 204, 190),
    (11, 2026, 11, 14, 3, 203, 200),  -- lotacao maxima do salao 3
    (12, 2026, 11, 14, 5, 202, 230);

INSERT INTO joga (cod_jogo, num_assoc, cor) VALUES
    (1,  101, 'brancas'), (1,  104, 'pretas'),
    (2,  105, 'brancas'), (2,  109, 'pretas'),
    (3,  107, 'brancas'), (3,  108, 'pretas'),
    (4,  102, 'brancas'), (4,  106, 'pretas'),
    (5,  110, 'brancas'), (5,  103, 'pretas'),
    (6,  104, 'brancas'), (6,  107, 'pretas'),
    (7,  109, 'brancas'), (7,  101, 'pretas'),
    (8,  108, 'brancas'), (8,  105, 'pretas'),
    (9,  106, 'brancas'), (9,  110, 'pretas'),
    (10, 103, 'brancas'), (10, 102, 'pretas'),
    (11, 101, 'brancas'), (11, 107, 'pretas'),
    (12, 105, 'brancas'), (12, 106, 'pretas');

-- ------------------------------------------------------------
-- MOVIMENTOS (numerados dentro de cada jogo)
-- ------------------------------------------------------------
INSERT INTO movimento (cod_jogo, id_mov, jogada, comentario) VALUES
    (1, 1, 'e4',   'Abertura clássica pelo peão do rei.'),
    (1, 2, 'c5',   'Defesa Siciliana, buscando desequilíbrio.'),
    (1, 3, 'Cf3',  'Desenvolvimento natural do cavalo.'),
    (1, 4, 'd6',   'Estrutura sólida, preparando Cf6.'),
    (2, 1, 'd4',   'Abertura pelo peão da dama.'),
    (2, 2, 'Cf6',  'Resposta flexível, típica das defesas índias.'),
    (2, 3, 'c4',   'Ganha espaço no centro.'),
    (3, 1, 'c4',   'Abertura Inglesa.'),
    (3, 2, 'e5',   'Siciliana invertida.'),
    (4, 1, 'e4',   'Abertura pelo peão do rei.'),
    (4, 2, 'e6',   'Defesa Francesa.'),
    (4, 3, 'd4',   'Ocupa o centro com dois peões.'),
    (4, 4, 'd5',   'Contra-ataque imediato ao centro.'),
    (5, 1, 'Cf3',  'Abertura Réti, sem se comprometer.'),
    (5, 2, 'd5',   'Ocupa o centro.'),
    (6, 1, 'd4',   'Peão da dama.'),
    (6, 2, 'd5',   'Simetria no centro.'),
    (6, 3, 'c4',   'Gambito da Dama.'),
    (6, 4, 'dxc4', 'Gambito aceito.'),
    (7, 1, 'e4',   'Peão do rei.'),
    (7, 2, 'e5',   'Resposta simétrica.'),
    (7, 3, 'Cf3',  'Ataca o peão de e5.'),
    (7, 4, 'Cc6',  'Defende o peão.'),
    (7, 5, 'Bb5',  'Abertura Ruy López.'),
    (8, 1, 'e4',   'Peão do rei.'),
    (8, 2, 'c6',   'Defesa Caro-Kann.'),
    (9, 1, 'd4',   'Peão da dama.'),
    (9, 2, 'Cf6',  'Defesa índia.'),
    (9, 3, 'Bf4',  'Sistema Londres.'),
    (10, 1, 'e4',  'Peão do rei.'),
    (10, 2, 'd5',  'Defesa Escandinava.'),
    (10, 3, 'exd5','Captura no centro.'),
    (11, 1, 'd4',  'Peão da dama.'),
    (11, 2, 'f5',  'Defesa Holandesa, agressiva.'),
    (12, 1, 'e4',  'Peão do rei.'),
    (12, 2, 'e5',  'Resposta simétrica.'),
    (12, 3, 'f4',  'Gambito do Rei, abertura romântica.');

-- ------------------------------------------------------------
-- ACOMODACOES (todos os participantes se hospedam em algum hotel)
-- Casos para a consulta 3 (jogou SOMENTE em hoteis onde estava
-- hospedado, na data do jogo):
--   entram: Rafael, Sofía, Pierre, Arjun, Ingrid, Hans
--   ficam de fora:
--     Lucas  - hospedado so no Jardins, mas jogou o jogo 4 no Paulista;
--     Diego  - hospedado so no Paulista, mas jogou o jogo 6 no Jardins;
--     Emily  - hospedada so no Ibirapuera, mas jogou o jogo 2 no Jardins;
--     Dmitri - ja se hospedou no Paulista, mas so a partir de 13/11;
--              o jogo 7 foi la em 12/11 (caso que testa as datas).
-- Hans tem duas estadias no mesmo hotel (testa a PK de acomoda).
-- ------------------------------------------------------------
INSERT INTO acomoda (num_assoc, nome_hotel, data_entrada, data_saida) VALUES
    (101, 'Hotel Paulista Palace',   '2026-11-09', '2026-11-13'),
    (101, 'Hotel Jardins Plaza',     '2026-11-13', '2026-11-15'),
    (102, 'Hotel Jardins Plaza',     '2026-11-10', '2026-11-14'),
    (103, 'Hotel Paulista Palace',   '2026-11-10', '2026-11-12'),
    (103, 'Hotel Jardins Plaza',     '2026-11-12', '2026-11-14'),
    (104, 'Hotel Paulista Palace',   '2026-11-09', '2026-11-12'),
    (105, 'Hotel Ibirapuera Garden', '2026-11-09', '2026-11-15'),
    (106, 'Hotel Paulista Palace',   '2026-11-10', '2026-11-13'),
    (106, 'Hotel Ibirapuera Garden', '2026-11-13', '2026-11-15'),
    (107, 'Hotel Ibirapuera Garden', '2026-11-09', '2026-11-10'),
    (107, 'Hotel Jardins Plaza',     '2026-11-10', '2026-11-15'),
    (108, 'Hotel Ibirapuera Garden', '2026-11-09', '2026-11-13'),
    (109, 'Hotel Jardins Plaza',     '2026-11-09', '2026-11-11'),
    (109, 'Hotel Paulista Palace',   '2026-11-13', '2026-11-15'),
    (110, 'Hotel Paulista Palace',   '2026-11-10', '2026-11-11'),
    (110, 'Hotel Paulista Palace',   '2026-11-13', '2026-11-14'),
    (201, 'Hotel Jardins Plaza',     '2026-11-09', '2026-11-14'),
    (202, 'Hotel Paulista Palace',   '2026-11-09', '2026-11-15'),
    (203, 'Hotel Ibirapuera Garden', '2026-11-09', '2026-11-15'),
    (204, 'Hotel Paulista Palace',   '2026-11-10', '2026-11-14');

COMMIT;  -- aqui as restricoes deferidas R1, R3 e R5 sao conferidas
