-- Ficha técnica dos produtos + histórico de custo dos itens de estoque.
-- Tabelas NOVAS e independentes: nada do que já está cadastrado é alterado. Sem ficha técnica, cada produto
-- continua usando o custo cadastrado como antes.

-- Ficha técnica: o que entra em 1 pacote de um produto (base de sabor, embalagem...).
--   mode 'per_pack' = qty por pacote;  'per_kg' = qty por kg de gelo do pacote (ex.: 20 g de base por litro).
-- Água e energia NÃO entram aqui: vêm das contas lançadas em Financeiro > Custos, diluídas por kg produzido.
CREATE TABLE IF NOT EXISTS product_recipe_lines (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  product_id uuid NOT NULL REFERENCES stock_items(id) ON DELETE CASCADE,
  ingredient_id uuid NOT NULL REFERENCES stock_items(id),
  qty numeric(14,6) NOT NULL CHECK (qty >= 0),
  mode text NOT NULL DEFAULT 'per_pack' CHECK (mode IN ('per_pack','per_kg')),
  created_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS idx_recipe_lines_product ON product_recipe_lines(product_id);

-- Histórico de custo: cada alteração de custo de um item vale a partir de uma data, então mudar o preço de uma
-- matéria-prima (ou o custo de um produto) não reescreve as margens de meses anteriores.
CREATE TABLE IF NOT EXISTS stock_item_cost_history (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  stock_item_id uuid NOT NULL REFERENCES stock_items(id) ON DELETE CASCADE,
  cost_price numeric(14,4) NOT NULL CHECK (cost_price >= 0),
  effective_from date NOT NULL,
  created_by uuid REFERENCES auth.users(id) ON DELETE SET NULL DEFAULT auth.uid(),
  created_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS idx_cost_history_item ON stock_item_cost_history(stock_item_id, effective_from);

ALTER TABLE product_recipe_lines ENABLE ROW LEVEL SECURITY;
ALTER TABLE stock_item_cost_history ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS p_read ON product_recipe_lines;
CREATE POLICY p_read ON product_recipe_lines FOR SELECT USING (auth.uid() IS NOT NULL);
DROP POLICY IF EXISTS p_write ON product_recipe_lines;
CREATE POLICY p_write ON product_recipe_lines FOR ALL USING (auth_user_role() IN ('admin','operacional')) WITH CHECK (auth_user_role() IN ('admin','operacional'));
DROP POLICY IF EXISTS p_read ON stock_item_cost_history;
CREATE POLICY p_read ON stock_item_cost_history FOR SELECT USING (auth.uid() IS NOT NULL);
DROP POLICY IF EXISTS p_write ON stock_item_cost_history;
CREATE POLICY p_write ON stock_item_cost_history FOR ALL USING (auth_user_role() IN ('admin','operacional')) WITH CHECK (auth_user_role() IN ('admin','operacional'));
