package br.usp.each.xadrez;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.time.LocalDate;

final class Consultas {

    static final String SQL_1 = """
            WITH jogos_por_hotel AS (
                SELECT s.nome_hotel, COUNT(*) AS qtd_jogos
                  FROM jogo j
                  JOIN salao s ON s.id_sal = j.id_sal
                 GROUP BY s.nome_hotel
            )
            SELECT nome_hotel AS hotel, qtd_jogos
              FROM jogos_por_hotel
             WHERE qtd_jogos = (SELECT MAX(qtd_jogos) FROM jogos_por_hotel)
             ORDER BY hotel
            """;

    static final String SQL_2 = """
            SELECT DISTINCT pa.nome_assoc AS arbitro,
                            psa.nome_pais AS pais_arbitro
              FROM jogo j
              JOIN participante pa  ON pa.num_assoc  = j.num_arbitro
              JOIN pais psa         ON psa.num_pais  = pa.num_pais
              JOIN joga g           ON g.cod_jogo    = j.cod_jogo
              JOIN participante pj  ON pj.num_assoc  = g.num_assoc
              JOIN pais psj         ON psj.num_pais  = pj.num_pais
             WHERE LOWER(psj.nome_pais) = LOWER(?)
             ORDER BY arbitro
            """;

    static final String SQL_3 = """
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
             ORDER BY jogador
            """;

    static final String SQL_4 = """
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
             ORDER BY participante
            """;

    static final String SQL_5 = """
            SELECT s.nome_hotel                                          AS hotel,
                   to_char(make_date(j.ano, j.mes, j.dia), 'DD/MM/YYYY') AS data,
                   s.nome_sal                                            AS salao,
                   j.cod_jogo                                            AS jogo,
                   pb.nome_assoc || ' (' || psb.nome_pais || ')'         AS jogador_brancas,
                   pp.nome_assoc || ' (' || psp.nome_pais || ')'         AS jogador_pretas,
                   pa.nome_assoc || ' (' || psa.nome_pais || ')'         AS arbitro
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
             WHERE s.nome_hotel ILIKE '%' || ? || '%'
               AND make_date(j.ano, j.mes, j.dia) =
                   COALESCE(CAST(? AS DATE), make_date(j.ano, j.mes, j.dia))
             ORDER BY s.nome_hotel, make_date(j.ano, j.mes, j.dia), s.nome_sal
            """;

    static final String SQL_TESTES = "SELECT * FROM testar_restricoes()";

    private final Connection conexao;

    Consultas(Connection conexao) {
        this.conexao = conexao;
    }

    void hotelComMaisJogos() throws SQLException {
        executar(SQL_1);
    }

    void arbitrosDeJogadoresDoPais(String paisX) throws SQLException {
        executar(SQL_2, paisX);
    }

    void jogadoresSoEmHoteisDeHospedagem() throws SQLException {
        executar(SQL_3);
    }

    void participantesJogadoresEArbitros() throws SQLException {
        executar(SQL_4);
    }

    void programacaoDosJogos(String trechoHotelY, LocalDate dataZ) throws SQLException {
        executar(SQL_5, trechoHotelY, dataZ == null ? null : dataZ.toString());
    }

    void testarRestricoes() throws SQLException {
        try (PreparedStatement ps = conexao.prepareStatement(SQL_TESTES);
             ResultSet rs = ps.executeQuery()) {
            int total = 0;
            int ok = 0;
            while (rs.next()) {
                total++;
                String resultado = rs.getString("resultado");
                if (resultado.startsWith("OK")) {
                    ok++;
                }
                System.out.printf("%n[%2d] %s - %s%n", rs.getInt("n"), rs.getString("regra"),
                        rs.getString("cenario"));
                System.out.printf("     esperado: %-8s  resultado: %s%n", rs.getString("esperado"), resultado);
                String mensagem = rs.getString("mensagem");
                if (mensagem != null) {
                    System.out.println("     mensagem: " + mensagem);
                }
            }
            System.out.printf("%n%d de %d cenários se comportaram como esperado.%n", ok, total);
            System.out.println("(Os testes desfazem tudo o que fazem; os dados continuam intactos.)");
        }
    }

    private void executar(String sql, String... parametros) throws SQLException {
        try (PreparedStatement ps = conexao.prepareStatement(sql)) {
            for (int i = 0; i < parametros.length; i++) {
                ps.setString(i + 1, parametros[i]);
            }
            try (ResultSet rs = ps.executeQuery()) {
                TabelaTexto.imprimir(rs);
            }
        }
    }
}
