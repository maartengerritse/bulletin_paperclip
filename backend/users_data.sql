--
-- PostgreSQL database dump
--

\restrict MR5BvwoPfEHC25wAVf7XqX05YyZbODfYDzRKCazx2ZQMkQyux6EDzXP75hud4NB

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

--
-- Data for Name: users; Type: TABLE DATA; Schema: public; Owner: bulletin_user
--

INSERT INTO public.users (id, email, created_at) VALUES ('d42a4bdf-5730-4e4e-9d28-f266aa3d8813', 'dann@gmail.com', '2025-12-15 11:51:46.202431+01');
INSERT INTO public.users (id, email, created_at) VALUES ('80bb9be2-5335-49a4-8861-912fca31552b', 'guido@test.nl', '2025-12-15 13:07:32.923741+01');
INSERT INTO public.users (id, email, created_at) VALUES ('977ba92d-926b-4fa9-96f6-3558876c3442', 'bon@bon.nl', '2025-12-15 13:20:40.996825+01');


--
-- PostgreSQL database dump complete
--

\unrestrict MR5BvwoPfEHC25wAVf7XqX05YyZbODfYDzRKCazx2ZQMkQyux6EDzXP75hud4NB

