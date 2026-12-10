-- ============================================================
-- EP3 - Campeonato de Xadrez: cria o banco e executa todos os
-- scripts em ordem.
-- Uso (dentro da pasta sql):
--   psql -U postgres -f 00_executar_tudo.sql
-- No Windows, basta dar dois cliques em criar_banco_windows.bat,
-- na pasta principal do trabalho.
-- Se o banco xadrez_ep3 nao existir, ele e criado. Rodar de novo
-- recria as tabelas e os dados do zero.
-- ============================================================
\set ON_ERROR_STOP on
\pset pager off

\echo '>> 00 - criando o banco xadrez_ep3 (se ainda nao existir)'
SELECT 'CREATE DATABASE xadrez_ep3'
 WHERE NOT EXISTS (SELECT FROM pg_database WHERE datname = 'xadrez_ep3')\gexec
\c xadrez_ep3

\echo '>> 01 - criando tabelas'
\ir 01_criacao_tabelas.sql
\echo '>> 02 - criando restricoes e triggers (R1 a R7)'
\ir 02_restricoes_triggers.sql
\echo '>> 03 - inserindo dados de teste'
\ir 03_dados.sql
\echo '>> 04 - consultas'
\ir 04_consultas.sql
\echo '>> 05 - testes das restricoes'
\ir 05_testes_restricoes.sql
