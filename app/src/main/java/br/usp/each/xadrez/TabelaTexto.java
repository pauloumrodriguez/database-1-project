package br.usp.each.xadrez;

import java.sql.ResultSet;
import java.sql.ResultSetMetaData;
import java.sql.SQLException;
import java.sql.Types;
import java.util.ArrayList;
import java.util.List;

/** Imprime um ResultSet como tabela de texto alinhada no console. */
final class TabelaTexto {

    private TabelaTexto() {
    }

    static void imprimir(ResultSet rs) throws SQLException {
        ResultSetMetaData md = rs.getMetaData();
        int colunas = md.getColumnCount();

        String[] cabecalho = new String[colunas];
        boolean[] numerica = new boolean[colunas];
        int[] largura = new int[colunas];
        for (int i = 0; i < colunas; i++) {
            cabecalho[i] = md.getColumnLabel(i + 1);
            numerica[i] = ehNumerica(md.getColumnType(i + 1));
            largura[i] = cabecalho[i].length();
        }

        // Le tudo primeiro para descobrir a largura de cada coluna.
        List<String[]> linhas = new ArrayList<>();
        while (rs.next()) {
            String[] linha = new String[colunas];
            for (int i = 0; i < colunas; i++) {
                Object valor = rs.getObject(i + 1);
                linha[i] = (valor == null) ? "" : valor.toString();
                largura[i] = Math.max(largura[i], linha[i].length());
            }
            linhas.add(linha);
        }

        if (linhas.isEmpty()) {
            System.out.println("Nenhum resultado encontrado.");
            return;
        }

        imprimirLinha(cabecalho, largura, new boolean[colunas]);
        StringBuilder separador = new StringBuilder();
        for (int i = 0; i < colunas; i++) {
            if (i > 0) {
                separador.append("-+-");
            }
            separador.append("-".repeat(largura[i]));
        }
        System.out.println(separador);
        for (String[] linha : linhas) {
            imprimirLinha(linha, largura, numerica);
        }
        System.out.printf("(%d linha%s)%n", linhas.size(), linhas.size() == 1 ? "" : "s");
    }

    private static void imprimirLinha(String[] valores, int[] largura, boolean[] alinharDireita) {
        StringBuilder sb = new StringBuilder();
        for (int i = 0; i < valores.length; i++) {
            if (i > 0) {
                sb.append(" | ");
            }
            String formato = alinharDireita[i] ? "%" + largura[i] + "s" : "%-" + largura[i] + "s";
            sb.append(String.format(formato, valores[i]));
        }
        System.out.println(sb.toString().stripTrailing());
    }

    private static boolean ehNumerica(int tipo) {
        return switch (tipo) {
            case Types.INTEGER, Types.BIGINT, Types.SMALLINT, Types.NUMERIC,
                 Types.DECIMAL, Types.DOUBLE, Types.REAL, Types.FLOAT -> true;
            default -> false;
        };
    }
}
