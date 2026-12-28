
-- ============================================================================
-- SiteSentra — PostgreSQL schema and Row Level Security
--
-- Purpose:
--   1. Define the database schema.
--   2. Provide RLS policies for appropriately restricted, non-owner roles.
--   3. Support Supabase JWT identity through auth.uid().
--   4. Support local PostgreSQL RLS verification.
--
-- Architecture:
--   SiteSentra currently uses Neon PostgreSQL with Drizzle ORM.
--   This file does not configure the application's database connection.
--
--   PostgreSQL table owners normally bypass RLS unless FORCE ROW LEVEL
--   SECURITY is enabled. Roles with BYPASSRLS also bypass RLS.
--
--   The application must independently enforce ownership using the
--   authenticated server-side session user ID in relevant queries.
--
--   FORCE ROW LEVEL SECURITY is intentionally not enabled.
--
-- Policy model:
--   users:
--     SELECT and INSERT restricted to the authenticated user's ID.
--     No UPDATE or DELETE policies.
--
--   sessions:
--     No public-role policies.
--     Session operations remain on the trusted server-side path.
--
--   scan_reports:
--     SELECT, INSERT and DELETE restricted to the authenticated user.
--     No UPDATE policy.
--
-- Important:
--   RLS policies control rows, not individual columns.
--   SQL privileges must also be configured for each database role.
--
--   CREATE TABLE IF NOT EXISTS does not migrate or reconcile existing tables.
--   Review the existing schema, roles, grants and policies before applying
--   this file to an existing or production database.
-- ============================================================================


-- ============================================================================
-- 1. AUTH UID COMPATIBILITY
-- ============================================================================

-- Supabase provides auth.uid().
-- Create a compatible implementation on plain PostgreSQL only when
-- an equivalent zero-argument UUID function does not already exist.

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1
    FROM pg_namespace
    WHERE nspname = 'auth'
  ) THEN
    CREATE SCHEMA auth;
  END IF;

  IF NOT EXISTS (
    SELECT 1
    FROM pg_proc p
    JOIN pg_namespace n ON n.oid = p.pronamespace
    WHERE n.nspname = 'auth'
      AND p.proname = 'uid'
      AND pg_get_function_identity_arguments(p.oid) = ''
  ) THEN
    CREATE FUNCTION auth.uid()
    RETURNS uuid
    LANGUAGE sql
    STABLE
    AS $fn$
      SELECT NULLIF(
        current_setting('request.jwt.claim.sub', true),
        ''
      )::uuid;
    $fn$;
  END IF;
END
$$;


-- ============================================================================
-- 2. TABLES
-- ============================================================================

CREATE TABLE IF NOT EXISTS public.users (
  id            uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  email         text NOT NULL,
  password_hash text NOT NULL,
  created_at    timestamptz NOT NULL DEFAULT now(),
  last_login_at timestamptz
);

CREATE UNIQUE INDEX IF NOT EXISTS users_email_key
  ON public.users (email);


CREATE TABLE IF NOT EXISTS public.sessions (
  id         uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id    uuid NOT NULL
               REFERENCES public.users(id) ON DELETE CASCADE,
  token_hash text NOT NULL,
  expires_at timestamptz NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  revoked_at timestamptz,

  CONSTRAINT sessions_expiry_in_future
    CHECK (expires_at > created_at)
);

CREATE UNIQUE INDEX IF NOT EXISTS sessions_token_hash_key
  ON public.sessions (token_hash);

CREATE INDEX IF NOT EXISTS sessions_user_id_idx
  ON public.sessions (user_id);

CREATE INDEX IF NOT EXISTS sessions_expires_at_idx
  ON public.sessions (expires_at);


CREATE TABLE IF NOT EXISTS public.scan_reports (
  id                 uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id            uuid NOT NULL
                       REFERENCES public.users(id) ON DELETE CASCADE,

  input_url          text NOT NULL
                       CONSTRAINT scan_reports_input_url_length
                       CHECK (char_length(input_url) <= 2048),

  normalized_url     text,
  target_host        text,
  resolved_addresses jsonb,

  status             text NOT NULL
                       CHECK (
                         status IN (
                           'completed',
                           'inconclusive',
                           'failed'
                         )
                       ),

  failure_code       text,
  failure_message    text,

  report             jsonb NOT NULL DEFAULT '{}'::jsonb,
  summary            jsonb NOT NULL DEFAULT '{}'::jsonb,

  duration_ms        integer
                       CONSTRAINT scan_reports_duration_not_negative
                       CHECK (
                         duration_ms IS NULL OR duration_ms >= 0
                       ),

  started_at         timestamptz NOT NULL DEFAULT now(),
  finished_at        timestamptz
);

CREATE INDEX IF NOT EXISTS scan_reports_user_started_idx
  ON public.scan_reports (user_id, started_at DESC);


-- ============================================================================
-- 3. ENABLE ROW LEVEL SECURITY
-- ============================================================================

ALTER TABLE public.users
  ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.sessions
  ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.scan_reports
  ENABLE ROW LEVEL SECURITY;

-- Do not enable FORCE ROW LEVEL SECURITY here.
-- Table owners and BYPASSRLS roles can bypass these policies.


-- ============================================================================
-- 4. REMOVE EXISTING POLICIES
-- ============================================================================

-- This file defines the complete RLS policy model for these three tables.
-- Remove existing policies on these tables before recreating the intended
-- policies. This also prevents unknown permissive policies from broadening
-- access through PostgreSQL's permissive-policy OR behavior.
--
-- WARNING: This removes custom policies on these three tables as well.

DO $$
DECLARE
  policy_record record;
BEGIN
  FOR policy_record IN
    SELECT schemaname, tablename, policyname
    FROM pg_policies
    WHERE schemaname = 'public'
      AND tablename IN (
        'users',
        'sessions',
        'scan_reports'
      )
  LOOP
    EXECUTE format(
      'DROP POLICY IF EXISTS %I ON %I.%I',
      policy_record.policyname,
      policy_record.schemaname,
      policy_record.tablename
    );
  END LOOP;
END
$$;


-- ============================================================================
-- 5. USERS POLICIES
-- ============================================================================

-- A caller can read only the user row matching its authenticated identity.

CREATE POLICY users_select_own
  ON public.users
  FOR SELECT
  USING (id = auth.uid());


-- A caller can insert only a row whose ID matches its authenticated identity.

CREATE POLICY users_insert_self
  ON public.users
  FOR INSERT
  WITH CHECK (id = auth.uid());


-- No UPDATE or DELETE policies are provided.
-- Account modifications must go through the trusted server-side path.
--
-- RLS does not restrict individual columns.
-- Use column-level SQL grants if a separate role needs permission to update
-- a specific column. Do not grant that role table-level UPDATE privileges.


-- ============================================================================
-- 6. SESSION POLICIES
-- ============================================================================

-- No policies are provided for public.sessions.
--
-- With RLS enabled and no applicable policy, non-owner roles cannot access
-- session rows through ordinary operations.
--
-- Session creation, lookup, validation, revocation and cleanup are reserved
-- for the trusted server-side application path.
--
-- Do not grant public API roles access to session token hashes.


-- ============================================================================
-- 7. SCAN REPORT POLICIES
-- ============================================================================

-- Users can read only their own reports.

CREATE POLICY reports_select_own
  ON public.scan_reports
  FOR SELECT
  USING (user_id = auth.uid());


-- Users can insert reports only for their own authenticated identity.

CREATE POLICY reports_insert_own
  ON public.scan_reports
  FOR INSERT
  WITH CHECK (user_id = auth.uid());


-- Users can delete only their own reports.

CREATE POLICY reports_delete_own
  ON public.scan_reports
  FOR DELETE
  USING (user_id = auth.uid());


-- No UPDATE policy is provided.
-- Stored scan evidence cannot be updated through these RLS policies.


-- ============================================================================
-- 8. NON-OWNER ROLE VERIFICATION EXAMPLE
-- ============================================================================

-- Run this setup as a database administrator in a DISPOSABLE test database.
--
-- Do not blindly execute these role/grant commands in production.
--
-- CREATE ROLE app_api NOLOGIN NOBYPASSRLS;
--
-- GRANT USAGE ON SCHEMA public TO app_api;
-- GRANT USAGE ON SCHEMA auth TO app_api;
--
-- GRANT EXECUTE ON FUNCTION auth.uid() TO app_api;
--
-- GRANT SELECT, INSERT ON public.users TO app_api;
--
-- GRANT SELECT, INSERT, DELETE
--   ON public.scan_reports TO app_api;
--
-- Intentionally do not grant access to public.sessions.
-- Intentionally do not grant UPDATE or DELETE on public.users.
-- Intentionally do not grant UPDATE on public.scan_reports.
--
-- Test prerequisites:
--   - Create two test users and reports belonging to each user.
--   - Ensure app_api does not own the tables.
--   - Ensure app_api does not have BYPASSRLS.
--   - Ensure the test role has the grants listed above.
--
-- Example test:
--
-- BEGIN;
--
-- SET LOCAL ROLE app_api;
--
-- SET LOCAL request.jwt.claim.sub = '<uuid of user A>';
--
-- SELECT count(*) FROM public.users;
-- -- Only user A's row should be visible.
--
-- SELECT count(*) FROM public.scan_reports;
-- -- Only reports belonging to user A should be visible.
--
-- DELETE FROM public.scan_reports
-- WHERE user_id <> '<uuid of user A>';
-- -- Zero rows should be deleted because RLS hides other users' rows.
--
-- ROLLBACK;
--
-- IMPORTANT:
--   A superuser, table owner, or BYPASSRLS role is not a valid test
--   of ordinary RLS enforcement.
--
--   SQL privileges and RLS policies must both permit an operation
--   before that operation can succeed.
--
--   Keep production role configuration separate from this example.
-- ============================================================================


-- ============================================================================
-- END OF SCHEMA
-- ============================================================================
