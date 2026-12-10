-- ============================================================
-- EACH-USP | Bancos de Dados - Trabalho Semestral 2026
-- EP3 - Campeonato de Xadrez
-- Arquivo 05: testes das restricoes R1 a R7
-- ============================================================
-- A funcao testar_restricoes() executa uma lista de cenarios. Cada
-- cenario tenta fazer uma alteracao no banco e informa se ela foi
-- aceita ou bloqueada, e por qual regra.
--
-- Como os testes nao deixam rastro:
--   * cada cenario roda dentro de um bloco BEGIN ... EXCEPTION, que
--     no PostgreSQL funciona como um SAVEPOINT (subtransacao);
--   * SET CONSTRAINTS ALL IMMEDIATE obriga as restricoes deferidas
--     (R1, R3, R5) a serem conferidas na hora, sem esperar o COMMIT;
--   * no fim de todo cenario e lancado um erro proposital ('XT000')
--     ou o proprio erro da restricao, e as duas coisas desfazem tudo
--     o que o cenario fez.
-- Resultado: os dados do arquivo 03 continuam intactos.
--
-- Uso:  SELECT * FROM testar_restricoes();
-- ============================================================

CREATE OR REPLACE FUNCTION testar_restricoes()
RETURNS TABLE (n INTEGER, regra TEXT, cenario TEXT, esperado TEXT,
               resultado TEXT, mensagem TEXT) AS $$
DECLARE
    c RECORD;
BEGIN
    FOR c IN
        SELECT ROW_NUMBER() OVER () AS num, t.*
          FROM (VALUES
            -- (regra, descricao do cenario, etiqueta que deve aparecer no
            --  erro; NULL = o cenario e valido e deve ser ACEITO, comandos)
            ('OK', 'Jogo novo completo: 2 jogadores, arbitro de outro pais, 1 movimento',
             NULL,
             $sql$
             INSERT INTO jogo VALUES (900, 2026, 11, 15, 1, 203, 100);
             INSERT INTO joga VALUES (900, 101, 'brancas'), (900, 104, 'pretas');
             INSERT INTO movimento VALUES (900, 1, 'e4', 'teste');
             $sql$),

            ('OK', 'Jogador novo inserido junto com o seu primeiro jogo (mesma transacao)',
             NULL,
             $sql$
             INSERT INTO participante VALUES (301, 'Kenji Watanabe', 'Tokyo', '+81 3 0000-0000', 9, 'jogador');
             INSERT INTO jogador (num_assoc, nivel) VALUES (301, 6);
             INSERT INTO jogo VALUES (900, 2026, 11, 15, 2, 203, 100);
             INSERT INTO joga VALUES (900, 301, 'brancas'), (900, 110, 'pretas');
             INSERT INTO movimento VALUES (900, 1, 'd4', 'teste');
             $sql$),

            ('R1', 'Jogo novo com apenas 1 jogador',
             '[R1]',
             $sql$
             INSERT INTO jogo VALUES (900, 2026, 11, 15, 1, 203, 100);
             INSERT INTO joga VALUES (900, 101, 'brancas');
             INSERT INTO movimento VALUES (900, 1, 'e4', 'teste');
             $sql$),

            ('R1', 'Remover um dos jogadores do jogo 1',
             '[R1]',
             $sql$
             DELETE FROM joga WHERE cod_jogo = 1 AND num_assoc = 104;
             $sql$),

            ('R1', 'Colocar um terceiro jogador no jogo 1',
             'uq_joga_jogo_cor',
             $sql$
             INSERT INTO joga VALUES (1, 105, 'brancas');
             $sql$),

            ('R2', 'Jogo novo com arbitro brasileiro e jogador brasileiro',
             '[R2]',
             $sql$
             INSERT INTO jogo VALUES (900, 2026, 11, 15, 1, 201, 100);
             INSERT INTO joga VALUES (900, 101, 'brancas'), (900, 104, 'pretas');
             INSERT INTO movimento VALUES (900, 1, 'e4', 'teste');
             $sql$),

            ('R2', 'Trocar o arbitro do jogo 1 (tem brasileiro) por um brasileiro',
             '[R2]',
             $sql$
             UPDATE jogo SET num_arbitro = 201 WHERE cod_jogo = 1;
             $sql$),

            ('R2', 'Mudar o pais da arbitra Elena Petrova para Brasil',
             '[R2]',
             $sql$
             UPDATE participante SET num_pais = 3 WHERE num_assoc = 202;
             $sql$),

            ('R3', 'Cadastrar um jogador que nao joga nenhum jogo',
             '[R3]',
             $sql$
             INSERT INTO participante VALUES (301, 'Kenji Watanabe', 'Tokyo', '+81 3 0000-0000', 9, 'jogador');
             INSERT INTO jogador (num_assoc, nivel) VALUES (301, 6);
             $sql$),

            ('R3', 'Passar todos os jogos do arbitro Javier Ortega para outra arbitra',
             '[R3]',
             $sql$
             UPDATE jogo SET num_arbitro = 202 WHERE num_arbitro = 204;
             $sql$),

            ('R4', 'Jogo novo vendendo 500 entradas num salao de 300 lugares',
             '[R4]',
             $sql$
             INSERT INTO jogo VALUES (900, 2026, 11, 15, 1, 203, 500);
             INSERT INTO joga VALUES (900, 101, 'brancas'), (900, 104, 'pretas');
             INSERT INTO movimento VALUES (900, 1, 'e4', 'teste');
             $sql$),

            ('R4', 'Reduzir o Salao Diamante para 200 lugares (ja vendeu 300)',
             '[R4]',
             $sql$
             UPDATE salao SET capacidade = 200 WHERE id_sal = 1;
             $sql$),

            ('R5', 'Jogo novo sem nenhum movimento',
             '[R5]',
             $sql$
             INSERT INTO jogo VALUES (900, 2026, 11, 15, 1, 203, 100);
             INSERT INTO joga VALUES (900, 101, 'brancas'), (900, 104, 'pretas');
             $sql$),

            ('R5', 'Apagar todos os movimentos do jogo 3',
             '[R5]',
             $sql$
             DELETE FROM movimento WHERE cod_jogo = 3;
             $sql$),

            ('R6', 'Jogo novo em que o mesmo jogador joga de brancas e de pretas',
             'pk_joga',
             $sql$
             INSERT INTO jogo VALUES (900, 2026, 11, 15, 1, 203, 100);
             INSERT INTO joga VALUES (900, 101, 'brancas'), (900, 101, 'pretas');
             INSERT INTO movimento VALUES (900, 1, 'e4', 'teste');
             $sql$),

            ('R7', 'Segundo jogo no Salao Diamante em 10/11/2026',
             'uq_jogo_salao_dia',
             $sql$
             INSERT INTO jogo VALUES (900, 2026, 11, 10, 1, 203, 100);
             INSERT INTO joga VALUES (900, 102, 'brancas'), (900, 104, 'pretas');
             INSERT INTO movimento VALUES (900, 1, 'e4', 'teste');
             $sql$)
          ) AS t(regra, cenario, etiqueta, comandos)
    LOOP
        n        := c.num;
        regra    := c.regra;
        cenario  := c.cenario;
        esperado := CASE WHEN c.etiqueta IS NULL THEN 'aceitar' ELSE 'bloquear' END;
        mensagem := NULL;

        BEGIN
            EXECUTE c.comandos;
            SET CONSTRAINTS ALL IMMEDIATE;  -- confere R1, R3 e R5 agora

            -- Chegou aqui: nenhuma restricao reclamou.
            resultado := CASE WHEN c.etiqueta IS NULL
                              THEN 'OK (aceito)'
                              ELSE 'FALHOU (nao bloqueou)' END;
            RAISE EXCEPTION USING ERRCODE = 'XT000';  -- so para desfazer
        EXCEPTION
            WHEN SQLSTATE 'XT000' THEN
                NULL;  -- desfeito; resultado ja preenchido
            WHEN OTHERS THEN
                mensagem := SQLERRM;
                resultado := CASE
                    WHEN c.etiqueta IS NULL
                        THEN 'FALHOU (rejeitou caso valido)'
                    WHEN position(c.etiqueta IN SQLERRM) > 0
                        THEN 'OK (bloqueado)'
                    ELSE 'ATENCAO (bloqueado por outra regra)'
                END;
        END;

        RETURN NEXT;
    END LOOP;
END;
$$ LANGUAGE plpgsql;

-- Executa os testes.
SELECT * FROM testar_restricoes();
