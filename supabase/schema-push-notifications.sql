-- =========================================================================
-- LOTOLAB — WEB PUSH REAL EM SEGUNDO PLANO (VAPID) — RLS BLINDADO
-- Rodar no SQL Editor do Supabase (projeto kwiagspkzrnculrvtrmp)
-- =========================================================================

CREATE TABLE IF NOT EXISTS public.push_subscriptions (
  endpoint TEXT PRIMARY KEY,
  p256dh TEXT NOT NULL,
  auth TEXT NOT NULL,
  user_id UUID REFERENCES auth.users(id) ON DELETE SET NULL,
  plataforma TEXT DEFAULT 'web',
  preferencias JSONB NOT NULL DEFAULT '{"resultados":true,"acumulados":true,"conteudo":false,"modalidades":["megasena"]}'::jsonb,
  ativo BOOLEAN DEFAULT TRUE,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

ALTER TABLE public.push_subscriptions
  ADD COLUMN IF NOT EXISTS preferencias JSONB NOT NULL
  DEFAULT '{"resultados":true,"acumulados":true,"conteudo":false,"modalidades":["megasena"]}'::jsonb;

ALTER TABLE public.push_subscriptions ENABLE ROW LEVEL SECURITY;

-- Remove qualquer policy aberta antiga (nenhum anon/authenticated edita linhas alheias!)
DROP POLICY IF EXISTS "push_sub_insert" ON public.push_subscriptions;
DROP POLICY IF EXISTS "push_sub_update" ON public.push_subscriptions;
DROP POLICY IF EXISTS "push_sub_select" ON public.push_subscriptions;

-- RPC segura: só grava ou atualiza o endpoint exato apresentado pelo próprio aparelho
CREATE OR REPLACE FUNCTION public.registrar_push_subscription(
  p_endpoint TEXT,
  p_p256dh TEXT,
  p_auth TEXT,
  p_plataforma TEXT,
  p_preferencias JSONB
)
RETURNS BOOLEAN
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  preferencias_validas JSONB;
  modalidades_validas JSONB;
BEGIN
  IF p_endpoint IS NULL OR length(p_endpoint) < 20 OR p_p256dh IS NULL OR p_auth IS NULL THEN
    RETURN FALSE;
  END IF;

  SELECT COALESCE(jsonb_agg(modalidade), '["megasena"]'::jsonb)
    INTO modalidades_validas
    FROM (
      SELECT DISTINCT value AS modalidade
      FROM jsonb_array_elements_text(
        CASE
          WHEN jsonb_typeof(p_preferencias -> 'modalidades') = 'array'
            THEN p_preferencias -> 'modalidades'
          ELSE '[]'::jsonb
        END
      ) AS item(value)
      WHERE value IN ('megasena', 'lotofacil')
    ) AS selecionadas;

  preferencias_validas := jsonb_build_object(
    'resultados', COALESCE(p_preferencias -> 'resultados' = 'true'::jsonb, FALSE),
    'acumulados', COALESCE(p_preferencias -> 'acumulados' = 'true'::jsonb, FALSE),
    'conteudo', COALESCE(p_preferencias -> 'conteudo' = 'true'::jsonb, FALSE),
    'modalidades', modalidades_validas
  );

  INSERT INTO public.push_subscriptions (endpoint, p256dh, auth, user_id, plataforma, preferencias, ativo, updated_at)
  VALUES (p_endpoint, p_p256dh, p_auth, auth.uid(), COALESCE(p_plataforma, 'web'), preferencias_validas, TRUE, NOW())
  ON CONFLICT (endpoint) DO UPDATE
    SET p256dh = EXCLUDED.p256dh,
        auth = EXCLUDED.auth,
        user_id = COALESCE(auth.uid(), public.push_subscriptions.user_id),
        plataforma = EXCLUDED.plataforma,
        preferencias = EXCLUDED.preferencias,
        ativo = TRUE,
        updated_at = NOW();

  RETURN TRUE;
END;
$$;

-- Compatibilidade temporária com versões antigas do app que ainda não enviam preferências.
CREATE OR REPLACE FUNCTION public.registrar_push_subscription(
  p_endpoint TEXT,
  p_p256dh TEXT,
  p_auth TEXT,
  p_plataforma TEXT DEFAULT 'web'
)
RETURNS BOOLEAN
LANGUAGE sql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
  SELECT public.registrar_push_subscription(
    p_endpoint,
    p_p256dh,
    p_auth,
    p_plataforma,
    '{"resultados":true,"acumulados":true,"conteudo":false,"modalidades":["megasena"]}'::jsonb
  );
$$;

CREATE OR REPLACE FUNCTION public.desativar_push_subscription(p_endpoint TEXT)
RETURNS BOOLEAN
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
BEGIN
  IF p_endpoint IS NULL OR length(p_endpoint) < 20 THEN
    RETURN FALSE;
  END IF;
  DELETE FROM public.push_subscriptions
   WHERE endpoint = p_endpoint;
  RETURN TRUE;
END;
$$;

GRANT EXECUTE ON FUNCTION public.registrar_push_subscription(TEXT, TEXT, TEXT, TEXT) TO anon, authenticated;
GRANT EXECUTE ON FUNCTION public.registrar_push_subscription(TEXT, TEXT, TEXT, TEXT, JSONB) TO anon, authenticated;
GRANT EXECUTE ON FUNCTION public.desativar_push_subscription(TEXT) TO anon, authenticated;

CREATE INDEX IF NOT EXISTS idx_push_subscriptions_ativo
  ON public.push_subscriptions (ativo)
  WHERE ativo = TRUE;

CREATE TABLE IF NOT EXISTS public.push_weekly_usage (
  endpoint TEXT PRIMARY KEY REFERENCES public.push_subscriptions(endpoint) ON DELETE CASCADE,
  week_start DATE NOT NULL,
  total INTEGER NOT NULL CHECK (total BETWEEN 1 AND 7),
  resultados_dias DATE[] NOT NULL DEFAULT '{}'::date[],
  conteudo_total INTEGER NOT NULL DEFAULT 0 CHECK (conteudo_total BETWEEN 0 AND 1)
);

ALTER TABLE public.push_weekly_usage
  DROP CONSTRAINT IF EXISTS push_weekly_usage_total_check;

ALTER TABLE public.push_weekly_usage
  ADD CONSTRAINT push_weekly_usage_total_check CHECK (total BETWEEN 1 AND 7);

ALTER TABLE public.push_weekly_usage
  ADD COLUMN IF NOT EXISTS resultados_dias DATE[] NOT NULL DEFAULT '{}'::date[];

ALTER TABLE public.push_weekly_usage
  ADD COLUMN IF NOT EXISTS conteudo_total INTEGER NOT NULL DEFAULT 0
  CHECK (conteudo_total BETWEEN 0 AND 1);

ALTER TABLE public.push_weekly_usage ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.push_weekly_usage FROM PUBLIC, anon, authenticated;

CREATE OR REPLACE FUNCTION public.reservar_push_semanal(
  p_endpoint TEXT,
  p_categoria TEXT,
  p_limite INTEGER DEFAULT 7
)
RETURNS BOOLEAN
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  semana_atual DATE := date_trunc('week', NOW() AT TIME ZONE 'America/Sao_Paulo')::date;
  data_atual DATE := (NOW() AT TIME ZONE 'America/Sao_Paulo')::date;
  total_reservado INTEGER;
BEGIN
  IF p_endpoint IS NULL
     OR length(p_endpoint) < 20
     OR p_categoria IS NULL
     OR p_categoria NOT IN ('resultado', 'acumulado', 'conteudo')
     OR p_limite IS NULL
     OR p_limite < 1
     OR p_limite > 7 THEN
    RAISE EXCEPTION 'Parâmetros inválidos para reserva de notificação.';
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM public.push_subscriptions
    WHERE endpoint = p_endpoint AND ativo = TRUE
  ) THEN
    RETURN FALSE;
  END IF;

  INSERT INTO public.push_weekly_usage (endpoint, week_start, total, resultados_dias, conteudo_total)
  VALUES (
    p_endpoint,
    semana_atual,
    1,
    CASE WHEN p_categoria = 'conteudo' THEN '{}'::date[] ELSE ARRAY[data_atual] END,
    CASE WHEN p_categoria = 'conteudo' THEN 1 ELSE 0 END
  )
  ON CONFLICT (endpoint) DO UPDATE
    SET week_start = EXCLUDED.week_start,
        total = CASE
          WHEN public.push_weekly_usage.week_start = EXCLUDED.week_start
            THEN public.push_weekly_usage.total + 1
          ELSE 1
        END,
        resultados_dias = CASE
          WHEN public.push_weekly_usage.week_start <> EXCLUDED.week_start
            THEN EXCLUDED.resultados_dias
          WHEN p_categoria = 'conteudo'
            THEN public.push_weekly_usage.resultados_dias
          ELSE array_append(public.push_weekly_usage.resultados_dias, data_atual)
        END,
        conteudo_total = CASE
          WHEN public.push_weekly_usage.week_start <> EXCLUDED.week_start
            THEN CASE WHEN p_categoria = 'conteudo' THEN 1 ELSE 0 END
          WHEN p_categoria = 'conteudo'
            THEN public.push_weekly_usage.conteudo_total + 1
          ELSE public.push_weekly_usage.conteudo_total
        END
    WHERE (
        public.push_weekly_usage.week_start <> EXCLUDED.week_start
        OR public.push_weekly_usage.total < p_limite
      )
      AND (
        p_categoria <> 'conteudo'
        OR public.push_weekly_usage.week_start <> EXCLUDED.week_start
        OR public.push_weekly_usage.conteudo_total < 1
      )
      AND (
        p_categoria = 'conteudo'
        OR public.push_weekly_usage.week_start <> EXCLUDED.week_start
        OR (
          public.push_weekly_usage.total - public.push_weekly_usage.conteudo_total < 6
          AND NOT (data_atual = ANY(public.push_weekly_usage.resultados_dias))
        )
      )
  RETURNING total INTO total_reservado;

  RETURN FOUND;
END;
$$;

REVOKE ALL ON FUNCTION public.reservar_push_semanal(TEXT, TEXT, INTEGER) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.reservar_push_semanal(TEXT, TEXT, INTEGER) TO service_role;
