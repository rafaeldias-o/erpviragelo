-- Notas fiscais (NF-e): registro das notas emitidas e vínculo com os pedidos. Só ACRESCENTA estruturas.
CREATE TABLE IF NOT EXISTS nfe_invoices (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  provider text NOT NULL DEFAULT 'notaas',
  provider_invoice_id text,
  client_id uuid,
  order_ids uuid[] NOT NULL DEFAULT '{}',
  status text NOT NULL DEFAULT 'queued',      -- queued | processing | issued | error | cancelled
  environment text,                           -- homologacao | producao
  number text, series text, access_key text, protocol text,
  total numeric(12,2),
  pdf_url text, xml_url text,
  error_message text,
  cancel_reason text, cancelled_at timestamptz,
  created_by uuid,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  issued_at timestamptz
);
ALTER TABLE nfe_invoices ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS nfe_read ON nfe_invoices;
CREATE POLICY nfe_read ON nfe_invoices FOR SELECT TO authenticated USING (true);
-- Escrita: somente pela função do servidor (service role). Nenhuma policy de INSERT/UPDATE para usuários.

ALTER TABLE orders ADD COLUMN IF NOT EXISTS nfe_invoice_id uuid;
ALTER TABLE orders ADD COLUMN IF NOT EXISTS nfe_dispensed boolean NOT NULL DEFAULT false;  -- "não precisa de nota"
ALTER TABLE company_settings ADD COLUMN IF NOT EXISTS fiscal_start_date date DEFAULT '2027-01-01'; -- avisos de "pendente de nota" só a partir daqui
ALTER TABLE company_settings ADD COLUMN IF NOT EXISTS fiscal_auto_emit_pj boolean NOT NULL DEFAULT false;
