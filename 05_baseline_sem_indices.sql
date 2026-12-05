/* =====================================================================
   EventOS - Marco 2 - Passo 5: BASELINE
   Modelo v2 sem índices adicionais: existem apenas os índices criados
   implicitamente pelas restrições PRIMARY KEY e UNIQUE.
   ===================================================================== */

-- VACUUM ANALYZE logo após a carga em massa: conclui a manutenção que o
-- autovacuum faria durante as medições (e que gera picos de tempo) e
-- atualiza as estatísticas usadas pelo otimizador.
VACUUM ANALYZE;

CALL medicao.prc_medir_plano('BASE', 20);
