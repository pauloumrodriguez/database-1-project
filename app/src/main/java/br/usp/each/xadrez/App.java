package br.usp.each.xadrez;

import java.io.Console;
import java.nio.charset.Charset;
import java.sql.Connection;
import java.sql.SQLException;
import java.time.LocalDate;
import java.time.format.DateTimeFormatter;
import java.time.format.DateTimeParseException;
import java.time.format.ResolverStyle;
import java.util.Scanner;

public final class App {

    private static final String PAIS_PADRAO = "Brasil";

    private static final DateTimeFormatter DATA_DIGITADA =
            DateTimeFormatter.ofPattern("d/M/uuuu").withResolverStyle(ResolverStyle.STRICT);

    private static final DateTimeFormatter DATA_EXIBIDA = DateTimeFormatter.ofPattern("dd/MM/uuuu");

    private App() {
    }

    public static void main(String[] args) {

        Console terminal = System.console();
        Charset codificacao = (terminal != null) ? terminal.charset() : Charset.defaultCharset();
        Scanner entrada = new Scanner(System.in, codificacao);

        String senha = ConexaoBD.senhaDoAmbiente();
        if (senha == null) {
            senha = lerSenha(entrada);
        }

        try (Connection conexao = ConexaoBD.abrir(senha)) {
            System.out.println("Conectado em " + ConexaoBD.url() + " como " + ConexaoBD.usuario() + ".");
            Consultas consultas = new Consultas(conexao);
            executarMenu(entrada, consultas);
        } catch (SQLException e) {
            System.err.println("Não foi possível conectar ao banco: " + e.getMessage());
            System.err.println("Confira se o PostgreSQL está rodando, se o banco xadrez_ep3 existe"
                    + " e se usuário/senha estão corretos (ver README).");
            System.exit(1);
        }
    }

    private static void executarMenu(Scanner entrada, Consultas consultas) {
        while (true) {
            imprimirMenu();
            String opcao = lerLinha(entrada, "Opção: ");
            if (opcao == null || opcao.equals("0")) {
                System.out.println("Até mais!");
                return;
            }
            System.out.println();
            try {
                switch (opcao) {
                    case "1" -> {
                        titulo("Consulta 1 - Hotel onde mais jogos foram realizados");
                        consultas.hotelComMaisJogos();
                    }
                    case "2" -> {
                        String pais = lerLinha(entrada, "País dos jogadores (X) [" + PAIS_PADRAO + "]: ");
                        if (pais == null || pais.isBlank()) {
                            pais = PAIS_PADRAO;
                        }
                        titulo("Consulta 2 - Árbitros de jogos com jogadores de " + pais.trim());
                        consultas.arbitrosDeJogadoresDoPais(pais.trim());
                    }
                    case "3" -> {
                        titulo("Consulta 3 - Jogadores que só jogaram em hotéis onde estavam hospedados");
                        consultas.jogadoresSoEmHoteisDeHospedagem();
                    }
                    case "4" -> {
                        titulo("Consulta 4 - Participantes que já foram jogadores e árbitros");
                        consultas.participantesJogadoresEArbitros();
                    }
                    case "5" -> consultarProgramacao(entrada, consultas);
                    case "6" -> {
                        titulo("Testes das restrições R1 a R7");
                        consultas.testarRestricoes();
                    }
                    default -> System.out.println("Opção inválida.");
                }
            } catch (SQLException e) {
                System.out.println("Erro do banco: " + e.getMessage());
            }
            lerLinha(entrada, "\n[Enter para voltar ao menu]");
        }
    }

    private static void consultarProgramacao(Scanner entrada, Consultas consultas) throws SQLException {
        String hotel = lerLinha(entrada, "Trecho do nome do hotel (Y) [Enter = todos]: ");
        hotel = (hotel == null) ? "" : hotel.trim();

        String dataDigitada = lerLinha(entrada, "Data dos jogos (Z), no formato DD/MM/AAAA [Enter = todas]: ");
        LocalDate data = null;
        if (dataDigitada != null && !dataDigitada.isBlank()) {
            try {
                data = LocalDate.parse(dataDigitada.trim(), DATA_DIGITADA);
            } catch (DateTimeParseException e) {
                System.out.println("Data inválida: \"" + dataDigitada + "\". Use o formato DD/MM/AAAA,"
                        + " por exemplo 11/11/2026.");
                return;
            }
        }

        titulo("Consulta 5 - Programação dos jogos ("
                + (hotel.isEmpty() ? "todos os hotéis" : "hotel: " + hotel) + "; "
                + (data == null ? "todas as datas" : "data: " + data.format(DATA_EXIBIDA)) + ")");
        consultas.programacaoDosJogos(hotel, data);
    }

    private static void imprimirMenu() {
        System.out.println();
        System.out.println("=================================================");
        System.out.println("  CAMPEONATO MUNDIAL DE XADREZ - EP3");
        System.out.println("=================================================");
        System.out.println(" 1 - Hotel com mais jogos");
        System.out.println(" 2 - Árbitros de jogos com jogadores de um país (X)");
        System.out.println(" 3 - Jogadores que só jogaram onde estavam hospedados");
        System.out.println(" 4 - Participantes que foram jogadores e árbitros");
        System.out.println(" 5 - Programação dos jogos por hotel (Y) e data (Z)");
        System.out.println(" 6 - Testar as restrições R1 a R7");
        System.out.println(" 0 - Sair");
    }

    private static void titulo(String texto) {
        System.out.println(texto);
        System.out.println("-".repeat(texto.length()));
    }

    private static String lerLinha(Scanner entrada, String prompt) {
        System.out.print(prompt);
        return entrada.hasNextLine() ? entrada.nextLine().trim() : null;
    }

    private static String lerSenha(Scanner entrada) {
        String prompt = "Senha do PostgreSQL (usuário " + ConexaoBD.usuario() + "): ";
        Console console = System.console();
        if (console != null) {
            char[] senha = console.readPassword(prompt);
            return senha == null ? "" : new String(senha);
        }

        String senha = lerLinha(entrada, prompt);
        return senha == null ? "" : senha;
    }
}
