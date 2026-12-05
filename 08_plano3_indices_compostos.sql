/* =====================================================================
   EventOS - Marco 2 - PLANO 3 - B-tree compostos orientados às consultas
   ---------------------------------------------------------------------
   Justificativa: cada índice combina, na ordem certa, a coluna de junção
   (igualdade) seguida da coluna de filtro/ordenação (intervalo) usada pela
   mesma consulta. A 1a coluna também atende às junções do Plano 1, e a 2a
   evita ler linhas que seriam descartadas pelo filtro.
   Cada plano é medido isoladamente: o script cria seus índices, mede e,
   ao final, remove os próprios índices (DROP INDEX), deixando a base como
   no baseline para o plano seguinte.
   ===================================================================== */

-- (1) criação dos índices do plano
CREATE INDEX idx_p3_edicao_evento_inicio ON tbl_edicao_evento (ce_evento, dt_inicio_evento);
CREATE INDEX idx_p3_inscricao_categoria_dt ON tbl_inscricao (ce_categoria, dt_inscricao);
CREATE INDEX idx_p3_inscricao_pessoa_dt ON tbl_inscricao (ce_pessoa, dt_inscricao);
CREATE INDEX idx_p3_atividade_edicao_inicio ON tbl_atividade (ce_edicao, dt_inicio);
CREATE INDEX idx_p3_inscrativ_ativ_cancel ON tbl_inscricao_atividade (ce_atividade, dt_cancelamento);
CREATE INDEX idx_p3_item_inscricao_tipo ON tbl_item_financeiro (ce_inscricao, tp_item_financeiro);
CREATE INDEX idx_p3_pagamento_item_conf ON tbl_pagamento (ce_item_financeiro, dt_confirmacao);
CREATE INDEX idx_p3_pagamento_conf_criacao ON tbl_pagamento (dt_confirmacao, dt_criacao);

-- (2) registro dos índices do plano (usado na análise de uso)
DELETE FROM medicao.tbl_indice_plano WHERE cd_plano = 'P3';
INSERT INTO medicao.tbl_indice_plano (cd_plano, nm_indice, nm_tabela, ds_colunas) VALUES
    ('P3', 'idx_p3_edicao_evento_inicio', 'tbl_edicao_evento', 'ce_evento, dt_inicio_evento'),
    ('P3', 'idx_p3_inscricao_categoria_dt', 'tbl_inscricao', 'ce_categoria, dt_inscricao'),
    ('P3', 'idx_p3_inscricao_pessoa_dt', 'tbl_inscricao', 'ce_pessoa, dt_inscricao'),
    ('P3', 'idx_p3_atividade_edicao_inicio', 'tbl_atividade', 'ce_edicao, dt_inicio'),
    ('P3', 'idx_p3_inscrativ_ativ_cancel', 'tbl_inscricao_atividade', 'ce_atividade, dt_cancelamento'),
    ('P3', 'idx_p3_item_inscricao_tipo', 'tbl_item_financeiro', 'ce_inscricao, tp_item_financeiro'),
    ('P3', 'idx_p3_pagamento_item_conf', 'tbl_pagamento', 'ce_item_financeiro, dt_confirmacao'),
    ('P3', 'idx_p3_pagamento_conf_criacao', 'tbl_pagamento', 'dt_confirmacao, dt_criacao');

-- (3) estatísticas atualizadas e medição (aquecimento + 20 execuções por consulta)
ANALYZE;
CALL medicao.prc_medir_plano('P3', 20);

-- (4) remoção dos índices do plano
DROP INDEX idx_p3_edicao_evento_inicio;
DROP INDEX idx_p3_inscricao_categoria_dt;
DROP INDEX idx_p3_inscricao_pessoa_dt;
DROP INDEX idx_p3_atividade_edicao_inicio;
DROP INDEX idx_p3_inscrativ_ativ_cancel;
DROP INDEX idx_p3_item_inscricao_tipo;
DROP INDEX idx_p3_pagamento_item_conf;
DROP INDEX idx_p3_pagamento_conf_criacao;
