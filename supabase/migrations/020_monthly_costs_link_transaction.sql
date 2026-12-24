-- Vincula uma conta de custo (luz/água) ao lançamento do Financeiro que a originou, para que editar,
-- cancelar ou excluir o lançamento mantenha o custo em sincronia. Coluna opcional: nada existente muda.
ALTER TABLE monthly_costs ADD COLUMN IF NOT EXISTS transaction_id uuid REFERENCES transactions(id) ON DELETE SET NULL;
CREATE INDEX IF NOT EXISTS idx_monthly_costs_tx ON monthly_costs(transaction_id);
