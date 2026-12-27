// supabase/functions/nfe-emitir/index.ts
//
// Emissão de NF-e (modelo 55) via Notaas. A chave da API (NOTAAS_API_KEY) fica SOMENTE aqui, como secret do
// Supabase — nunca no navegador. Ações (POST JSON): { action: 'emitir' | 'status' | 'cancelar', ... }.
// O emitente (ViraGelo), o certificado A1 e o ambiente (homologação/produção) são configurados no PROJETO do Notaas.
//
//   emitir   { orderIds: string[], dryRun?: boolean }  -> monta a NF-e dos pedidos (mesmo cliente) e envia
//   status   { invoiceId: string }                      -> consulta no Notaas e atualiza nfe_invoices/pedidos
//   cancelar { invoiceId: string, motivo: string }      -> cancela (15 a 255 caracteres)

import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const SUPABASE_URL = Deno.env.get("SUPABASE_URL") || "";
const SUPABASE_ANON_KEY = Deno.env.get("SUPABASE_ANON_KEY") || "";
const SERVICE_KEY = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") || "";
const NOTAAS_API_KEY = Deno.env.get("NOTAAS_API_KEY") || "";
const NOTAAS_BASE = Deno.env.get("NOTAAS_BASE_URL") || "https://platform.notaas.com.br/api/v1";

const CORS = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};
const json = (b: unknown, s = 200) => new Response(JSON.stringify(b), { status: s, headers: { ...CORS, "Content-Type": "application/json" } });
const digits = (s: unknown) => String(s ?? "").replace(/\D/g, "");
const round2 = (n: number) => Math.round((n + Number.EPSILON) * 100) / 100;

// Forma de pagamento do pedido -> código tPag da NF-e.
function tPag(method: string | null): string {
  switch (method) {
    case "Dinheiro": return "01";
    case "Cartão de crédito": return "03";
    case "Cartão de débito": return "04";
    case "Pix": return "17";
    case "Boleto": return "15";
    default: return "99"; // "A prazo" e outros
  }
}

async function notaas(path: string, init: RequestInit & { idem?: string } = {}) {
  const headers: Record<string, string> = { "x-api-key": NOTAAS_API_KEY, "Content-Type": "application/json" };
  if (init.idem) headers["Idempotency-Key"] = init.idem;
  const res = await fetch(`${NOTAAS_BASE}${path}`, { method: init.method || "GET", headers, body: init.body });
  const text = await res.text();
  let data: any = null; try { data = text ? JSON.parse(text) : null; } catch { data = { raw: text }; }
  return { ok: res.ok, status: res.status, data };
}
const errMsg = (d: any) => d?.message || d?.error?.message || d?.error || d?.motivo || d?.raw || JSON.stringify(d || {});

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response(null, { headers: CORS });
  try {
    if (req.method !== "POST") return json({ error: "Method not allowed" }, 405);
    if (!SUPABASE_URL || !SERVICE_KEY) return json({ error: "Função não configurada." }, 500);
    if (!NOTAAS_API_KEY) return json({ error: "A chave NOTAAS_API_KEY ainda não foi cadastrada nos secrets do Supabase." }, 500);

    const authHeader = req.headers.get("Authorization") || "";
    const jwt = authHeader.replace("Bearer ", "");
    if (!jwt) return json({ error: "Não autenticado." }, 401);
    const caller = createClient(SUPABASE_URL, SUPABASE_ANON_KEY, { global: { headers: { Authorization: authHeader } } });
    const { data: u, error: uErr } = await caller.auth.getUser(jwt);
    if (uErr || !u?.user) return json({ error: "Sessão inválida." }, 401);
    const { data: role } = await caller.rpc("auth_user_role");
    if (!["admin", "financeiro"].includes(String(role))) return json({ error: "Só administrador ou financeiro pode emitir nota fiscal." }, 403);

    const db = createClient(SUPABASE_URL, SERVICE_KEY);
    const body = await req.json().catch(() => ({}));
    const action = body?.action;

    // ---------------- STATUS ----------------
    if (action === "status") {
      const { data: inv } = await db.from("nfe_invoices").select("*").eq("id", body.invoiceId).single();
      if (!inv) return json({ error: "Nota não encontrada." }, 404);
      if (!inv.provider_invoice_id) return json({ invoice: inv });
      const r = await notaas(`/nfe/invoices/${inv.provider_invoice_id}/status`);
      if (!r.ok) return json({ error: `Notaas: ${errMsg(r.data)}`, invoice: inv }, 502);
      const d = r.data || {};
      const patch: Record<string, unknown> = { status: d.status === "issued" ? "issued" : d.status === "cancelled" ? "cancelled" : d.status === "error" ? "error" : d.status || inv.status, updated_at: new Date().toISOString() };
      if (d.numero != null) patch.number = String(d.numero);
      if (d.serie != null) patch.series = String(d.serie);
      if (d.chaveAcesso) patch.access_key = d.chaveAcesso;
      if (d.protocolo) patch.protocol = d.protocolo;
      if (d.pdfUrl) patch.pdf_url = d.pdfUrl;
      if (d.xmlUrl) patch.xml_url = d.xmlUrl;
      if (d.status === "issued" && !inv.issued_at) patch.issued_at = d.dataRecebimento || new Date().toISOString();
      if (d.status === "error") patch.error_message = `${d.codigoStatus ? d.codigoStatus + " — " : ""}${d.motivo || "erro na emissão"}`;
      if (d.status === "cancelled") patch.cancelled_at = d.cancelledAt || new Date().toISOString();
      const { data: upd } = await db.from("nfe_invoices").update(patch).eq("id", inv.id).select().single();
      // Nota com erro ou cancelada libera os pedidos para uma nova emissão.
      if (patch.status === "error" || patch.status === "cancelled") await db.from("orders").update({ nfe_invoice_id: null }).eq("nfe_invoice_id", inv.id);
      return json({ invoice: upd });
    }

    // ---------------- CANCELAR ----------------
    if (action === "cancelar") {
      const motivo = String(body.motivo || "").trim();
      if (motivo.length < 15 || motivo.length > 255) return json({ error: "O motivo do cancelamento precisa ter de 15 a 255 caracteres." }, 400);
      const { data: inv } = await db.from("nfe_invoices").select("*").eq("id", body.invoiceId).single();
      if (!inv || inv.status !== "issued") return json({ error: "Só dá para cancelar uma nota já emitida." }, 400);
      const r = await notaas(`/nfe/cancelar`, { method: "POST", body: JSON.stringify({ invoiceId: inv.provider_invoice_id, motivo }) });
      if (!r.ok) return json({ error: `Notaas: ${errMsg(r.data)}` }, 502);
      await db.from("nfe_invoices").update({ cancel_reason: motivo, updated_at: new Date().toISOString() }).eq("id", inv.id);
      return json({ ok: true, message: "Cancelamento enviado. Atualize o status em instantes." });
    }

    // ---------------- EMITIR ----------------
    if (action !== "emitir") return json({ error: "Ação inválida." }, 400);
    const orderIds: string[] = Array.isArray(body.orderIds) ? body.orderIds : [];
    if (!orderIds.length) return json({ error: "Selecione ao menos um pedido." }, 400);

    const { data: orders } = await db.from("orders").select("*").in("id", orderIds).is("deleted_at", null);
    if (!orders || orders.length !== orderIds.length) return json({ error: "Algum pedido não foi encontrado." }, 404);
    if (new Set(orders.map((o: any) => o.client_id)).size !== 1) return json({ error: "Todos os pedidos precisam ser do mesmo cliente." }, 400);
    for (const o of orders) {
      if (o.status !== "entregue") return json({ error: `O pedido #${o.order_number} ainda não foi entregue.` }, 400);
      if (o.nfe_invoice_id) return json({ error: `O pedido #${o.order_number} já tem nota fiscal.` }, 400);
    }

    const { data: client } = await db.from("clients").select("*").eq("id", orders[0].client_id).single();
    const { data: co } = await db.from("company_settings").select("*").limit(1).single();
    if (!client || !co) return json({ error: "Cliente ou dados da empresa não encontrados." }, 404);

    // Valida dados fiscais do destinatário (mesmas regras do cadastro).
    const pt = client.person_type || (digits(client.cnpj) ? "pj" : digits(client.cpf) ? "pf" : null);
    const miss: string[] = [];
    if (!pt) miss.push("tipo de pessoa");
    if (pt === "pj" && digits(client.cnpj).length !== 14) miss.push("CNPJ");
    if (pt === "pf" && digits(client.cpf).length !== 11) miss.push("CPF");
    if (pt === "pj" && !["1", "2", "9"].includes(String(client.ie_indicator))) miss.push("indicador de IE");
    if (pt === "pj" && String(client.ie_indicator) === "1" && !digits(client.state_registration)) miss.push("Inscrição Estadual");
    if (digits(client.cep).length !== 8) miss.push("CEP");
    if (!client.address) miss.push("endereço");
    if (!client.number) miss.push("número");
    if (!client.neighborhood) miss.push("bairro");
    if (!client.city) miss.push("cidade");
    if (!client.state) miss.push("UF");
    if (digits(client.city_ibge).length !== 7) miss.push("código IBGE");
    if (miss.length) return json({ error: `Cliente com dados fiscais incompletos: ${miss.join(", ")}.` }, 400);

    const { data: orderItems } = await db.from("order_items").select("*").in("order_id", orderIds);
    const prodIds = [...new Set((orderItems || []).map((i: any) => i.stock_item_id))];
    const { data: prods } = await db.from("stock_items").select("*").in("id", prodIds);
    const prodById: Record<string, any> = {}; (prods || []).forEach((p: any) => (prodById[p.id] = p));

    // Itens: soma por produto. O desconto do pedido é rateado no valor unitário para o total da nota fechar com o pedido.
    const orderDiscountTotal = orders.reduce((s: number, o: any) => s + Number(o.discount || 0), 0);
    const gross = (orderItems || []).reduce((s: number, i: any) => s + Number(i.qty) * Number(i.unit_price), 0);
    const factor = gross > 0 ? (gross - orderDiscountTotal) / gross : 1;
    const byProd: Record<string, { qty: number; total: number }> = {};
    for (const i of orderItems || []) {
      const t = Number(i.qty) * Number(i.unit_price) * factor;
      const b = (byProd[i.stock_item_id] = byProd[i.stock_item_id] || { qty: 0, total: 0 });
      b.qty += Number(i.qty); b.total += t;
    }
    const items = Object.entries(byProd).map(([pid, b]) => {
      const p = prodById[pid] || {};
      const total = round2(b.total);
      return {
        codigo: p.code || String(pid).slice(0, 8), descricao: p.name || "Gelo", ncm: digits(p.fiscal_ncm || co.fiscal_default_ncm || "22019000"),
        cfop: digits(p.fiscal_cfop || co.fiscal_default_cfop || "5102"), unidade: "UN", quantidade: b.qty,
        valorUnitario: Math.round((total / b.qty) * 1e10) / 1e10, valorTotal: total, origem: 0, csosn: digits(p.fiscal_csosn || co.fiscal_default_csosn || "102"),
      };
    });
    const freight = round2(orders.reduce((s: number, o: any) => s + Number(o.freight_amount || 0), 0));
    // Ajuste de centavos: garante soma dos itens = (itens - desconto).
    const target = round2(gross - orderDiscountTotal);
    const sumItems = round2(items.reduce((s, i) => s + i.valorTotal, 0));
    if (items.length && sumItems !== target) { const d = round2(target - sumItems); items[0].valorTotal = round2(items[0].valorTotal + d); items[0].valorUnitario = Math.round((items[0].valorTotal / items[0].quantidade) * 1e10) / 1e10; }
    const totalNota = round2(target + freight);

    const sameUF = String(client.state).toUpperCase() === String(co.fiscal_uf || "SC").toUpperCase();
    const isPJ = pt === "pj";
    const ieInd = isPJ ? Number(client.ie_indicator) : 9;
    const payMethods = [...new Set(orders.map((o: any) => o.payment_method))];
    const payload: Record<string, unknown> = {
      modelo: 55, serie: Number(co.fiscal_nfe_series || 1), naturezaOperacao: "Venda de mercadoria",
      dataEmissao: new Date().toISOString(), tipoOperacao: 1, finalidade: 1,
      consumidorFinal: isPJ ? (ieInd === 9 ? 1 : 0) : 1, destinoOperacao: sameUF ? 1 : 2,
      presencaComprador: 9, indicadorIntermediador: 0,
      valorFrete: freight, transporte: { modalidadeFrete: freight > 0 ? 0 : 9 },
      dest: {
        ...(isPJ ? { cnpj: digits(client.cnpj), nome: client.legal_name || client.company || client.name } : { cpf: digits(client.cpf), nome: client.name }),
        indicadorIE: ieInd, ...(isPJ && ieInd === 1 ? { ie: digits(client.state_registration) } : {}),
        ...(client.email ? { email: client.email } : {}),
        endereco: { logradouro: client.address, numero: client.number, bairro: client.neighborhood, codigoMunicipio: digits(client.city_ibge), cidade: client.city, uf: String(client.state).toUpperCase(), cep: digits(client.cep), ...(client.complement ? { complemento: client.complement } : {}) },
      },
      items,
      pagamentos: [{ tipoPagamento: payMethods.length === 1 ? tPag(payMethods[0] as string) : "99", valor: totalNota }],
    };
    // (Em homologação, o destinatário da NF-e de teste leva a observação oficial automaticamente pelo Notaas.)

    if (body.dryRun) {
      const r = await notaas(`/nfe/emitir?dryRun=true`, { method: "POST", body: JSON.stringify(payload) });
      return json({ dryRun: true, ok: r.ok, status: r.status, response: r.data, payload });
    }

    const idem = `viragelo-${[...orderIds].sort().join("-")}`.slice(0, 120);
    const { data: inv, error: insErr } = await db.from("nfe_invoices").insert({
      provider: "notaas", client_id: client.id, order_ids: orderIds, status: "queued", environment: co.fiscal_environment || "homologacao",
      total: totalNota, created_by: u.user.id,
    }).select().single();
    if (insErr || !inv) return json({ error: `Não consegui registrar a nota: ${insErr?.message}` }, 500);
    // Reserva os pedidos (evita emitir duas vezes a mesma entrega).
    await db.from("orders").update({ nfe_invoice_id: inv.id }).in("id", orderIds);

    const r = await notaas(`/nfe/emitir`, { method: "POST", body: JSON.stringify(payload), idem });
    if (!r.ok) {
      await db.from("nfe_invoices").update({ status: "error", error_message: errMsg(r.data), updated_at: new Date().toISOString() }).eq("id", inv.id);
      await db.from("orders").update({ nfe_invoice_id: null }).eq("nfe_invoice_id", inv.id);
      return json({ error: `O emissor recusou a nota: ${errMsg(r.data)}`, details: r.data }, 422);
    }
    const providerId = r.data?.invoiceId || r.data?.id || null;
    const { data: upd } = await db.from("nfe_invoices").update({ provider_invoice_id: providerId, status: "processing", updated_at: new Date().toISOString() }).eq("id", inv.id).select().single();
    return json({ invoice: upd, queued: true });
  } catch (e) {
    console.error("nfe-emitir:", e);
    return json({ error: "Erro inesperado ao processar a nota fiscal." }, 500);
  }
});
