-- Demanda não atendida (pedidos que chegaram mas não foram lançados por falta de estoque/produção)
-- e lembretes livres com antecedência. Tabelas NOVAS e independentes: não alteram estoque, financeiro
-- nem faturamento, e nada do que já está cadastrado muda.
CREATE TABLE IF NOT EXISTS unmet_demand (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  demand_date date NOT NULL DEFAULT current_date,
  client_id uuid REFERENCES clients(id) ON DELETE SET NULL,
  client_name text,
  product_id uuid REFERENCES stock_items(id) ON DELETE SET NULL,
  product_name text,
  qty numeric(14,2) NOT NULL CHECK (qty > 0),
  reason text NOT NULL DEFAULT 'sem_estoque' CHECK (reason IN ('sem_estoque','sem_producao','sem_entregador','outro')),
  notes text,
  created_by uuid REFERENCES auth.users(id) ON DELETE SET NULL DEFAULT auth.uid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  deleted_at timestamptz
);
CREATE INDEX IF NOT EXISTS idx_unmet_demand_date ON unmet_demand(demand_date) WHERE deleted_at IS NULL;

CREATE TABLE IF NOT EXISTS reminders (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  event_date date NOT NULL,
  title text NOT NULL,
  notes text,
  lead_days integer NOT NULL DEFAULT 21 CHECK (lead_days BETWEEN 0 AND 365),
  done boolean NOT NULL DEFAULT false,
  created_by uuid REFERENCES auth.users(id) ON DELETE SET NULL DEFAULT auth.uid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  deleted_at timestamptz
);
CREATE INDEX IF NOT EXISTS idx_reminders_event ON reminders(event_date) WHERE deleted_at IS NULL;

ALTER TABLE unmet_demand ENABLE ROW LEVEL SECURITY;
ALTER TABLE reminders ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS p_read ON unmet_demand;
CREATE POLICY p_read ON unmet_demand FOR SELECT USING (auth.uid() IS NOT NULL);
DROP POLICY IF EXISTS p_write ON unmet_demand;
CREATE POLICY p_write ON unmet_demand FOR ALL USING (auth_user_role() IN ('admin','operacional')) WITH CHECK (auth_user_role() IN ('admin','operacional'));
DROP POLICY IF EXISTS p_read ON reminders;
CREATE POLICY p_read ON reminders FOR SELECT USING (auth.uid() IS NOT NULL);
DROP POLICY IF EXISTS p_write ON reminders;
CREATE POLICY p_write ON reminders FOR ALL USING (auth_user_role() IN ('admin','operacional')) WITH CHECK (auth_user_role() IN ('admin','operacional'));
