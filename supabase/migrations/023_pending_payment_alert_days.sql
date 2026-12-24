-- Dias sem pagamento para alertar em Notificações (pedidos entregues com "Pagará depois").
-- Opcional: sem esta coluna o app usa 7 dias e só não consegue salvar a mudança.
ALTER TABLE company_settings ADD COLUMN IF NOT EXISTS pending_payment_alert_days integer DEFAULT 7;
