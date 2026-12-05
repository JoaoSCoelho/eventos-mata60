/* =====================================================================
   EventOS - Marco 2 - PLANO 2 - B-tree simples nos atributos de seleção
   ---------------------------------------------------------------------
   Justificativa: indexa as colunas que aparecem nos predicados de seleção
   (sigma) e de intervalo das consultas - datas de inscrição, confirmação e
   criação de pagamento, tipo de item e de pagamento, cancelamento.
   Testa a hipótese "indexar o que está no WHERE" sem tratar as junções.
   Cada plano é medido isoladamente: o script cria seus índices, mede e,
   ao final, remove os próprios índices (DROP INDEX), deixando a base como
   no baseline para o plano seguinte.
   ===================================================================== */

-- (1) criação dos índices do plano
CREATE INDEX idx_p2_inscricao_dt ON tbl_inscricao (dt_inscricao);
CREATE INDEX idx_p2_edicao_dt_inicio ON tbl_edicao_evento (dt_inicio_evento);
CREATE INDEX idx_p2_item_tipo ON tbl_item_financeiro (tp_item_financeiro);
CREATE INDEX idx_p2_item_cancelamento ON tbl_item_financeiro (dt_cancelamento);
CREATE INDEX idx_p2_pagamento_confirmacao ON tbl_pagamento (dt_confirmacao);
CREATE INDEX idx_p2_pagamento_criacao ON tbl_pagamento (dt_criacao);
CREATE INDEX idx_p2_pagamento_tipo ON tbl_pagamento (tp_pagamento);

-- (2) registro dos índices do plano (usado na análise de uso)
DELETE FROM medicao.tbl_indice_plano WHERE cd_plano = 'P2';
INSERT INTO medicao.tbl_indice_plano (cd_plano, nm_indice, nm_tabela, ds_colunas) VALUES
    ('P2', 'idx_p2_inscricao_dt', 'tbl_inscricao', 'dt_inscricao'),
    ('P2', 'idx_p2_edicao_dt_inicio', 'tbl_edicao_evento', 'dt_inicio_evento'),
    ('P2', 'idx_p2_item_tipo', 'tbl_item_financeiro', 'tp_item_financeiro'),
    ('P2', 'idx_p2_item_cancelamento', 'tbl_item_financeiro', 'dt_cancelamento'),
    ('P2', 'idx_p2_pagamento_confirmacao', 'tbl_pagamento', 'dt_confirmacao'),
    ('P2', 'idx_p2_pagamento_criacao', 'tbl_pagamento', 'dt_criacao'),
    ('P2', 'idx_p2_pagamento_tipo', 'tbl_pagamento', 'tp_pagamento');

-- (3) estatísticas atualizadas e medição (aquecimento + 20 execuções por consulta)
ANALYZE;
CALL medicao.prc_medir_plano('P2', 20);

-- (4) remoção dos índices do plano
DROP INDEX idx_p2_inscricao_dt;
DROP INDEX idx_p2_edicao_dt_inicio;
DROP INDEX idx_p2_item_tipo;
DROP INDEX idx_p2_item_cancelamento;
DROP INDEX idx_p2_pagamento_confirmacao;
DROP INDEX idx_p2_pagamento_criacao;
DROP INDEX idx_p2_pagamento_tipo;
