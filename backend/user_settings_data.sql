--
-- PostgreSQL database dump
--

\restrict kvite5vGXaX60ZFWUWkZt2aJNZWqiyNexTI7qePhrLRqaGVhMQZ48nHCU3IxHsi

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
-- Data for Name: user_settings; Type: TABLE DATA; Schema: public; Owner: bulletin_user
--

INSERT INTO public.user_settings (user_id, name, timezone, bulletin_time, tone, hosts, blocks) VALUES ('80bb9be2-5335-49a4-8861-912fca31552b', 'Guido', 'Europe/Amsterdam', '07:30:00', 'calm-energising', '[{"id": "host1", "name": "Alex", "role": "primary"}, {"id": "host2", "name": "Sam", "role": "cohost"}]', '[{"id": "intro", "data": {}, "type": "intro", "enabled": true, "position": 0}, {"id": "calendar", "data": {"events": []}, "type": "calendar", "enabled": false, "position": 1}, {"id": "email", "data": {"emails": []}, "type": "email", "enabled": false, "position": 2}, {"id": "weather", "data": {}, "type": "weather", "enabled": true, "position": 3}, {"id": "news", "data": {}, "type": "news", "enabled": false, "position": 4}, {"id": "action_points", "data": {}, "type": "action_points", "enabled": true, "position": 5}, {"id": "outro", "data": {}, "type": "outro", "enabled": true, "position": 6}]');
INSERT INTO public.user_settings (user_id, name, timezone, bulletin_time, tone, hosts, blocks) VALUES ('977ba92d-926b-4fa9-96f6-3558876c3442', 'bonnie', 'Europe/Amsterdam', '07:30:00', 'calm-energising', '[{"id": "host1", "name": "Alex", "role": "primary"}, {"id": "host2", "name": "Sam", "role": "cohost"}]', '[{"id": "intro", "data": {}, "type": "intro", "enabled": true, "position": 0}, {"id": "calendar", "data": {"events": []}, "type": "calendar", "enabled": true, "position": 1}, {"id": "email", "data": {"emails": []}, "type": "email", "enabled": true, "position": 2}, {"id": "weather", "data": {}, "type": "weather", "enabled": true, "position": 3}, {"id": "news", "data": {}, "type": "news", "enabled": false, "position": 4}, {"id": "action_points", "data": {}, "type": "action_points", "enabled": true, "position": 5}, {"id": "outro", "data": {}, "type": "outro", "enabled": true, "position": 6}]');
INSERT INTO public.user_settings (user_id, name, timezone, bulletin_time, tone, hosts, blocks) VALUES ('d42a4bdf-5730-4e4e-9d28-f266aa3d8813', 'Dann', 'Europe/Amsterdam', '07:30:00', 'calm-energising', '[{"id": "host1", "name": "Alex", "role": "primary"}, {"id": "host2", "name": "Sam", "role": "cohost"}]', '[{"id": "intro", "data": {}, "type": "intro", "enabled": true, "position": 0}, {"id": "calendar", "data": {"events": []}, "type": "calendar", "enabled": false, "position": 1}, {"id": "email", "data": {"emails": []}, "type": "email", "enabled": false, "position": 2}, {"id": "weather", "data": {}, "type": "weather", "enabled": true, "position": 3}, {"id": "news", "data": {}, "type": "news", "enabled": false, "position": 4}, {"id": "action_points", "data": {}, "type": "action_points", "enabled": true, "position": 5}, {"id": "outro", "data": {}, "type": "outro", "enabled": true, "position": 6}]');


--
-- PostgreSQL database dump complete
--

\unrestrict kvite5vGXaX60ZFWUWkZt2aJNZWqiyNexTI7qePhrLRqaGVhMQZ48nHCU3IxHsi

