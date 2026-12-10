-- Executado pelo container do PostgreSQL na primeira vez que ele sobe.
-- Roda o mesmo script usado fora do Docker (tabelas, restricoes,
-- dados, consultas e testes). Se algum passo falhar, o container para.
\i /sql/00_executar_tudo.sql
