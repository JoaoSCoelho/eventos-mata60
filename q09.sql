-- Q09 (RF6, RF12, RF27) Reprodução do preço da inscrição principal: compara o valor registrado
-- no item financeiro (snapshot) com o valor recalculado pela faixa vigente x fator da categoria.
SELECT i.cp_id_inscricao, c.nm_categoria, fx.nm_faixa,
       ROUND(fx.vl_preco_base * c.fator_mult_preco, 2) AS vl_recalculado,
       f.vl_item_financeiro                            AS vl_registrado,
       f.vl_item_financeiro - ROUND(fx.vl_preco_base * c.fator_mult_preco, 2) AS diferenca,
       AVG(f.vl_item_financeiro) OVER (PARTITION BY fx.nm_faixa) AS media_da_faixa
FROM tbl_categoria_inscricao c
JOIN tbl_inscricao i        ON i.ce_categoria = c.cp_id_categoria
JOIN tbl_faixa_inscricao fx ON fx.ce_edicao   = c.ce_edicao
                           AND CAST(i.dt_inscricao AS DATE) BETWEEN fx.dt_inicio_faixa AND fx.dt_fim_faixa
JOIN tbl_item_financeiro f  ON f.ce_inscricao = i.cp_id_inscricao
                           AND f.tp_item_financeiro = 'INSCRICAO'
WHERE c.ce_edicao = 2513
ORDER BY i.cp_id_inscricao
