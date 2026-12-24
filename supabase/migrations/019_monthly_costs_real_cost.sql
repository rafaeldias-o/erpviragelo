-- Custos reais por período de leitura (energia, água e outros custos variáveis).
-- Tabela NOVA e independente: não altera pedidos, estoque, transações nem o custo cadastrado dos produtos.
-- Sem nenhuma linha aqui, o sistema continua usando o custo estimado (stock_items.cost_price) como antes.
CREATE TABLE IF NOT EXISTS monthly_costs (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  category text NOT NULL,                       -- 'energia' | 'agua' | texto livre (gás, diesel...)
  period_start date NOT NULL,                   -- início da leitura/consumo coberto pela conta
  period_end date NOT NULL,                     -- fim da leitura/consumo
  amount_total numeric(12,2) NOT NULL CHECK (amount_total >= 0),
  amount_fixed numeric(12,2) NOT NULL DEFAULT 0 CHECK (amount_fixed >= 0),  -- parte que não varia com a produção
  production_share_pct numeric(5,2) NOT NULL DEFAULT 100 CHECK (production_share_pct BETWEEN 0 AND 100),
  notes text,
  created_by uuid REFERENCES auth.users(id) ON DELETE SET NULL DEFAULT auth.uid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  deleted_at timestamptz,
  CONSTRAINT monthly_costs_period_check CHECK (period_end >= period_start),
  CONSTRAINT monthly_costs_fixed_check CHECK (amount_fixed <= amount_total)
);
CREATE INDEX IF NOT EXISTS idx_monthly_costs_cat_end ON monthly_costs(category, period_end DESC);

ALTER TABLE monthly_costs ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS p_read ON monthly_costs;
CREATE POLICY p_read ON monthly_costs FOR SELECT USING (auth.uid() IS NOT NULL);
DROP POLICY IF EXISTS p_insert ON monthly_costs;
CREATE POLICY p_insert ON monthly_costs FOR INSERT WITH CHECK (auth_user_role() IN ('admin','financeiro'));
DROP POLICY IF EXISTS p_update ON monthly_costs;
CREATE POLICY p_update ON monthly_costs FOR UPDATE USING (auth_user_role() IN ('admin','financeiro')) WITH CHECK (auth_user_role() IN ('admin','financeiro'));

-- Preferências: janela da média (1, 3 ou 6 contas/meses) e liga/desliga do custo real.
ALTER TABLE company_settings ADD COLUMN IF NOT EXISTS cost_window_months integer NOT NULL DEFAULT 3;
ALTER TABLE company_settings DROP CONSTRAINT IF EXISTS company_settings_cost_window_check;
ALTER TABLE company_settings ADD CONSTRAINT company_settings_cost_window_check CHECK (cost_window_months IN (1,3,6));
ALTER TABLE company_settings ADD COLUMN IF NOT EXISTS use_real_costs boolean NOT NULL DEFAULT true;
