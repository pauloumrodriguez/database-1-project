package br.usp.each.xadrez;

import java.sql.Connection;
import java.sql.DriverManager;
import java.sql.SQLException;

/**
 * Abre a conexao JDBC com o PostgreSQL.
 *
 * A configuracao vem de variaveis de ambiente; se elas nao existirem,
 * valem os padroes abaixo:
 *   XADREZ_DB_URL      (padrao: jdbc:postgresql://localhost:5432/xadrez_ep3)
 *   XADREZ_DB_USER     (padrao: postgres)
 *   XADREZ_DB_PASSWORD (se nao existir, o programa pergunta a senha)
 */
final class ConexaoBD {

    static final String URL_PADRAO = "jdbc:postgresql://localhost:5432/xadrez_ep3";
    static final String USUARIO_PADRAO = "postgres";

    private ConexaoBD() {
    }

    static String url() {
        return variavel("XADREZ_DB_URL", URL_PADRAO);
    }

    static String usuario() {
        return variavel("XADREZ_DB_USER", USUARIO_PADRAO);
    }

    /** Senha definida no ambiente, ou null se o usuario precisar digitar. */
    static String senhaDoAmbiente() {
        return System.getenv("XADREZ_DB_PASSWORD");
    }

    static Connection abrir(String senha) throws SQLException {
        return DriverManager.getConnection(url(), usuario(), senha);
    }

    private static String variavel(String nome, String padrao) {
        String valor = System.getenv(nome);
        return (valor == null || valor.isBlank()) ? padrao : valor;
    }
}
