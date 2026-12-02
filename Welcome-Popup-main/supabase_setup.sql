-- ============================================================
--  Telegram Welcome Bot - full Supabase setup (safe to re-run)
--  Run in: Supabase Dashboard -> SQL Editor -> New query -> Run
--  Bilingual + coloured buttons edition (matches bot.py)
-- ============================================================

-- 1) Everyone the bot has greeted (filled automatically by the bot)
create table if not exists public.members (
  id          bigint generated always as identity primary key,
  telegram_id bigint not null,
  username    text,
  first_name  text,
  chat_id     bigint not null,
  source      text not null check (source in ('start', 'group_join')),
  created_at  timestamptz not null default now(),
  unique (telegram_id, chat_id)  -- one row per person per chat (re-joins just update)
);

-- 2) YOUR EDITABLE TEXT  ->  Table Editor -> bot_settings
--    welcome_text_en = English greeting, welcome_text_zh = Chinese greeting.
--    Keep {name} where the member's name should appear. *asterisks* = bold.
create table if not exists public.bot_settings (
  key   text primary key,
  value text not null
);

insert into public.bot_settings (key, value) values
(
  'welcome_text_en',
  E'\U0001F44B *Welcome to our community, {name}!*\n\nTo get started, please:\n\n1️⃣ Read the pinned rules\n2️⃣ Introduce yourself\n3️⃣ Check out our resources'
),
(
  'welcome_text_zh',
  E'\U0001F44B *欢迎加入我们的社群，{name}！*\n\n开始之前，请：\n\n1️⃣ 阅读置顶的群规\n2️⃣ 做个自我介绍\n3️⃣ 查看我们的资源'
)
on conflict (key) do nothing;

-- 3) YOUR EDITABLE BUTTONS  ->  Table Editor -> buttons
--    One row per button. Add a row = new button, delete a row = button gone.
--    sort_order : order of the buttons (1 shows first)
--    lang       : 'en' or 'zh' = only that language, empty = both languages
--    color      : 'blue', 'green' or 'red' (or 蓝 / 绿 / 红)
--                 empty = Telegram's normal grey button
create table if not exists public.buttons (
  id         bigint generated always as identity primary key,
  sort_order int  not null default 1,
  label      text not null,
  url        text not null,
  lang       text,
  color      text
);

-- If the buttons table already existed, add the two new columns to it.
alter table public.buttons add column if not exists lang  text;
alter table public.buttons add column if not exists color text;

-- Starter buttons (only added if the table is empty)
insert into public.buttons (sort_order, label, url, lang, color)
select v.* from (values
  (1, E'\U0001F4D6 Read the Rules', 'https://example.com/rules', 'en', 'blue'),
  (2, E'\U0001F4AC Join the Chat',  'https://t.me/yourchat',     'en', 'green'),
  (3, E'\U0001F310 Our Website',    'https://example.com',       'en', 'red'),
  (1, E'\U0001F4D6 阅读群规',        'https://example.com/rules', 'zh', 'blue'),
  (2, E'\U0001F4AC 加入聊天',        'https://t.me/yourchat',     'zh', 'green'),
  (3, E'\U0001F310 官方网站',        'https://example.com',       'zh', 'red')
) as v(sort_order, label, url, lang, color)
where not exists (select 1 from public.buttons);

-- Colour any EXISTING buttons that have no colour yet:
-- 1st = blue, 2nd = green, 3rd and later = red.
-- Buttons you've already coloured are left alone.
update public.buttons
set color = case
  when sort_order = 1 then 'blue'
  when sort_order = 2 then 'green'
  else 'red'
end
where color is null or trim(color) = '';

-- Lock all tables down for the public/anon key.
-- The bot uses the service_role key, which bypasses RLS, so it still works.
alter table public.members      enable row level security;
alter table public.bot_settings enable row level security;
alter table public.buttons      enable row level security;
