package br.usp.each.xadrez;

import java.sql.Connection;
import java.sql.DriverManager;
import java.sql.SQLException;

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
