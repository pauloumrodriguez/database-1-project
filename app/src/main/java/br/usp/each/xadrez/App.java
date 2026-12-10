package br.usp.each.xadrez;

import java.io.Console;
import java.nio.charset.Charset;
import java.sql.Connection;
import java.sql.SQLException;
import java.util.Scanner;

/**
 * EP3 - Campeonato de Xadrez: programa de menu para testar as consultas
 * e as restricoes (triggers) do banco.
 *
 * Antes de rodar, crie o banco com os scripts da pasta sql
 * (00_executar_tudo.sql). Veja o README para os comandos.
 */
public final class App {

    private static final String PAIS_PADRAO = "Brasil";

    private App() {
    }

    public static void main(String[] args) {
        // Le o teclado na codificacao do terminal, para acentos como em
        // "Rússia" chegarem certos tambem no Windows.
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
                    case "5" -> {
                        String hotel = lerLinha(entrada, "Trecho do nome do hotel (Y) [Enter = todos]: ");
                        hotel = (hotel == null) ? "" : hotel.trim();
                        titulo("Consulta 5 - Programação dos jogos"
                                + (hotel.isEmpty() ? " (todos os hotéis)" : " (hotel: " + hotel + ")"));
                        consultas.programacaoDosJogos(hotel);
                    }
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

    private static void imprimirMenu() {
        System.out.println();
        System.out.println("=================================================");
        System.out.println("  CAMPEONATO MUNDIAL DE XADREZ - EP3");
        System.out.println("=================================================");
        System.out.println(" 1 - Hotel com mais jogos");
        System.out.println(" 2 - Árbitros de jogos com jogadores de um país (X)");
        System.out.println(" 3 - Jogadores que só jogaram onde estavam hospedados");
        System.out.println(" 4 - Participantes que foram jogadores e árbitros");
        System.out.println(" 5 - Programação dos jogos por hotel (Y)");
        System.out.println(" 6 - Testar as restrições R1 a R7");
        System.out.println(" 0 - Sair");
    }

    private static void titulo(String texto) {
        System.out.println(texto);
        System.out.println("-".repeat(texto.length()));
    }

    /** Lê uma linha; devolve null se a entrada acabou (Ctrl+D / Ctrl+Z). */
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
        // Dentro de IDEs nao ha Console; a senha aparece ao digitar.
        String senha = lerLinha(entrada, prompt);
        return senha == null ? "" : senha;
    }
}
