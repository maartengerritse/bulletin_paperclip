--
-- PostgreSQL database dump
--

\restrict nGSQPegiIQHTSNVqwoHi6tQIl0yfMzN7aSUAbEdGlnUJOIk7BvA9B5NVSkGBmCz

-- Dumped from database version 14.20 (Homebrew)
-- Dumped by pg_dump version 14.20 (Homebrew)

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: alembic_version; Type: TABLE; Schema: public; Owner: bulletin_user
--

CREATE TABLE public.alembic_version (
    version_num character varying(32) NOT NULL
);


ALTER TABLE public.alembic_version OWNER TO bulletin_user;

--
-- Name: bulletins; Type: TABLE; Schema: public; Owner: bulletin_user
--

CREATE TABLE public.bulletins (
    id uuid NOT NULL,
    user_id uuid NOT NULL,
    date date NOT NULL,
    blocks jsonb NOT NULL,
    script text NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.bulletins OWNER TO bulletin_user;

--
-- Name: calendar_events; Type: TABLE; Schema: public; Owner: bulletin_user
--

CREATE TABLE public.calendar_events (
    id uuid NOT NULL,
    user_id uuid NOT NULL,
    external_id character varying NOT NULL,
    title character varying NOT NULL,
    start_time timestamp with time zone NOT NULL,
    end_time timestamp with time zone NOT NULL,
    location character varying,
    description text,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.calendar_events OWNER TO bulletin_user;

--
-- Name: email_threads; Type: TABLE; Schema: public; Owner: bulletin_user
--

CREATE TABLE public.email_threads (
    id uuid NOT NULL,
    user_id uuid NOT NULL,
    external_id character varying NOT NULL,
    sender character varying NOT NULL,
    subject text NOT NULL,
    snippet text NOT NULL,
    received_at timestamp with time zone NOT NULL,
    is_important character varying NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.email_threads OWNER TO bulletin_user;

--
-- Name: external_accounts; Type: TABLE; Schema: public; Owner: bulletin_user
--

CREATE TABLE public.external_accounts (
    id uuid NOT NULL,
    user_id uuid NOT NULL,
    provider character varying NOT NULL,
    account_email character varying NOT NULL,
    access_token text NOT NULL,
    refresh_token text,
    token_expires_at timestamp with time zone,
    scopes jsonb NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.external_accounts OWNER TO bulletin_user;

--
-- Name: user_settings; Type: TABLE; Schema: public; Owner: bulletin_user
--

CREATE TABLE public.user_settings (
    user_id uuid NOT NULL,
    name character varying NOT NULL,
    timezone character varying NOT NULL,
    bulletin_time time without time zone NOT NULL,
    tone character varying NOT NULL,
    hosts jsonb NOT NULL,
    blocks jsonb NOT NULL
);


ALTER TABLE public.user_settings OWNER TO bulletin_user;

--
-- Name: users; Type: TABLE; Schema: public; Owner: bulletin_user
--

CREATE TABLE public.users (
    id uuid NOT NULL,
    email character varying NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.users OWNER TO bulletin_user;

--
-- Name: alembic_version alembic_version_pkc; Type: CONSTRAINT; Schema: public; Owner: bulletin_user
--

ALTER TABLE ONLY public.alembic_version
    ADD CONSTRAINT alembic_version_pkc PRIMARY KEY (version_num);


--
-- Name: bulletins bulletins_pkey; Type: CONSTRAINT; Schema: public; Owner: bulletin_user
--

ALTER TABLE ONLY public.bulletins
    ADD CONSTRAINT bulletins_pkey PRIMARY KEY (id);


--
-- Name: calendar_events calendar_events_pkey; Type: CONSTRAINT; Schema: public; Owner: bulletin_user
--

ALTER TABLE ONLY public.calendar_events
    ADD CONSTRAINT calendar_events_pkey PRIMARY KEY (id);


--
-- Name: email_threads email_threads_pkey; Type: CONSTRAINT; Schema: public; Owner: bulletin_user
--

ALTER TABLE ONLY public.email_threads
    ADD CONSTRAINT email_threads_pkey PRIMARY KEY (id);


--
-- Name: external_accounts external_accounts_pkey; Type: CONSTRAINT; Schema: public; Owner: bulletin_user
--

ALTER TABLE ONLY public.external_accounts
    ADD CONSTRAINT external_accounts_pkey PRIMARY KEY (id);


--
-- Name: user_settings user_settings_pkey; Type: CONSTRAINT; Schema: public; Owner: bulletin_user
--

ALTER TABLE ONLY public.user_settings
    ADD CONSTRAINT user_settings_pkey PRIMARY KEY (user_id);


--
-- Name: users users_email_key; Type: CONSTRAINT; Schema: public; Owner: bulletin_user
--

ALTER TABLE ONLY public.users
    ADD CONSTRAINT users_email_key UNIQUE (email);


--
-- Name: users users_pkey; Type: CONSTRAINT; Schema: public; Owner: bulletin_user
--

ALTER TABLE ONLY public.users
    ADD CONSTRAINT users_pkey PRIMARY KEY (id);


--
-- Name: bulletins bulletins_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: bulletin_user
--

ALTER TABLE ONLY public.bulletins
    ADD CONSTRAINT bulletins_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: calendar_events calendar_events_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: bulletin_user
--

ALTER TABLE ONLY public.calendar_events
    ADD CONSTRAINT calendar_events_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: email_threads email_threads_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: bulletin_user
--

ALTER TABLE ONLY public.email_threads
    ADD CONSTRAINT email_threads_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: external_accounts external_accounts_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: bulletin_user
--

ALTER TABLE ONLY public.external_accounts
    ADD CONSTRAINT external_accounts_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: user_settings user_settings_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: bulletin_user
--

ALTER TABLE ONLY public.user_settings
    ADD CONSTRAINT user_settings_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- PostgreSQL database dump complete
--

\unrestrict nGSQPegiIQHTSNVqwoHi6tQIl0yfMzN7aSUAbEdGlnUJOIk7BvA9B5NVSkGBmCz

