/* =====================================================================
   EventOS - Marco 2 - PLANO 1 - B-tree simples nas chaves estrangeiras
   ---------------------------------------------------------------------
   Justificativa: o PostgreSQL cria índice automaticamente para PRIMARY KEY e
   UNIQUE, mas NÃO para FOREIGN KEY. Toda junção feita no sentido
   "pai -> filhos" (edição -> categorias -> inscrições -> itens -> pagamentos)
   precisa ler a tabela filha inteira (Seq Scan) se a coluna ce_* não tiver
   índice. FKs já cobertas pela 1a coluna de uma PK/UNIQUE ficam de fora:
   tbl_categoria_inscricao(ce_edicao), tbl_faixa_inscricao(ce_edicao),
   tbl_associacao_sbtc(ce_pessoa), tbl_regra_reembolso(ce_edicao),
   tbl_atividade_categoria(ce_atividade), tbl_inscricao_atividade(ce_inscricao),
   tbl_pagamento(ce_pagamento_reembolsado).
   Cada plano é medido isoladamente: o script cria seus índices, mede e,
   ao final, remove os próprios índices (DROP INDEX), deixando a base como
   no baseline para o plano seguinte.
   ===================================================================== */

-- (1) criação dos índices do plano
CREATE INDEX idx_p1_edicao_evento ON tbl_edicao_evento (ce_evento);
CREATE INDEX idx_p1_edicao_agregadora ON tbl_edicao_evento (ce_edicao_agregadora);
CREATE INDEX idx_p1_inscricao_pessoa ON tbl_inscricao (ce_pessoa);
CREATE INDEX idx_p1_inscricao_categoria ON tbl_inscricao (ce_categoria);
CREATE INDEX idx_p1_atividade_edicao ON tbl_atividade (ce_edicao);
CREATE INDEX idx_p1_ativcat_categoria ON tbl_atividade_categoria (ce_categoria);
CREATE INDEX idx_p1_inscrativ_atividade ON tbl_inscricao_atividade (ce_atividade);
CREATE INDEX idx_p1_item_inscricao ON tbl_item_financeiro (ce_inscricao);
CREATE INDEX idx_p1_pagamento_item ON tbl_pagamento (ce_item_financeiro);

-- (2) registro dos índices do plano (usado na análise de uso)
DELETE FROM medicao.tbl_indice_plano WHERE cd_plano = 'P1';
INSERT INTO medicao.tbl_indice_plano (cd_plano, nm_indice, nm_tabela, ds_colunas) VALUES
    ('P1', 'idx_p1_edicao_evento', 'tbl_edicao_evento', 'ce_evento'),
    ('P1', 'idx_p1_edicao_agregadora', 'tbl_edicao_evento', 'ce_edicao_agregadora'),
    ('P1', 'idx_p1_inscricao_pessoa', 'tbl_inscricao', 'ce_pessoa'),
    ('P1', 'idx_p1_inscricao_categoria', 'tbl_inscricao', 'ce_categoria'),
    ('P1', 'idx_p1_atividade_edicao', 'tbl_atividade', 'ce_edicao'),
    ('P1', 'idx_p1_ativcat_categoria', 'tbl_atividade_categoria', 'ce_categoria'),
    ('P1', 'idx_p1_inscrativ_atividade', 'tbl_inscricao_atividade', 'ce_atividade'),
    ('P1', 'idx_p1_item_inscricao', 'tbl_item_financeiro', 'ce_inscricao'),
    ('P1', 'idx_p1_pagamento_item', 'tbl_pagamento', 'ce_item_financeiro');

-- (3) estatísticas atualizadas e medição (aquecimento + 20 execuções por consulta)
ANALYZE;
CALL medicao.prc_medir_plano('P1', 20);

-- (4) remoção dos índices do plano
DROP INDEX idx_p1_edicao_evento;
DROP INDEX idx_p1_edicao_agregadora;
DROP INDEX idx_p1_inscricao_pessoa;
DROP INDEX idx_p1_inscricao_categoria;
DROP INDEX idx_p1_atividade_edicao;
DROP INDEX idx_p1_ativcat_categoria;
DROP INDEX idx_p1_inscrativ_atividade;
DROP INDEX idx_p1_item_inscricao;
DROP INDEX idx_p1_pagamento_item;
