# EP3 – Campeonato de Xadrez (PostgreSQL + Java)

Código da parte 3 do trabalho semestral: o banco de dados do campeonato e um programa com menu que executa as consultas e testa as restrições. A explicação do sistema está no documento da entrega.

## Estrutura

```
EP3-Xadrez/
├── README.md
├── docker-compose.yml
├── criar_banco_windows.bat
├── docker/
│   └── init.sql
├── sql/
│   ├── 00_executar_tudo.sql
│   ├── 01_criacao_tabelas.sql
│   ├── 02_restricoes_triggers.sql
│   ├── 03_dados.sql
│   ├── 04_consultas.sql
│   └── 05_testes_restricoes.sql
└── app/
    ├── Dockerfile
    ├── pom.xml
    └── src/main/java/br/usp/each/xadrez/
        ├── App.java
        ├── ConexaoBD.java
        ├── Consultas.java
        └── TabelaTexto.java
```

### Pasta principal

| Arquivo | O que é |
|---|---|
| `README.md` | Este arquivo. |
| `docker-compose.yml` | Sobe o banco e o programa em containers Docker (opção A). |
| `criar_banco_windows.bat` | No Windows, cria o banco e roda todos os scripts da pasta `sql` com dois cliques (opção B). |

### `docker/`

Arquivo usado só pelo Docker.

| Arquivo | O que é |
|---|---|
| `init.sql` | Executado pelo container do PostgreSQL na primeira vez que ele sobe. Chama o `sql/00_executar_tudo.sql`. |

### `sql/`

Scripts do banco de dados, executados nesta ordem.

| Arquivo | O que é |
|---|---|
| `00_executar_tudo.sql` | Cria o banco `xadrez_ep3` (se não existir) e roda os arquivos 01 a 05. Só funciona no psql. |
| `01_criacao_tabelas.sql` | Cria as 12 tabelas, com chaves e restrições básicas. |
| `02_restricoes_triggers.sql` | Restrições R1 a R7: triggers e restrições declarativas. |
| `03_dados.sql` | Dados de teste: países, hotéis, salões, participantes, jogos, movimentos e hospedagens. |
| `04_consultas.sql` | As 5 consultas do enunciado. |
| `05_testes_restricoes.sql` | Cria e executa a função `testar_restricoes()`, que tenta violar cada restrição e desfaz tudo no final. |

### `app/`

Programa Java com o menu.

| Arquivo | O que é |
|---|---|
| `Dockerfile` | Monta a imagem Docker do programa (opção A). |
| `pom.xml` | Projeto Maven: Java 17 e o driver JDBC do PostgreSQL. |
| `App.java` | Menu no terminal; lê a opção e os parâmetros. |
| `ConexaoBD.java` | Abre a conexão com o banco. |
| `Consultas.java` | SQL das consultas e chamada dos testes das restrições. |
| `TabelaTexto.java` | Imprime os resultados como tabela no terminal. |

## Como rodar

Há dois caminhos. O mais simples é o Docker, que não exige PostgreSQL nem Java instalados e não pede senha.

### Opção A: Docker (recomendada)

Requer o Docker Desktop (Windows ou Mac) ou o Docker Engine (Linux), aberto e rodando, e internet na primeira execução. Na pasta principal:

```
docker compose up -d --wait db
docker compose run --rm app
```

O primeiro comando sobe o PostgreSQL e cria o banco. O segundo compila o programa e abre o menu. Na primeira vez, isso leva alguns minutos, porque o Docker baixa as imagens.

A senha do banco do container é `xadrez`. Ela está no `docker-compose.yml`, vale só para esse container de teste, e o programa já a recebe sozinho.

O banco do container não usa nenhuma porta do computador: o programa acessa o banco pela rede interna do Docker. Por isso não há conflito com um PostgreSQL já instalado nem com outros containers.

Para consultar o banco direto no psql do container: `docker compose exec db psql -U postgres -d xadrez_ep3`.

Para desligar e apagar tudo: `docker compose down -v`.

**Se algum arquivo for alterado depois da primeira execução:** o Docker cria o banco e compila o programa só na primeira vez. Para a alteração valer, apague o banco do container, reconstrua o programa e rode de novo os dois comandos do início:

```
docker compose down -v
docker compose build app
```

### Opção B: PostgreSQL e Java instalados na máquina

Requer PostgreSQL (testado nas versões 16 e 18) e Java 17 ou mais novo.

**Sobre a senha:** é a senha do usuário `postgres` do PostgreSQL da máquina onde o trabalho está rodando, definida quando o PostgreSQL foi instalado nela. Cada instalação tem a sua. Ela é pedida ao criar o banco e ao abrir o programa.

**1. Criar o banco.** Escolha uma das formas:

- **Windows:** dois cliques em `criar_banco_windows.bat`.
- **psql** (dentro da pasta `sql`): `psql -U postgres -f 00_executar_tudo.sql`
- **pgAdmin:** crie o banco `xadrez_ep3`, abra o Query Tool e execute os arquivos 01, 02, 03, 04 e 05, nessa ordem.

Rodar de novo recria tabelas e dados do zero.

**2. Rodar o programa.** Na pasta `app`: `mvn compile exec:java`. Ou abra a pasta `app` no VS Code (com o Extension Pack for Java) ou no IntelliJ e rode a classe `br.usp.each.xadrez.App`.

O programa pede a senha ao iniciar. Para não digitar, defina as variáveis de ambiente (todas opcionais):

| Variável | Padrão |
|---|---|
| `XADREZ_DB_URL` | `jdbc:postgresql://localhost:5432/xadrez_ep3` |
| `XADREZ_DB_USER` | `postgres` |
| `XADREZ_DB_PASSWORD` | se não existir, o programa pergunta a senha |

**Se o PostgreSQL da máquina não estiver na porta padrão (5432):** informe a porta antes de criar o banco e de abrir o programa. No PowerShell, por exemplo com a porta 5433:

```
$env:PGPORT = "5433"
$env:XADREZ_DB_URL = "jdbc:postgresql://localhost:5433/xadrez_ep3"
```

Depois rode, no mesmo terminal, `.\criar_banco_windows.bat` (ou o psql) e o programa. A variável `PGPORT` vale para o psql e para o `.bat`; a `XADREZ_DB_URL`, para o programa. Na opção A (Docker) isso não é necessário, porque ela não usa nenhuma porta do computador.

### Menu

| Opção | O que faz | Parâmetro |
|---|---|---|
| 1 | Hotel com mais jogos | — |
| 2 | Árbitros de jogos com jogadores de um país | X = país (padrão: Brasil) |
| 3 | Jogadores que só jogaram onde estavam hospedados | — |
| 4 | Participantes que foram jogadores e árbitros | — |
| 5 | Programação dos jogos por hotel e data | Y = trecho do nome do hotel (Enter = todos); Z = data, no formato DD/MM/AAAA (Enter = todas) |
| 6 | Testa as restrições R1 a R7 | — |
| 0 | Sair | — |
