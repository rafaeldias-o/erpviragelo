-- Fichas técnicas dos pacotes de gelo em cubos 3kg e 15kg: 1 embalagem por pacote (o preço vem do item de
-- embalagem no Estoque). Água e energia entram sozinhas, pelas contas lançadas em Custos.
-- Rodar DEPOIS das migrações 021 e 022. Só INSERE linhas novas em product_recipe_lines; não altera produtos,
-- estoque nem custos. Produtos que já têm ficha são ignorados.
--
-- DEPOIS de rodar, ajuste no app (Estoque), pelo botão de editar de cada embalagem — assim o histórico de custo
-- é registrado e as margens passadas não mudam:
--   Embalagem 3kg  -> custo R$ 0,42  e quantidade 12466
--   Embalagem 15kg -> custo R$ 2,05  (informe a quantidade em estoque)

-- PASSO 1 — CONFIRA (cada consulta deve trazer exatamente 1 produto e 1 embalagem):
SELECT 'produto 3kg' AS tipo, id, name FROM stock_items WHERE category='produto_acabado' AND deleted_at IS NULL AND name ILIKE '%cubos 3kg%'
UNION ALL
SELECT 'embalagem 3kg', id, name FROM stock_items WHERE category='materia_prima' AND deleted_at IS NULL AND name ILIKE 'embalagem 3kg%'
UNION ALL
SELECT 'produto 15kg', id, name FROM stock_items WHERE category='produto_acabado' AND deleted_at IS NULL AND name ILIKE '%cubos 15kg%'
UNION ALL
SELECT 'embalagem 15kg', id, name FROM stock_items WHERE category='materia_prima' AND deleted_at IS NULL AND name ILIKE 'embalagem 15kg%';

-- PASSO 2 — se o passo 1 está certo, rode os dois INSERTs:
INSERT INTO product_recipe_lines (product_id, ingredient_id, qty, mode)
SELECT p.id, i.id, 1, 'per_pack'
FROM stock_items p
JOIN stock_items i ON i.category='materia_prima' AND i.deleted_at IS NULL AND i.name ILIKE 'embalagem 3kg%'
WHERE p.category='produto_acabado' AND p.deleted_at IS NULL AND p.name ILIKE '%cubos 3kg%'
  AND NOT EXISTS (SELECT 1 FROM product_recipe_lines r WHERE r.product_id = p.id);

INSERT INTO product_recipe_lines (product_id, ingredient_id, qty, mode)
SELECT p.id, i.id, 1, 'per_pack'
FROM stock_items p
JOIN stock_items i ON i.category='materia_prima' AND i.deleted_at IS NULL AND i.name ILIKE 'embalagem 15kg%'
WHERE p.category='produto_acabado' AND p.deleted_at IS NULL AND p.name ILIKE '%cubos 15kg%'
  AND NOT EXISTS (SELECT 1 FROM product_recipe_lines r WHERE r.product_id = p.id);
